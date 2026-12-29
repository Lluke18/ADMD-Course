import 'package:admd/auth/auth_service.dart';
import 'package:admd/screens/login_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthService extends Mock implements AuthService {}

class MockUserCredential extends Mock implements UserCredential {}

void main() {
  testWidgets('LoginScreen toggles Sign In / Sign Up and renders auth errors',
      (tester) async {
    final authService = MockAuthService();
    when(() => authService.signIn('a@b.com', 'wrong'))
        .thenThrow('Invalid email or password.');
    when(() => authService.signUp('new@b.com', 'password123'))
        .thenAnswer((_) async {});

    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(authService: authService)),
    );

    await tester.enterText(find.byKey(const Key('email_field')), 'a@b.com');
    await tester.enterText(find.byKey(const Key('password_field')), 'wrong');
    await tester.tap(find.byKey(const Key('email_submit_button')));
    await tester.pumpAndSettle();

    expect(find.text('Invalid email or password.'), findsOneWidget);

    // Toggle to Sign Up
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('email_field')), 'new@b.com');
    await tester.enterText(
      find.byKey(const Key('password_field')),
      'password123',
    );
    await tester.tap(find.byKey(const Key('email_submit_button')));
    await tester.pumpAndSettle();

    verify(() => authService.signUp('new@b.com', 'password123')).called(1);
  });
}
