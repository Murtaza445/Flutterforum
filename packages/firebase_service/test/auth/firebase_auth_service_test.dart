import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_service/firebase_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import '../mocks.mocks.dart';

void main() {
  late MockFirebaseAuth mockFirebaseAuth;
  late MockUser mockUser;
  late MockUserCredential mockUserCredential;
  late FirebaseAuthService authService;

  setUp(() {
    mockFirebaseAuth = MockFirebaseAuth();
    mockUser = MockUser();
    mockUserCredential = MockUserCredential();
    authService = FirebaseAuthService(firebaseAuth: mockFirebaseAuth);

    when(mockUser.uid).thenReturn('test-uid');
    when(mockUser.email).thenReturn('test@example.com');
    when(mockUser.displayName).thenReturn('Test User');
    when(mockUserCredential.user).thenReturn(mockUser);
  });

  group('FirebaseAuthService', () {
    test('signIn returns AuthUser on success', () async {
      when(mockFirebaseAuth.signInWithEmailAndPassword(
        email: anyNamed('email'),
        password: anyNamed('password'),
      )).thenAnswer((_) async => mockUserCredential);

      final result = await authService.signIn(
        email: 'test@example.com',
        password: 'password123',
      );

      expect(result.uid, 'test-uid');
      expect(result.email, 'test@example.com');
    });

    test('signIn throws mapped exception on FirebaseAuthException', () async {
      when(mockFirebaseAuth.signInWithEmailAndPassword(
        email: anyNamed('email'),
        password: anyNamed('password'),
      )).thenThrow(FirebaseAuthException(code: 'wrong-password'));

      expect(
        () => authService.signIn(email: 'test@example.com', password: 'wrong'),
        throwsA(isA<Exception>().having(
          (e) => e.toString(), 'message', contains('Incorrect password'),
        )),
      );
    });

    test('signOut calls FirebaseAuth.signOut', () async {
      when(mockFirebaseAuth.signOut()).thenAnswer((_) async {});
      await authService.signOut();
      verify(mockFirebaseAuth.signOut()).called(1);
    });
  });
}
