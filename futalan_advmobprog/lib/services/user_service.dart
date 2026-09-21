import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../constants.dart';
import '../models/user.dart';

// Enhancement 1:
// ValueNotifier that can notify listeners when the user session changes.
ValueNotifier<UserService> userService = ValueNotifier<UserService>(
  UserService(),
);

class UserService {
  Map<String, dynamic> data = {};

  // Enhancement 1:
  // Firebase Authentication instance used by all Firebase auth functions.
  final firebase_auth.FirebaseAuth firebaseAuth =
      firebase_auth.FirebaseAuth.instance;

  // Enhancement 1:
  // Returns the currently authenticated Firebase user.
  firebase_auth.User? get currentUser => firebaseAuth.currentUser;

  // Enhancement 1:
  // Allows the application to listen to Firebase login/logout changes.
  Stream<firebase_auth.User?> get authStateChanges =>
      firebaseAuth.authStateChanges();

  // Existing DummyJSON login function.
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

      // Enhancement 1:
      // Remember that the current login came from DummyJSON.
      data['loginType'] = 'dummyJson';

      await saveUserData(data);

      return data;
    } else {
      throw Exception(response.body);
    }
  }

  // Existing function that saves DummyJSON user information.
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

    // Enhancement 1:
    // Save the current authentication provider.
    await prefs.setString(
      'loginType',
      userData['loginType']?.toString() ?? 'dummyJson',
    );

    if (userData.containsKey('token')) {
      await prefs.setString('token', userData['token'] ?? '');
    } else if (user.accessToken.isNotEmpty) {
      await prefs.setString('token', user.accessToken);
    }
  }

  // Existing function for retrieving locally saved user details.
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

  // Enhancement 1:
  // Checks either the Firebase session or the saved DummyJSON token.
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final loginType = prefs.getString('loginType');

    if (loginType == 'firebase') {
      return firebaseAuth.currentUser != null;
    }

    final token = prefs.getString('accessToken') ?? prefs.getString('token');

    return token != null && token.isNotEmpty;
  }

  // Enhancement 1: Firebase sign-in function.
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

    userService.value = this;
    userService.value = this;

    return userCredential;
  }

  // Enhancement 2:
  // Creates a Firebase account and saves all required signup fields.
  Future<firebase_auth.UserCredential> createAccount({
    required String fName,
    required String lName,
    required int age,
    required String contactNo,
    required String username,
    required String emailAddress,
    required String password,
  }) async {
    final userCredential = await firebaseAuth.createUserWithEmailAndPassword(
      email: emailAddress.trim(),
      password: password,
    );

    final firebaseUser = userCredential.user;

    if (firebaseUser == null) {
      throw Exception('Firebase account could not be created.');
    }

    // Enhancement 2:
    // Store the username as the Firebase display name.
    await firebaseUser.updateDisplayName(username.trim());
    await firebaseUser.reload();

    final updatedUser = firebaseAuth.currentUser ?? firebaseUser;

    await _saveFirebaseSession(updatedUser);

    // Enhancement 2:
    // Save the additional profile information locally.
    // The password is never stored in SharedPreferences.
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('firstName', fName.trim());
    await prefs.setString('lastName', lName.trim());
    await prefs.setInt('age', age);
    await prefs.setString('contactNo', contactNo.trim());
    await prefs.setString('username', username.trim());
    await prefs.setString('email', emailAddress.trim());
    await prefs.setString('loginType', 'firebase');

    userService.value = this;

    return userCredential;
  }

  // Enhancement 1:
  // Saves the Firebase token and basic Firebase user information.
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

  // Enhancement 3:
  // Signs out and removes only the active session.
  // Profile information is preserved for the same device.
  Future<void> signOut() async {
    await firebaseAuth.signOut();

    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('token');
    await prefs.remove('accessToken');
    await prefs.remove('refreshToken');

    userService.value = this;
  }

  // Enhancement 1: Updates the Firebase display name.
  Future<void> updateUsername({required String username}) async {
    final updatedUsername = username.trim();

    if (updatedUsername.isEmpty) {
      throw Exception('Username is required.');
    }

    if (currentUser == null) {
      throw Exception('No Firebase user is currently signed in.');
    }

    await currentUser!.updateDisplayName(updatedUsername);
    await currentUser!.reload();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('username', updatedUsername);

    userService.value = this;
    userService.value = this;
  }

  // Enhancement 1:
  // Reauthenticates the user before deleting the account.
  Future<void> deleteAccount({
    required String email,
    required String password,
  }) async {
    if (currentUser == null) {
      throw Exception('No Firebase user is currently signed in.');
    }

    final firebase_auth.AuthCredential credential = firebase_auth
        .EmailAuthProvider.credential(email: email.trim(), password: password);

    await currentUser!.reauthenticateWithCredential(credential);

    await currentUser!.delete();
    await firebaseAuth.signOut();

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    userService.value = this;
    userService.value = this;
  }

  // Enhancement 1:
  // Reauthenticates using the current password before changing it.
  Future<void> resetPasswordFromCurrentPassword({
    required String currentPassword,
    required String newPassword,
    required String email,
  }) async {
    if (newPassword.length < 6) {
      throw Exception('New password must contain at least 6 characters.');
    }

    if (currentUser == null) {
      throw Exception('No Firebase user is currently signed in.');
    }

    final firebase_auth.AuthCredential credential =
        firebase_auth.EmailAuthProvider.credential(
          email: email.trim(),
          password: currentPassword,
        );

    await currentUser!.reauthenticateWithCredential(credential);

    await currentUser!.updatePassword(newPassword);
    await currentUser!.getIdToken(true);
  }

  // Enhancement 1:
  // Kept for compatibility with the existing ProfileScreen logout call.
  Future<void> logout() async {
    try {
      await signOut();
    } catch (error) {
      throw Exception('Failed to log out: $error');
    }
  }
}
