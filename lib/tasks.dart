import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class Task {
  const Task({
    this.id,
    required this.task,
    required this.done,
    required this.created,
  });

  final int? id;
  final String task;
  final bool done;
  final DateTime created;

  Task copyWith({int? id, String? task, bool? done, DateTime? created}) {
    return Task(
      id: id ?? this.id,
      task: task ?? this.task,
      done: done ?? this.done,
      created: created ?? this.created,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'task': task,
      'done': done ? 1 : 0,
      'created': created.toIso8601String(),
    };
  }

  factory Task.fromMap(Map<String, Object?> map) {
    return Task(
      id: map['id'] as int?,
      task: map['task'] as String,
      done: (map['done'] as int) == 1,
      created: DateTime.parse(map['created'] as String),
    );
  }
}

abstract class TaskStore {
  Future<Task> createTask(String task);
  Future<List<Task>> getAllTasks();
  Future<Task?> getTaskById(int id);
  Future<int> updateTask(Task task);
  Future<int> deleteTask(int id);
}

class ConnectionDb {
  static final ConnectionDb instance = ConnectionDb._init();
  static Database? _database;

  ConnectionDb._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('task_db.db');
    return _database!;
  }

  Future<Database> _initDB(String dbName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, dbName);

    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE tasks (
        id      INTEGER PRIMARY KEY AUTOINCREMENT,
        task    TEXT    NOT NULL,
        done    INTEGER NOT NULL,
        created TEXT    NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {}

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}

class TaskRepository implements TaskStore {
  TaskRepository({ConnectionDb? connection})
    : _connection = connection ?? ConnectionDb.instance;

  final ConnectionDb _connection;

  @override
  Future<Task> createTask(String task) async {
    final db = await _connection.database;
    final newTask = Task(task: task, done: false, created: DateTime.now());
    final id = await db.insert('tasks', newTask.toMap());
    return newTask.copyWith(id: id);
  }

  @override
  Future<List<Task>> getAllTasks() async {
    final db = await _connection.database;
    final maps = await db.query('tasks', orderBy: 'id DESC');
    return maps.map(Task.fromMap).toList();
  }

  @override
  Future<Task?> getTaskById(int id) async {
    final db = await _connection.database;
    final maps = await db.query(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return Task.fromMap(maps.first);
  }

  @override
  Future<int> updateTask(Task task) async {
    if (task.id == null) {
      throw ArgumentError('A tarefa precisa ter ID para ser atualizada.');
    }

    final db = await _connection.database;
    return db.update(
      'tasks',
      task.toMap(),
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  @override
  Future<int> deleteTask(int id) async {
    final db = await _connection.database;
    return db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }
}
