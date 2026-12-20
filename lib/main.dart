import 'package:flutter/material.dart';

void main() => runApp(const App());

class TodoItem {
  TodoItem({
    required this.id,
    required this.title,
    this.note = '',
    this.dueDate,
    this.isDone = false,
  });

  final String id;
  final String title;
  final String note;
  final DateTime? dueDate;
  final bool isDone;

  TodoItem copyWith({
    String? title,
    String? note,
    DateTime? dueDate,
    bool clearDueDate = false,
    bool? isDone,
  }) {
    return TodoItem(
      id: id,
      title: title ?? this.title,
      note: note ?? this.note,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      isDone: isDone ?? this.isDone,
    );
  }
}

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final List<TodoItem> _todos = [
    TodoItem(
      id: '1',
      title: 'Review Flutter routing notes',
      note: 'Check /todo/new and /todo/:id edge cases',
      dueDate: DateTime.now().add(const Duration(days: 1)),
    ),
  ];

  ThemeMode _themeMode = ThemeMode.system;
  Color _accent = Colors.indigo;
  int _nextId = 2;

  void _upsertTodo({
    String? id,
    required String title,
    required String note,
    DateTime? dueDate,
  }) {
    setState(() {
      if (id == null) {
        _todos.insert(
          0,
          TodoItem(
            id: '${_nextId++}',
            title: title.trim(),
            note: note.trim(),
            dueDate: dueDate,
          ),
        );
      } else {
        final index = _todos.indexWhere((t) => t.id == id);
        if (index != -1) {
          _todos[index] = _todos[index].copyWith(
            title: title.trim(),
            note: note.trim(),
            dueDate: dueDate,
            clearDueDate: dueDate == null,
          );
        }
      }
    });
  }

  void _toggleDone(String id) {
    setState(() {
      final index = _todos.indexWhere((t) => t.id == id);
      if (index != -1) {
        _todos[index] = _todos[index].copyWith(isDone: !_todos[index].isDone);
      }
    });
  }

  TodoItem? _deleteTodo(String id) {
    final index = _todos.indexWhere((t) => t.id == id);
    if (index == -1) return null;
    final removed = _todos[index];
    setState(() => _todos.removeAt(index));
    return removed;
  }

  void _restoreTodo(TodoItem item) {
    setState(() {
      if (_todos.none((t) => t.id == item.id)) {
        _todos.insert(0, item);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lightScheme = ColorScheme.fromSeed(
      seedColor: _accent,
      brightness: Brightness.light,
    );
    final darkScheme = ColorScheme.fromSeed(
      seedColor: _accent,
      brightness: Brightness.dark,
    );

    return MaterialApp(
      title: 'Todo List',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(colorScheme: lightScheme, useMaterial3: true),
      darkTheme: ThemeData(colorScheme: darkScheme, useMaterial3: true),
      initialRoute: '/',
      onGenerateRoute: (settings) {
        final name = settings.name ?? '/';

        if (name == '/') {
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => TodoListScreen(
              todos: _todos,
              themeMode: _themeMode,
              accent: _accent,
              onCycleTheme: () {
                setState(() {
                  _themeMode = switch (_themeMode) {
                    ThemeMode.system => ThemeMode.light,
                    ThemeMode.light => ThemeMode.dark,
                    ThemeMode.dark => ThemeMode.system,
                  };
                });
              },
              onSelectAccent: (color) => setState(() => _accent = color),
              onToggleDone: _toggleDone,
              onDeleteWithUndo: (context, todo) {
                final removed = _deleteTodo(todo.id);
                if (removed == null) return;
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text('Deleted "${removed.title}"'),
                      action: SnackBarAction(
                        label: 'Undo',
                        onPressed: () => _restoreTodo(removed),
                      ),
                    ),
                  );
              },
            ),
          );
        }

        if (name == '/todo/new') {
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => TodoDetailScreen(
              existing: null,
              onSave: (title, note, dueDate) => _upsertTodo(
                title: title,
                note: note,
                dueDate: dueDate,
              ),
            ),
          );
        }

        final uri = Uri.parse(name);
        if (uri.pathSegments.length == 2 && uri.pathSegments.first == 'todo') {
          final id = uri.pathSegments[1];
          TodoItem? match;
          for (final item in _todos) {
            if (item.id == id) {
              match = item;
              break;
            }
          }
          if (match == null) {
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => const NotFoundScreen(),
            );
          }
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => TodoDetailScreen(
              existing: match,
              onSave: (title, note, dueDate) => _upsertTodo(
                id: match!.id,
                title: title,
                note: note,
                dueDate: dueDate,
              ),
              onDelete: () => _deleteTodo(match!.id),
            ),
          );
        }

        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const NotFoundScreen(),
        );
      },
    );
  }
}

extension<T> on List<T> {
  bool none(bool Function(T) test) => !any(test);
}

class TodoListScreen extends StatelessWidget {
  const TodoListScreen({
    super.key,
    required this.todos,
    required this.themeMode,
    required this.accent,
    required this.onCycleTheme,
    required this.onSelectAccent,
    required this.onToggleDone,
    required this.onDeleteWithUndo,
  });

  final List<TodoItem> todos;
  final ThemeMode themeMode;
  final Color accent;
  final VoidCallback onCycleTheme;
  final ValueChanged<Color> onSelectAccent;
  final ValueChanged<String> onToggleDone;
  final void Function(BuildContext context, TodoItem todo) onDeleteWithUndo;

  static const _accents = [
    Colors.indigo,
    Colors.teal,
    Colors.deepOrange,
    Colors.purple,
  ];

  String _formatDate(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Todos'),
        actions: [
          PopupMenuButton<Color>(
            tooltip: 'Accent color',
            icon: const Icon(Icons.palette_outlined),
            onSelected: onSelectAccent,
            itemBuilder: (_) => _accents
                .map(
                  (c) => PopupMenuItem<Color>(
                    value: c,
                    child: Row(
                      children: [
                        CircleAvatar(backgroundColor: c, radius: 10),
                        const SizedBox(width: 10),
                        Text(c == accent ? 'Selected' : 'Accent'),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
          IconButton(
            tooltip: 'Cycle theme (${themeMode.name})',
            onPressed: onCycleTheme,
            icon: Icon(
              switch (themeMode) {
                ThemeMode.system => Icons.brightness_auto,
                ThemeMode.light => Icons.light_mode,
                ThemeMode.dark => Icons.dark_mode,
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, '/todo/new'),
        child: const Icon(Icons.add),
      ),
      body: todos.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('No todos yet.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => Navigator.pushNamed(context, '/todo/new'),
                    child: const Text('Add your first todo'),
                  ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: todos.length,
              itemBuilder: (context, index) {
                final todo = todos[index];
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: todo.isDone
                        ? Theme.of(context).colorScheme.surfaceContainerHighest
                        : Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    onTap: () => Navigator.pushNamed(context, '/todo/${todo.id}'),
                    leading: Checkbox(
                      value: todo.isDone,
                      onChanged: (_) => onToggleDone(todo.id),
                    ),
                    title: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 180),
                      style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                            decoration: todo.isDone
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                          ),
                      child: Text(todo.title),
                    ),
                    subtitle: todo.dueDate == null
                        ? null
                        : Text('Due: ${_formatDate(todo.dueDate!)}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => onDeleteWithUndo(context, todo),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class TodoDetailScreen extends StatefulWidget {
  const TodoDetailScreen({
    super.key,
    required this.existing,
    required this.onSave,
    this.onDelete,
  });

  final TodoItem? existing;
  final void Function(String title, String note, DateTime? dueDate) onSave;
  final VoidCallback? onDelete;

  @override
  State<TodoDetailScreen> createState() => _TodoDetailScreenState();
}

class _TodoDetailScreenState extends State<TodoDetailScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  DateTime? _dueDate;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.existing?.title ?? '');
    _noteController = TextEditingController(text: widget.existing?.note ?? '');
    _dueDate = widget.existing?.dueDate;
    _titleController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    final canSave = _titleController.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Todo Detail' : 'New Todo'),
        actions: [
          if (isEditing && widget.onDelete != null)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete),
              onPressed: () {
                widget.onDelete!();
                Navigator.pop(context);
              },
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _dueDate == null
                        ? 'Due date: None'
                        : 'Due date: ${_dueDate!.year}-${_dueDate!.month.toString().padLeft(2, '0')}-${_dueDate!.day.toString().padLeft(2, '0')}',
                  ),
                ),
                TextButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today),
                  label: const Text('Pick Date'),
                ),
                if (_dueDate != null)
                  IconButton(
                    tooltip: 'Clear date',
                    onPressed: () => setState(() => _dueDate = null),
                    icon: const Icon(Icons.clear),
                  ),
              ],
            ),
            const Spacer(),
            FilledButton(
              onPressed: canSave
                  ? () {
                      widget.onSave(
                        _titleController.text,
                        _noteController.text,
                        _dueDate,
                      );
                      Navigator.pop(context);
                    }
                  : null,
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Todo Detail')),
      body: const Center(child: Text('Todo not found')),
    );
  }
}
