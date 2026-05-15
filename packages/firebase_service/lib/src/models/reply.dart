import 'package:cloud_firestore/cloud_firestore.dart';

class Reply {
  final String id;
  final String body;
  final String authorId;
  final String authorName;
  final DateTime createdAt;

  const Reply({
    required this.id,
    required this.body,
    required this.authorId,
    required this.authorName,
    required this.createdAt,
  });

  factory Reply.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Reply(
      id: doc.id,
      body: data['body'] as String,
      authorId: data['authorId'] as String,
      authorName: data['authorName'] as String,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'body': body,
    'authorId': authorId,
    'authorName': authorName,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}
