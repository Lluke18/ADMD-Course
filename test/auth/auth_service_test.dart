import 'package:admd/auth/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mocktail/mocktail.dart';

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockGoogleSignIn extends Mock implements GoogleSignIn {}

class MockGoogleSignInAccount extends Mock implements GoogleSignInAccount {}

class MockUserCredential extends Mock implements UserCredential {}

class FakeAuthCredential extends Fake implements AuthCredential {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeAuthCredential());
  });

  group('mapAuthError', () {
    test('uses one generic message for failed sign-in codes', () {
      final wrongPw = mapAuthError('wrong-password');
      final notFound = mapAuthError('user-not-found');
      final invalidCred = mapAuthError('invalid-credential');

      expect(wrongPw, 'Invalid email or password.');
      expect(notFound, wrongPw);
      expect(invalidCred, wrongPw);
    });

    test('maps distinct messages for sign-up and network codes', () {
      expect(
        mapAuthError('email-already-in-use'),
        'An account with this email already exists.',
      );
      expect(
        mapAuthError('weak-password'),
        'Password is too weak. Use at least 6 characters.',
      );
      expect(
        mapAuthError('invalid-email'),
        'Please enter a valid email address.',
      );
      expect(
        mapAuthError('network-request-failed'),
        'Network error. Check your connection and try again.',
      );
      expect(
        mapAuthError('unknown-code'),
        'Authentication failed. Please try again.',
      );
    });
  });

  group('AuthService', () {
    late MockFirebaseAuth mockAuth;
    late MockGoogleSignIn mockGoogle;
    late AuthService service;

    setUp(() {
      mockAuth = MockFirebaseAuth();
      mockGoogle = MockGoogleSignIn();
      service = AuthService(auth: mockAuth, googleSignIn: mockGoogle);
    });

    test('signUp trims email and maps FirebaseAuthException', () async {
      when(
        () => mockAuth.createUserWithEmailAndPassword(
          email: 'user@example.com',
          password: '123',
        ),
      ).thenThrow(FirebaseAuthException(code: 'weak-password'));

      await expectLater(
        () => service.signUp('  user@example.com  ', '123'),
        throwsA('Password is too weak. Use at least 6 characters.'),
      );
    });

    test('signIn returns generic error when email is unknown', () async {
      when(
        () => mockAuth.signInWithEmailAndPassword(
          email: 'missing@example.com',
          password: 'secret',
        ),
      ).thenThrow(FirebaseAuthException(code: 'user-not-found'));

      await expectLater(
        () => service.signIn('missing@example.com', 'secret'),
        throwsA('Invalid email or password.'),
      );
    });

    test('signInWithGoogle initializes once and exchanges idToken', () async {
      final account = MockGoogleSignInAccount();
      final credResult = MockUserCredential();

      when(() => mockGoogle.initialize()).thenAnswer((_) async {});
      when(() => mockGoogle.authenticate()).thenAnswer((_) async => account);
      when(() => account.authentication)
          .thenReturn(const GoogleSignInAuthentication(idToken: 'test-id-token'));
      when(() => mockAuth.signInWithCredential(any()))
          .thenAnswer((_) async => credResult);

      final result = await service.signInWithGoogle();

      expect(result, same(credResult));
      verify(() => mockGoogle.initialize()).called(1);
      verify(() => mockGoogle.authenticate()).called(1);
      verify(() => mockAuth.signInWithCredential(any())).called(1);
    });

    test('signOut clears both Firebase and Google sessions', () async {
      when(() => mockAuth.signOut()).thenAnswer((_) async {});
      when(() => mockGoogle.signOut()).thenAnswer((_) async {});

      await service.signOut();

      verify(() => mockAuth.signOut()).called(1);
      verify(() => mockGoogle.signOut()).called(1);
    });
  });
}
