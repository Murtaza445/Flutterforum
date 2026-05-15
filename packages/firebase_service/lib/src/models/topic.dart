import 'package:cloud_firestore/cloud_firestore.dart';

class Topic {
  final String id;
  final String title;
  final String body;
  final String authorId;
  final String authorName;
  final DateTime createdAt;
  final int replyCount;

  const Topic({
    required this.id,
    required this.title,
    required this.body,
    required this.authorId,
    required this.authorName,
    required this.createdAt,
    required this.replyCount,
  });

  factory Topic.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Topic(
      id: doc.id,
      title: data['title'] as String,
      body: data['body'] as String,
      authorId: data['authorId'] as String,
      authorName: data['authorName'] as String,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      replyCount: (data['replyCount'] as int?) ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'title': title,
    'body': body,
    'authorId': authorId,
    'authorName': authorName,
    'createdAt': Timestamp.fromDate(createdAt),
    'replyCount': replyCount,
  };
}
