import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/topic.dart';

abstract class TopicRepository {
  Stream<List<Topic>> getTopics();
  Future<void> createTopic({required Topic topic});
  Future<void> incrementReplyCount(String topicId);
}

class FirestoreTopicRepository implements TopicRepository {
  FirestoreTopicRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  CollectionReference get _topics => _firestore.collection('topics');

  @override
  Stream<List<Topic>> getTopics() {
    return _topics
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Topic.fromFirestore).toList());
  }

  @override
  Future<void> createTopic({required Topic topic}) async {
    await _topics.add(topic.toFirestore());
  }

  @override
  Future<void> incrementReplyCount(String topicId) async {
    await _topics.doc(topicId).update({
      'replyCount': FieldValue.increment(1),
    });
  }
}
