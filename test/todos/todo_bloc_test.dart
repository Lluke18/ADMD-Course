import 'package:admd/models/todo.dart';
import 'package:admd/todos/bloc/todo_bloc.dart';
import 'package:admd/todos/bloc/todo_event.dart';
import 'package:admd/todos/bloc/todo_state.dart';
import 'package:admd/todos/todo_repository.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockTodoRepository extends Mock implements TodoRepository {}

void main() {
  late MockTodoRepository repo;

  setUp(() {
    repo = MockTodoRepository();
  });

  blocTest<TodoBloc, TodoState>(
    'add then toggle emits two states in order',
    build: () => TodoBloc(repo),
    act: (bloc) => bloc
      ..add(AddTodo('Milk'))
      ..add(ToggleTodo(1)),
    expect: () => [
      const TodoState(
        todos: [Todo(userId: 1, id: 1, title: 'Milk', completed: false)],
      ),
      const TodoState(
        todos: [Todo(userId: 1, id: 1, title: 'Milk', completed: true)],
      ),
    ],
  );
}