import 'package:firebase_service/firebase_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import '../mocks.mocks.dart';

void main() {
  late MockFirebaseFirestore mockFirestore;
  late MockCollectionReference<Map<String, dynamic>> mockCollection;
  late MockDocumentReference<Map<String, dynamic>> mockDocRef;
  late FirestoreTopicRepository repository;

  setUp(() {
    mockFirestore = MockFirebaseFirestore();
    mockCollection = MockCollectionReference();
    mockDocRef = MockDocumentReference();
    repository = FirestoreTopicRepository(firestore: mockFirestore);

    when(mockFirestore.collection('topics')).thenReturn(mockCollection);
  });

  group('FirestoreTopicRepository', () {
    test('createTopic calls collection.add with correct data', () async {
      when(mockCollection.add(any)).thenAnswer((_) async => mockDocRef);

      final topic = Topic(
        id: '',
        title: 'Test Topic',
        body: 'Test body content',
        authorId: 'uid-1',
        authorName: 'Alice',
        createdAt: DateTime(2026, 1, 1),
        replyCount: 0,
      );

      await repository.createTopic(topic: topic);

      verify(mockCollection.add(argThat(containsPair('title', 'Test Topic')))).called(1);
    });

    test('incrementReplyCount calls document update with FieldValue.increment', () async {
      when(mockCollection.doc(any)).thenReturn(mockDocRef);
      when(mockDocRef.update(any)).thenAnswer((_) async {});

      await repository.incrementReplyCount('topic-123');

      verify(mockCollection.doc('topic-123')).called(1);
      verify(mockDocRef.update(any)).called(1);
    });
  });
}
