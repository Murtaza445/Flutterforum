import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/reply.dart';

abstract class ReplyRepository {
  Stream<List<Reply>> getReplies(String topicId);
  Future<void> addReply({required String topicId, required Reply reply});
}

class FirestoreReplyRepository implements ReplyRepository {
  FirestoreReplyRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference _replies(String topicId) =>
      _firestore.collection('topics').doc(topicId).collection('replies');

  @override
  Stream<List<Reply>> getReplies(String topicId) {
    return _replies(topicId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(Reply.fromFirestore).toList());
  }

  @override
  Future<void> addReply({required String topicId, required Reply reply}) async {
    await _replies(topicId).add(reply.toFirestore());
  }
}
