import 'package:cloud_firestore/cloud_firestore.dart';

class MessageModel {
  final String senderId;
  final String senderEmail;
  final String receiverId;
  final String message;
  final Timestamp timestamp;
  final bool seen;
  final Timestamp? seenAt;

  const MessageModel({
    required this.senderId,
    required this.senderEmail,
    required this.receiverId,
    required this.message,
    required this.timestamp,
    this.seen = false,
    this.seenAt,
  });

  factory MessageModel.fromMap(Map<String, dynamic> map) {
    final rawTimestamp = map['timestamp'];
    final rawSeenAt = map['seenAt'];

    return MessageModel(
      senderId: map['senderId']?.toString() ?? '',
      senderEmail: map['senderEmail']?.toString() ?? '',
      receiverId: map['receiverId']?.toString() ?? '',
      message: map['message']?.toString() ?? '',
      timestamp: rawTimestamp is Timestamp ? rawTimestamp : Timestamp.now(),
      seen: map['seen'] == true,
      seenAt: rawSeenAt is Timestamp ? rawSeenAt : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'senderEmail': senderEmail,
      'receiverId': receiverId,
      'message': message,
      'timestamp': timestamp,
      'seen': seen,
      'seenAt': seenAt,
    };
  }
}
