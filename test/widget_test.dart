import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/tasks.dart';

void main() {
  testWidgets('creates and lists a task', (WidgetTester tester) async {
    final store = _FakeTaskStore();

    await tester.pumpWidget(MyApp(taskStore: store));
    await tester.pumpAndSettle();

    expect(find.text('Lista de Tarefas'), findsOneWidget);
    expect(find.text('Nenhuma tarefa cadastrada.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('new-task-field')),
      'Estudar SQLite',
    );
    await tester.tap(find.byKey(const ValueKey('create-task-button')));
    await tester.pumpAndSettle();

    expect(find.text('Estudar SQLite'), findsOneWidget);
    expect(find.text('Nenhuma tarefa cadastrada.'), findsNothing);
  });
}

class _FakeTaskStore implements TaskStore {
  final List<Task> _tasks = [];
  int _nextId = 1;

  @override
  Future<Task> createTask(String task) async {
    final newTask = Task(
      id: _nextId++,
      task: task,
      done: false,
      created: DateTime(2026),
    );
    _tasks.insert(0, newTask);
    return newTask;
  }

  @override
  Future<int> deleteTask(int id) async {
    final before = _tasks.length;
    _tasks.removeWhere((task) => task.id == id);
    return before - _tasks.length;
  }

  @override
  Future<List<Task>> getAllTasks() async => List.unmodifiable(_tasks);

  @override
  Future<Task?> getTaskById(int id) async {
    for (final task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  @override
  Future<int> updateTask(Task task) async {
    final index = _tasks.indexWhere((item) => item.id == task.id);
    if (index == -1) return 0;
    _tasks[index] = task;
    return 1;
  }
}
