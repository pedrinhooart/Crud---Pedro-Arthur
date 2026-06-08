import 'package:flutter/material.dart';

import 'tasks.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.taskStore});

  final TaskStore? taskStore;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lista de Tarefas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
        useMaterial3: true,
      ),
      home: TaskListPage(taskStore: taskStore ?? TaskRepository()),
    );
  }
}

class TaskListPage extends StatefulWidget {
  const TaskListPage({super.key, required this.taskStore});

  final TaskStore taskStore;

  @override
  State<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends State<TaskListPage> {
  final _newTaskController = TextEditingController();
  final _searchIdController = TextEditingController();

  List<Task> _tasks = [];
  Task? _taskById;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  @override
  void dispose() {
    _newTaskController.dispose();
    _searchIdController.dispose();
    super.dispose();
  }

  Future<void> _loadTasks() async {
    setState(() => _loading = true);

    try {
      final tasks = await widget.taskStore.getAllTasks();
      if (!mounted) return;
      setState(() {
        _tasks = tasks;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showMessage('Erro ao listar tarefas: $error');
    }
  }

  Future<void> _reloadData() async {
    await _loadTasks();

    final searchedId = _taskById?.id;
    if (searchedId == null) return;

    try {
      final task = await widget.taskStore.getTaskById(searchedId);
      if (!mounted) return;
      setState(() => _taskById = task);
    } catch (error) {
      if (!mounted) return;
      _showMessage('Erro ao atualizar busca por ID: $error');
    }
  }

  Future<void> _createTask() async {
    final text = _newTaskController.text.trim();

    if (text.isEmpty) {
      _showMessage('Informe a tarefa.');
      return;
    }

    try {
      final task = await widget.taskStore.createTask(text);
      if (!mounted) return;

      _newTaskController.clear();
      await _reloadData();
      if (!mounted) return;
      _showMessage('Tarefa ${task.id} criada.');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Erro ao criar tarefa: $error');
    }
  }

  Future<void> _searchById() async {
    final id = int.tryParse(_searchIdController.text.trim());

    if (id == null || id <= 0) {
      _showMessage('Informe um ID valido.');
      return;
    }

    try {
      final task = await widget.taskStore.getTaskById(id);
      if (!mounted) return;

      setState(() => _taskById = task);
      _showMessage(
        task == null ? 'Nenhuma tarefa encontrada.' : 'Tarefa $id encontrada.',
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage('Erro ao buscar por ID: $error');
    }
  }

  Future<void> _updateTask(Task task, {bool showMessage = true}) async {
    try {
      final affectedRows = await widget.taskStore.updateTask(task);
      if (!mounted) return;

      if (affectedRows == 0) {
        _showMessage('Tarefa nao encontrada.');
        return;
      }

      await _reloadData();
      if (!mounted) return;

      if (showMessage) {
        _showMessage('Tarefa ${task.id} atualizada.');
      }
    } catch (error) {
      if (!mounted) return;
      _showMessage('Erro ao atualizar tarefa: $error');
    }
  }

  Future<void> _toggleDone(Task task, bool? done) async {
    if (done == null) return;
    await _updateTask(task.copyWith(done: done), showMessage: false);
  }

  Future<void> _openEditDialog(Task task) async {
    final controller = TextEditingController(text: task.task);
    var done = task.done;

    final updatedTask = await showDialog<Task>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Atualizar tarefa ${task.id}'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: controller,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Tarefa',
                      prefixIcon: Icon(Icons.edit_note),
                    ),
                    textCapitalization: TextCapitalization.sentences,
                  ),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    value: done,
                    onChanged: (value) {
                      setDialogState(() => done = value ?? false);
                    },
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Concluida'),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton.icon(
                  onPressed: () {
                    final text = controller.text.trim();
                    if (text.isEmpty) return;

                    Navigator.of(
                      context,
                    ).pop(task.copyWith(task: text, done: done));
                  },
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Salvar'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();

    if (!mounted || updatedTask == null) return;
    await _updateTask(updatedTask);
  }

  Future<void> _confirmDelete(Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Excluir tarefa ${task.id}?'),
          content: Text(task.task),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(true),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true || task.id == null) return;

    try {
      final affectedRows = await widget.taskStore.deleteTask(task.id!);
      if (!mounted) return;

      if (affectedRows == 0) {
        _showMessage('Tarefa nao encontrada.');
        return;
      }

      await _reloadData();
      if (!mounted) return;
      _showMessage('Tarefa ${task.id} excluida.');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Erro ao excluir tarefa: $error');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    return '${_twoDigits(local.day)}/${_twoDigits(local.month)}/${local.year} '
        '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lista de Tarefas'),
        actions: [
          IconButton(
            onPressed: _loadTasks,
            tooltip: 'Listar tudo',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildCreateSection(context),
                const SizedBox(height: 16),
                _buildSearchSection(context),
                const SizedBox(height: 20),
                _buildListHeader(context),
                const SizedBox(height: 8),
                if (_loading) const LinearProgressIndicator(),
                const SizedBox(height: 8),
                _buildTaskList(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCreateSection(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Nova tarefa', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('new-task-field'),
              controller: _newTaskController,
              decoration: const InputDecoration(
                labelText: 'Descricao',
                prefixIcon: Icon(Icons.task_outlined),
              ),
              onSubmitted: (_) => _createTask(),
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                key: const ValueKey('create-task-button'),
                onPressed: _createTask,
                icon: const Icon(Icons.add),
                label: const Text('Criar'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchSection(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Buscar por ID',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 520;

                final field = TextField(
                  key: const ValueKey('search-id-field'),
                  controller: _searchIdController,
                  decoration: const InputDecoration(
                    labelText: 'ID',
                    prefixIcon: Icon(Icons.tag),
                  ),
                  keyboardType: TextInputType.number,
                  onSubmitted: (_) => _searchById(),
                );

                final button = FilledButton.icon(
                  key: const ValueKey('search-id-button'),
                  onPressed: _searchById,
                  icon: const Icon(Icons.search),
                  label: const Text('Buscar'),
                );

                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [field, const SizedBox(height: 12), button],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: field),
                    const SizedBox(width: 12),
                    button,
                  ],
                );
              },
            ),
            if (_taskById != null) ...[
              const SizedBox(height: 12),
              _buildSearchResult(_taskById!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResult(Task task) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Checkbox(
          value: task.done,
          onChanged: (value) => _toggleDone(task, value),
        ),
        title: Text(
          task.task,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            decoration: task.done ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Text(
          'ID ${task.id} | Criada em ${_formatDate(task.created)}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: () => _openEditDialog(task),
              tooltip: 'Editar',
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              onPressed: () => _confirmDelete(task),
              tooltip: 'Excluir',
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListHeader(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Todas as tarefas',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        Chip(
          avatar: const Icon(Icons.format_list_numbered, size: 18),
          label: Text('${_tasks.length}'),
        ),
      ],
    );
  }

  Widget _buildTaskList(BuildContext context) {
    if (!_loading && _tasks.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 36),
        child: Center(child: Text('Nenhuma tarefa cadastrada.')),
      );
    }

    return Column(children: _tasks.map(_buildTaskCard).toList());
  }

  Widget _buildTaskCard(Task task) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          children: [
            Checkbox(
              value: task.done,
              onChanged: (value) => _toggleDone(task, value),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.task,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      decoration: task.done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'ID ${task.id} | Criada em ${_formatDate(task.created)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => _openEditDialog(task),
              tooltip: 'Editar',
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              onPressed: () => _confirmDelete(task),
              tooltip: 'Excluir',
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }
}
