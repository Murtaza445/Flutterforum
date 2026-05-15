import 'package:firebase_service/firebase_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import '../mocks.mocks.dart';

void main() {
  late MockFirebaseFirestore mockFirestore;
  late MockCollectionReference<Map<String, dynamic>> mockTopicsCollection;
  late MockDocumentReference<Map<String, dynamic>> mockDocRef;
  late MockCollectionReference<Map<String, dynamic>> mockRepliesCollection;
  late FirestoreReplyRepository repository;

  setUp(() {
    mockFirestore = MockFirebaseFirestore();
    mockTopicsCollection = MockCollectionReference();
    mockDocRef = MockDocumentReference();
    mockRepliesCollection = MockCollectionReference();
    repository = FirestoreReplyRepository(firestore: mockFirestore);

    when(mockFirestore.collection('topics')).thenReturn(mockTopicsCollection);
    when(mockTopicsCollection.doc(any)).thenReturn(mockDocRef);
    when(mockDocRef.collection('replies')).thenReturn(mockRepliesCollection);
  });

  group('FirestoreReplyRepository', () {
    test('addReply calls replies sub-collection with correct data', () async {
      when(mockRepliesCollection.add(any)).thenAnswer((_) async => MockDocumentReference());

      final reply = Reply(
        id: '',
        body: 'Nice post!',
        authorId: 'uid-2',
        authorName: 'Bob',
        createdAt: DateTime(2026, 1, 1),
      );

      await repository.addReply(topicId: 'topic-456', reply: reply);

      verify(mockRepliesCollection.add(argThat(containsPair('body', 'Nice post!')))).called(1);
    });
  });
}
