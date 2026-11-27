import 'package:equatable/equatable.dart';
import '../../models/todo.dart';

class TodoState extends Equatable {
  final List<Todo> todos;
  final bool loading;
  final String? error;

  const TodoState({
    this.todos = const [],
    this.loading = false,
    this.error,
  });

  TodoState copyWith({
    List<Todo>? todos,
    bool? loading,
    String? error,
    bool clearError = false,
  }) {
    return TodoState(
      todos: todos ?? this.todos,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [todos, loading, error];
}