import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'auth/auth_service.dart';
import 'firebase_options.dart';
import 'router/app_router.dart';
import 'todos/bloc/todo_bloc.dart';
import 'todos/bloc/todo_event.dart';
import 'todos/todo_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final authService = AuthService();
  await authService.initialize();

  runApp(
    BlocProvider(
      create: (_) => TodoBloc(TodoRepository(Dio()))..add(LoadTodos()),
      child: MyApp(authService: authService),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    this.authService,
    this.router,
  });

  final AuthService? authService;
  final GoRouter? router;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final GoRouter _router;
  late final bool _ownsRouter;

  @override
  void initState() {
    super.initState();
    _ownsRouter = widget.router == null;
    _router = widget.router ?? createAppRouter(authService: widget.authService);
  }

  @override
  void dispose() {
    if (_ownsRouter) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'ADMD Lab 6',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      routerConfig: _router,
    );
  }
}
