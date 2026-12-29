import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_service.dart';
import '../screens/home_screen.dart';
import '../screens/live_screen.dart';
import '../screens/login_screen.dart';
import '../screens/todo_screen.dart';
import 'go_router_refresh_stream.dart';


GoRouter createAppRouter({
  AuthService? authService,
  Stream<dynamic>? authStream,
  bool Function()? isSignedIn,
  WebSocketChannelFactory? channelFactory,
  Uri? liveUri,
  String? initialLocation,
}) {
  final auth = authService ?? AuthService();
  final stream = authStream ?? auth.authStateChanges();
  final signedInCheck = isSignedIn ?? () => auth.currentUser != null;

  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: GoRouterRefreshStream(stream),
    redirect: (BuildContext context, GoRouterState state) {
      final signedIn = signedInCheck();
      final atLogin = state.matchedLocation == '/login';
      if (!signedIn && !atLogin) return '/login';
      if (signedIn && atLogin) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => LoginScreen(authService: auth),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => HomeScreen(authService: auth),
      ),
      GoRoute(
        path: '/live',
        builder: (context, state) => LiveScreen(
          uri: liveUri,
          channelFactory: channelFactory,
        ),
      ),
      GoRoute(
        path: '/todos',
        builder: (context, state) => const TodoPage(),
      ),
    ],
  );
}
