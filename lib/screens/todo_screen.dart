import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/todo.dart';
import '../todos/bloc/todo_bloc.dart';
import '../todos/bloc/todo_event.dart';
import '../todos/bloc/todo_state.dart';

class TodoPage extends StatefulWidget {
  const TodoPage({super.key});

  @override
  State<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _addTodo(BuildContext context) {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    context.read<TodoBloc>().add(AddTodo(text));
    _input.clear();
  }

  void _removeTodo(BuildContext context, Todo todo) {
    context.read<TodoBloc>().add(RemoveTodo(todo.id));

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Todo deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            context.read<TodoBloc>().add(AddTodo(todo.title));
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TodoBloc, TodoState>(
      builder: (context, state) {
        final doneCount = state.todos.where((t) => t.completed).length;

        return Scaffold(
          appBar: AppBar(
            title: Text('todo (Done: $doneCount)'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Reload todos',
                onPressed: state.loading
                    ? null
                    : () => context.read<TodoBloc>().add(LoadTodos()),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: TextField(
                  controller: _input,
                  decoration: const InputDecoration(hintText: 'enter new'),
                  onSubmitted: (_) => _addTodo(context),
                ),
              ),
              Expanded(
                child: state.loading && state.todos.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : state.todos.isEmpty
                        ? Center(child: Text(state.error ?? 'No todos.'))
                        : ListView.builder(
                            itemCount: state.todos.length,
                            itemBuilder: (context, i) {
                              final todo = state.todos[i];
                              return Dismissible(
                                key: ValueKey(todo.id),
                                direction: DismissDirection.endToStart,
                                background: Container(color: Colors.red),
                                onDismissed: (_) => _removeTodo(context, todo),
                                child: TodoTile(
                                  todo: todo,
                                  onToggle: () => context
                                      .read<TodoBloc>()
                                      .add(ToggleTodo(todo.id)),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _addTodo(context),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}

class TodoTile extends StatelessWidget {
  const TodoTile({super.key, required this.todo, required this.onToggle});

  final Todo todo;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Checkbox(value: todo.completed, onChanged: (_) => onToggle()),
        title: Text(todo.title),
      ),
    );
  }
}