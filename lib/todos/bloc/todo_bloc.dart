import 'dart:math';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/todo.dart';
import '../todo_repository.dart';
import 'todo_event.dart';
import 'todo_state.dart';

class TodoBloc extends Bloc<TodoEvent, TodoState> {
  TodoBloc(this._repo) : super(const TodoState()) {
    on<LoadTodos>(_onLoad);
    on<AddTodo>(_onAdd);
    on<ToggleTodo>(_onToggle);
    on<RemoveTodo>(_onRemove);
  }

  final TodoRepository _repo;
  int _nextId = 1;

  Future<void> _onLoad(LoadTodos event, Emitter<TodoState> emit) async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final todos = await _repo.fetchTodos();
      _nextId = todos.fold<int>(0, (m, t) => max(m, t.id)) + 1;
      emit(TodoState(todos: todos, loading: false));
    } catch (_) {
      emit(state.copyWith(loading: false, error: 'Could not load todos'));
    }
  }

  void _onAdd(AddTodo event, Emitter<TodoState> emit) {
    final title = event.title.trim();
    if (title.isEmpty) return;
    final todo = Todo(
      userId: 1,
      id: _nextId++,
      title: title,
      completed: false,
    );
    emit(state.copyWith(todos: [...state.todos, todo], clearError: true));
  }

  void _onToggle(ToggleTodo event, Emitter<TodoState> emit) {
    emit(
      state.copyWith(
        todos: [
          for (final t in state.todos)
            if (t.id == event.id) t.copyWith(completed: !t.completed) else t,
        ],
      ),
    );
  }

  void _onRemove(RemoveTodo event, Emitter<TodoState> emit) {
    emit(
      state.copyWith(
        todos: state.todos.where((t) => t.id != event.id).toList(),
      ),
    );
  }
}