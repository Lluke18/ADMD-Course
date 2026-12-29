import 'dart:async';

import 'package:admd/auth/auth_service.dart';
import 'package:admd/main.dart';
import 'package:admd/router/app_router.dart';
import 'package:admd/screens/home_screen.dart';
import 'package:admd/screens/live_screen.dart';
import 'package:admd/screens/login_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class MockAuthService extends Mock implements AuthService {}

class MockUser extends Mock implements User {}

class FakeWebSocketSink extends Fake implements WebSocketSink {
  @override
  Future close([int? closeCode, String? closeReason]) async {}
}

class FakeWebSocketChannel extends Fake implements WebSocketChannel {
  final _controller = StreamController<dynamic>.broadcast();
  final _sink = FakeWebSocketSink();

  @override
  Future<void> get ready async {}

  @override
  Stream<dynamic> get stream => _controller.stream;

  @override
  WebSocketSink get sink => _sink;
}

void main() {
  late MockAuthService authService;
  late StreamController<User?> authStream;
  User? currentUser;

  setUp(() {
    authService = MockAuthService();
    authStream = StreamController<User?>.broadcast();
    currentUser = null;

    when(() => authService.authStateChanges())
        .thenAnswer((_) => authStream.stream);
    when(() => authService.currentUser).thenAnswer((_) => currentUser);
    when(() => authService.signOut()).thenAnswer((_) async {
      currentUser = null;
      authStream.add(null);
    });
  });

  tearDown(() async {
    await authStream.close();
  });

  testWidgets('unauthenticated user opening admd://app/live lands on /login',
      (tester) async {
    final router = createAppRouter(
      authService: authService,
      authStream: authStream.stream,
      isSignedIn: () => currentUser != null,
      initialLocation: Uri.parse('admd://app/live').path,
      channelFactory: (_) => FakeWebSocketChannel(),
    );

    await tester.pumpWidget(MyApp(authService: authService, router: router));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(LiveScreen), findsNothing);
    expect(router.state.matchedLocation, '/login');
  });

  testWidgets('signing in redirects /login to / and signing out returns to /login',
      (tester) async {
    final router = createAppRouter(
      authService: authService,
      authStream: authStream.stream,
      isSignedIn: () => currentUser != null,
      channelFactory: (_) => FakeWebSocketChannel(),
    );

    await tester.pumpWidget(MyApp(authService: authService, router: router));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    // Simulate auth state change upon sign-in.
    final user = MockUser();
    when(() => user.email).thenReturn('student@admd.ro');
    when(() => user.displayName).thenReturn('Student');
    currentUser = user;
    authStream.add(user);
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(router.state.matchedLocation, '/');

    // Tapping Sign Out on Home triggers signOut() and returns to /login
    // without a manual navigation call.
    await tester.tap(find.byKey(const Key('sign_out_button')));
    await tester.pumpAndSettle();

    verify(() => authService.signOut()).called(1);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
    expect(router.state.matchedLocation, '/login');
  });
}
