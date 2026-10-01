import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../constants.dart';
import '../models/user.dart';

// Notifies listeners whenever the active user session changes.
ValueNotifier<UserService> userService = ValueNotifier<UserService>(
  UserService(),
);

class UserService {
  Map<String, dynamic> data = {};

  final firebase_auth.FirebaseAuth firebaseAuth =
      firebase_auth.FirebaseAuth.instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  firebase_auth.User? get currentUser => firebaseAuth.currentUser;

  Stream<firebase_auth.User?> get authStateChanges =>
      firebaseAuth.authStateChanges();

  // DummyJSON login.
  Future<Map<String, dynamic>> loginUser(
    String username,
    String password,
  ) async {
    final response = await http.post(
      Uri.parse('$host/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'password': password,
        'expiresInMins': 60,
      }),
    );

    if (response.statusCode == 200) {
      data = jsonDecode(response.body);
      data['loginType'] = 'dummyJson';

      await saveUserData(data);

      return data;
    }

    throw Exception(response.body);
  }

  // Saves DummyJSON user information locally.
  Future<void> saveUserData(Map<String, dynamic> userData) async {
    final prefs = await SharedPreferences.getInstance();
    final user = User.fromJson(userData);

    await prefs.setInt('id', user.id);
    await prefs.setString('username', user.username);
    await prefs.setString('email', user.email);
    await prefs.setString('firstName', user.firstName);
    await prefs.setString('lastName', user.lastName);
    await prefs.setString('gender', user.gender);
    await prefs.setString('image', user.image);
    await prefs.setString('accessToken', user.accessToken);
    await prefs.setString('refreshToken', user.refreshToken);

    await prefs.setString(
      'loginType',
      userData['loginType']?.toString() ?? 'dummyJson',
    );

    if (userData.containsKey('token')) {
      await prefs.setString('token', userData['token']?.toString() ?? '');
    } else if (user.accessToken.isNotEmpty) {
      await prefs.setString('token', user.accessToken);
    }
  }

  // Retrieves locally saved user information.
  Future<Map<String, dynamic>> getUserData() async {
    final prefs = await SharedPreferences.getInstance();

    return {
      'id': prefs.getInt('id') ?? 0,
      'uid': prefs.getString('uid') ?? '',
      'username': prefs.getString('username') ?? '',
      'email': prefs.getString('email') ?? '',
      'firstName': prefs.getString('firstName') ?? '',
      'lastName': prefs.getString('lastName') ?? '',
      'age': prefs.getInt('age') ?? 0,
      'contactNo': prefs.getString('contactNo') ?? '',
      'gender': prefs.getString('gender') ?? '',
      'image': prefs.getString('image') ?? '',
      'accessToken': prefs.getString('accessToken') ?? '',
      'refreshToken': prefs.getString('refreshToken') ?? '',
      'token': prefs.getString('token') ?? prefs.getString('accessToken') ?? '',
      'loginType': prefs.getString('loginType') ?? 'dummyJson',
    };
  }

  Future<User> getUser() async {
    final userData = await getUserData();

    return User.fromJson(userData);
  }

  // Checks the Firebase session or saved DummyJSON token.
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final loginType = prefs.getString('loginType');

    if (loginType == 'firebase') {
      return firebaseAuth.currentUser != null;
    }

    final token = prefs.getString('accessToken') ?? prefs.getString('token');

    return token != null && token.isNotEmpty;
  }

  // Signs in using Firebase Authentication.
  Future<firebase_auth.UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    final userCredential = await firebaseAuth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final firebaseUser = userCredential.user;

    if (firebaseUser == null) {
      throw Exception('Firebase sign-in failed.');
    }

    await _saveFirebaseSession(firebaseUser);

    // Creates or updates the user's Firestore document.
    // This also supports Firebase users created before Lab Activity 6.
    await _syncFirestoreProfile(firebaseUser);

    userService.value = this;

    return userCredential;
  }

  // Creates a Firebase account and stores its profile in Firestore.
  Future<firebase_auth.UserCredential> createAccount({
    required String fName,
    required String lName,
    required int age,
    required String contactNo,
    required String username,
    required String emailAddress,
    required String password,
  }) async {
    final cleanedFirstName = fName.trim();
    final cleanedLastName = lName.trim();
    final cleanedContactNumber = contactNo.trim();
    final cleanedUsername = username.trim();
    final cleanedEmail = emailAddress.trim().toLowerCase();

    final userCredential = await firebaseAuth.createUserWithEmailAndPassword(
      email: cleanedEmail,
      password: password,
    );

    final firebaseUser = userCredential.user;

    if (firebaseUser == null) {
      throw Exception('Firebase account could not be created.');
    }

    // Store the username as the Firebase display name.
    await firebaseUser.updateDisplayName(cleanedUsername);
    await firebaseUser.reload();

    final updatedUser = firebaseAuth.currentUser ?? firebaseUser;

    await _saveFirebaseSession(updatedUser);

    // Save the complete user profile in Cloud Firestore.
    await _syncFirestoreProfile(
      updatedUser,
      firstName: cleanedFirstName,
      lastName: cleanedLastName,
      age: age,
      contactNo: cleanedContactNumber,
      username: cleanedUsername,
      isNewAccount: true,
    );

    // Save the additional profile information locally.
    // The password is intentionally not stored.
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('firstName', cleanedFirstName);
    await prefs.setString('lastName', cleanedLastName);
    await prefs.setInt('age', age);
    await prefs.setString('contactNo', cleanedContactNumber);
    await prefs.setString('username', cleanedUsername);
    await prefs.setString('email', cleanedEmail);
    await prefs.setString('loginType', 'firebase');

    userService.value = this;

    return userCredential;
  }

  // Creates or updates Users/{firebaseUid} in Cloud Firestore.
  Future<void> _syncFirestoreProfile(
    firebase_auth.User firebaseUser, {
    String? firstName,
    String? lastName,
    int? age,
    String? contactNo,
    String? username,
    bool isNewAccount = false,
  }) async {
    final userReference = _firestore.collection('Users').doc(firebaseUser.uid);

    final cleanedUsername = username?.trim() ?? '';
    final firebaseDisplayName = firebaseUser.displayName?.trim() ?? '';

    final profile = <String, dynamic>{
      'uid': firebaseUser.uid,
      'email': firebaseUser.email?.trim().toLowerCase() ?? '',
      'username': cleanedUsername.isNotEmpty
          ? cleanedUsername
          : firebaseDisplayName,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    // Only add createdAt during account registration. Avoiding a preliminary
    // Firestore read also prevents an offline get() from failing the signup
    // after Firebase Authentication has already created the account.
    if (isNewAccount) {
      profile['createdAt'] = FieldValue.serverTimestamp();
    }

    if (firstName != null) {
      profile['firstName'] = firstName.trim();
    }

    if (lastName != null) {
      profile['lastName'] = lastName.trim();
    }

    if (age != null) {
      profile['age'] = age;
    }

    if (contactNo != null) {
      profile['contactNo'] = contactNo.trim();
    }

    await userReference.set(profile, SetOptions(merge: true));
  }

  // Saves Firebase session information locally.
  Future<void> _saveFirebaseSession(firebase_auth.User firebaseUser) async {
    final prefs = await SharedPreferences.getInstance();
    final token = await firebaseUser.getIdToken(true);

    await prefs.setInt('id', 0);
    await prefs.setString('uid', firebaseUser.uid);
    await prefs.setString('username', firebaseUser.displayName ?? '');
    await prefs.setString('email', firebaseUser.email ?? '');
    await prefs.setString('image', firebaseUser.photoURL ?? '');
    await prefs.setString('token', token ?? '');
    await prefs.setString('accessToken', token ?? '');
    await prefs.setString('refreshToken', '');
    await prefs.setString('loginType', 'firebase');
  }

  // Signs out and removes only the active session.
  // Profile information is preserved on the device.
  Future<void> signOut() async {
    await firebaseAuth.signOut();

    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('token');
    await prefs.remove('accessToken');
    await prefs.remove('refreshToken');

    userService.value = this;
  }

  // Updates the username in Firebase Auth, Firestore, and local storage.
  Future<void> updateUsername({required String username}) async {
    final updatedUsername = username.trim();

    if (updatedUsername.isEmpty) {
      throw Exception('Username is required.');
    }

    final firebaseUser = currentUser;

    if (firebaseUser == null) {
      throw Exception('No Firebase user is currently signed in.');
    }

    await firebaseUser.updateDisplayName(updatedUsername);
    await firebaseUser.reload();

    final refreshedUser = firebaseAuth.currentUser ?? firebaseUser;

    await _syncFirestoreProfile(refreshedUser, username: updatedUsername);

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('username', updatedUsername);

    userService.value = this;
  }

  // Reauthenticates and deletes both the Firestore profile
  // and Firebase Authentication account.
  Future<void> deleteAccount({
    required String email,
    required String password,
  }) async {
    final firebaseUser = currentUser;

    if (firebaseUser == null) {
      throw Exception('No Firebase user is currently signed in.');
    }

    final firebase_auth.AuthCredential credential = firebase_auth
        .EmailAuthProvider.credential(email: email.trim(), password: password);

    await firebaseUser.reauthenticateWithCredential(credential);

    // Remove the user from the chat list before deleting authentication.
    await _firestore.collection('Users').doc(firebaseUser.uid).delete();

    await firebaseUser.delete();

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    userService.value = this;
  }

  // Reauthenticates before changing the Firebase password.
  Future<void> resetPasswordFromCurrentPassword({
    required String currentPassword,
    required String newPassword,
    required String email,
  }) async {
    if (newPassword.length < 6) {
      throw Exception('New password must contain at least 6 characters.');
    }

    final firebaseUser = currentUser;

    if (firebaseUser == null) {
      throw Exception('No Firebase user is currently signed in.');
    }

    final firebase_auth.AuthCredential credential =
        firebase_auth.EmailAuthProvider.credential(
          email: email.trim(),
          password: currentPassword,
        );

    await firebaseUser.reauthenticateWithCredential(credential);
    await firebaseUser.updatePassword(newPassword);
    await firebaseUser.getIdToken(true);
  }

  // Kept for compatibility with ProfileScreen.
  Future<void> logout() async {
    try {
      await signOut();
    } catch (error) {
      throw Exception('Failed to log out: $error');
    }
  }
}
