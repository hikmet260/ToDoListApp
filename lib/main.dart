import 'package:flutter/material.dart';

void main() => runApp(const App());

class Todo {
  Todo(this.title, {this.done = false});
  String title;
  bool done;
}

class App extends StatefulWidget {
  const App({super.key});
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final todos = <Todo>[Todo('Buy milk'), Todo('Submit assignment')];
  String filter = 'all';
  bool dark = false;
  Color accent = Colors.indigo;
  Todo? deleted;
  int deletedAt = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData.from(colorScheme: ColorScheme.fromSeed(seedColor: accent)),
      darkTheme: ThemeData.from(
        colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark),
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => HomePage(
              todos: todos,
              filter: filter,
              onFilter: (f) => setState(() => filter = f),
              onChange: () => setState(() {}),
              onDelete: (ctx, i) {
                deleted = todos.removeAt(i);
                deletedAt = i;
                setState(() {});
                ScaffoldMessenger.of(ctx).clearSnackBars();
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(
                    content: const Text('Task deleted'),
                    action: SnackBarAction(
                      label: 'Undo',
                      onPressed: () {
                        if (deleted == null) return;
                        todos.insert(deletedAt.clamp(0, todos.length), deleted!);
                        deleted = null;
                        setState(() {});
                      },
                    ),
                  ),
                );
              },
            ),
        '/settings': (_) => SettingsPage(
              dark: dark,
              accent: accent,
              count: todos.length,
              onDark: (v) => setState(() => dark = v),
              onAccent: (c) => setState(() => accent = c),
            ),
      },
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.todos,
    required this.filter,
    required this.onFilter,
    required this.onChange,
    required this.onDelete,
  });

  final List<Todo> todos;
  final String filter;
  final ValueChanged<String> onFilter;
  final VoidCallback onChange;
  final void Function(BuildContext, int) onDelete;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final box = TextEditingController();

  void add() {
    final text = box.text.trim();
    if (text.isEmpty) return;
    widget.todos.insert(0, Todo(text));
    box.clear();
    widget.onChange();
  }

  void edit(Todo t) {
    final c = TextEditingController(text: t.title);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit'),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (c.text.trim().isNotEmpty) t.title = c.text.trim();
              widget.onChange();
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.todos.where((t) {
      if (widget.filter == 'done') return t.done;
      if (widget.filter == 'open') return !t.done;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Todo')),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (i) {
          if (i == 1) Navigator.pushReplacementNamed(context, '/settings');
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.list), label: 'Tasks'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(child: TextField(controller: box, onSubmitted: (_) => add())),
                const SizedBox(width: 8),
                FilledButton(onPressed: add, child: const Text('Add')),
              ],
            ),
          ),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'all', label: Text('All')),
              ButtonSegment(value: 'open', label: Text('Open')),
              ButtonSegment(value: 'done', label: Text('Done')),
            ],
            selected: {widget.filter},
            onSelectionChanged: (s) => widget.onFilter(s.first),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: ListView.builder(
                key: ValueKey(widget.filter),
                itemCount: list.length,
                itemBuilder: (ctx, i) {
                  final t = list[i];
                  final realIndex = widget.todos.indexOf(t);
                  return ListTile(
                    leading: Checkbox(
                      value: t.done,
                      onChanged: (v) {
                        t.done = v ?? false;
                        widget.onChange();
                      },
                    ),
                    title: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 180),
                      style: TextStyle(
                        color: Theme.of(ctx).colorScheme.onSurface,
                        decoration: t.done ? TextDecoration.lineThrough : null,
                      ),
                      child: Text(t.title),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(icon: const Icon(Icons.edit), onPressed: () => edit(t)),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => widget.onDelete(ctx, realIndex),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.dark,
    required this.accent,
    required this.count,
    required this.onDark,
    required this.onAccent,
  });

  final bool dark;
  final Color accent;
  final int count;
  final ValueChanged<bool> onDark;
  final ValueChanged<Color> onAccent;

  @override
  Widget build(BuildContext context) {
    final colors = [Colors.indigo, Colors.teal, Colors.orange, Colors.pink];
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 1,
        onDestinationSelected: (i) {
          if (i == 0) Navigator.pushReplacementNamed(context, '/');
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.list), label: 'Tasks'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(title: const Text('Dark mode'), value: dark, onChanged: onDark),
          const SizedBox(height: 12),
          const Text('Accent'),
          Wrap(
            spacing: 8,
            children: colors.map((c) {
              return ChoiceChip(
                label: const Text(' '),
                avatar: CircleAvatar(backgroundColor: c),
                selected: accent == c,
                onSelected: (_) => onAccent(c),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          Text('Total tasks: $count'),
        ],
      ),
    );
  }
}
