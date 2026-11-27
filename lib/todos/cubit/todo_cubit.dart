import 'dart:math';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../api/todo_api.dart';
import '../../models/todo.dart';
import 'todo_state.dart';

class TodoCubit extends Cubit<TodoState> {
  TodoCubit() : super(const TodoState());

  int _nextId = 1;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    final fetched = await fetchTodos();
    _nextId = fetched.fold<int>(0, (m, t) => max(m, t.id)) + 1;
    emit(TodoState(todos: fetched, loading: false));
  }

  void add(String title) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final newTodo = Todo(
      userId: 1,
      id: _nextId++,
      title: trimmed,
      completed: false,
    );
    emit(state.copyWith(todos: [...state.todos, newTodo]));
  }

  void toggle(int id) {
    emit(
      state.copyWith(
        todos: [
          for (final t in state.todos)
            if (t.id == id) t.copyWith(completed: !t.completed) else t,
        ],
      ),
    );
  }

  void remove(int id) {
    emit(
      state.copyWith(
        todos: state.todos.where((t) => t.id != id).toList(),
      ),
    );
  }
}