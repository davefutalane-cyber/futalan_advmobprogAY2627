import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/message.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  Stream<List<Map<String, dynamic>>> getUsersStream() {
    return _firestore.collection('Users').snapshots().map((snapshot) {
      final users = snapshot.docs.map((document) {
        return <String, dynamic>{...document.data(), 'uid': document.id};
      }).toList();

      users.sort((first, second) {
        return _userDisplayName(
          first,
        ).toLowerCase().compareTo(_userDisplayName(second).toLowerCase());
      });

      return users;
    });
  }

  Future<void> sendMessage({
    required String receiverId,
    required String message,
  }) async {
    final currentUser = _firebaseAuth.currentUser;
    final cleanedMessage = message.trim();

    if (currentUser == null) {
      throw Exception('You must sign in with Firebase first.');
    }

    if (cleanedMessage.isEmpty) {
      return;
    }

    if (receiverId == currentUser.uid) {
      throw Exception('You cannot send a message to yourself.');
    }

    final timestamp = Timestamp.now();
    final participantIds = [currentUser.uid, receiverId]..sort();
    final chatRoomId = participantIds.join('_');

    final newMessage = MessageModel(
      senderId: currentUser.uid,
      senderEmail: currentUser.email ?? '',
      receiverId: receiverId,
      message: cleanedMessage,
      timestamp: timestamp,
    );

    final roomReference = _firestore.collection('chat_rooms').doc(chatRoomId);

    final messageReference = roomReference.collection('messages').doc();

    final batch = _firestore.batch();

    batch.set(roomReference, {
      'participants': participantIds,
      'lastMessage': cleanedMessage,
      'lastSenderId': currentUser.uid,
      'updatedAt': timestamp,
    }, SetOptions(merge: true));

    batch.set(messageReference, newMessage.toMap());

    await batch.commit();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getMessages({
    required String currentUserId,
    required String otherUserId,
  }) {
    final participantIds = [currentUserId, otherUserId]..sort();
    final chatRoomId = participantIds.join('_');

    return _firestore
        .collection('chat_rooms')
        .doc(chatRoomId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots(includeMetadataChanges: true);
  }

  Future<void> markMessagesAsSeen({required String otherUserId}) async {
    final currentUser = _firebaseAuth.currentUser;

    if (currentUser == null) return;

    final participantIds = [currentUser.uid, otherUserId]..sort();
    final chatRoomId = participantIds.join('_');

    final unreadMessages = await _firestore
        .collection('chat_rooms')
        .doc(chatRoomId)
        .collection('messages')
        .where('receiverId', isEqualTo: currentUser.uid)
        .where('seen', isEqualTo: false)
        .limit(400)
        .get();

    if (unreadMessages.docs.isEmpty) return;

    final batch = _firestore.batch();

    for (final document in unreadMessages.docs) {
      batch.update(document.reference, {
        'seen': true,
        'seenAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }

  Future<String?> getUidByEmail(String email) async {
    final query = await _firestore
        .collection('Users')
        .where('email', isEqualTo: email.trim().toLowerCase())
        .limit(1)
        .get();

    if (query.docs.isEmpty) {
      return null;
    }

    return query.docs.first.id;
  }

  static String _userDisplayName(Map<String, dynamic> user) {
    final firstName = user['firstName']?.toString().trim() ?? '';
    final lastName = user['lastName']?.toString().trim() ?? '';
    final fullName = '$firstName $lastName'.trim();

    if (fullName.isNotEmpty) return fullName;

    final username = user['username']?.toString().trim() ?? '';

    if (username.isNotEmpty) return username;

    return user['email']?.toString().trim() ?? 'Unknown User';
  }
}
