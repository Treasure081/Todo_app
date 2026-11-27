import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  await Hive.openBox('tasks');

  // Remove only the old test tasks.
  await removeOldTestTasks();

  runApp(const MyApp());
}

Future<void> removeOldTestTasks() async {
  final box = Hive.box('tasks');

  const oldTasks = {
    'complete my assignment',
    'complete assignment',
    'my first task',
    'first task',
  };

  for (final key in box.keys.toList()) {
    final value = box.get(key);
    String title = '';

    if (value is Map) {
      title = (value['task'] ?? value['title'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
    }

    if (oldTasks.contains(title)) {
      await box.delete(key);
    }
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const lavender = Color(0xFF9B7BEA);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'My Daily Planner',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: lavender),
        scaffoldBackgroundColor: const Color(0xFFFFF9FF),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFFF9FF),
          foregroundColor: Color(0xFF29252E),
          elevation: 0,
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(0xFFEBDDFF),
          foregroundColor: Color(0xFF60439B),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  void showAddTaskDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AddTaskDialog(
          onSave: (title) async {
            await Hive.box('tasks').add({
              'task': title,
              'timestamp': DateTime.now().toIso8601String(),
              'isDone': false,
            });
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasksBox = Hive.box('tasks');

    return Scaffold(
      appBar: AppBar(title: const Text('My Daily Planner')),

      body: Column(
        children: [
          const SizedBox(height: 20),

          const Text(
            'My Tasks',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 20),

          Expanded(
            child: ValueListenableBuilder<Box<dynamic>>(
              valueListenable: tasksBox.listenable(),
              builder: (context, box, _) {
                final taskKeys = box.keys.toList();

                if (taskKeys.isEmpty) {
                  return const Center(
                    child: Text('Your tasks will appear here'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
                  itemCount: taskKeys.length,
                  itemBuilder: (context, index) {
                    final key = taskKeys[index];
                    final storedValue = box.get(key);

                    if (storedValue is! Map) {
                      return const SizedBox.shrink();
                    }

                    final task = Map<dynamic, dynamic>.from(storedValue);

                    final title = (task['task'] ?? '').toString();
                    final isDone = task['isDone'] == true;

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      child: ListTile(
                        leading: Checkbox(
                          value: isDone,
                          onChanged: (checked) async {
                            final updatedTask = Map<dynamic, dynamic>.from(
                              task,
                            );

                            updatedTask['isDone'] = checked ?? false;

                            await box.put(key, updatedTask);
                          },
                        ),

                        title: Text(
                          title,
                          style: TextStyle(
                            decoration: isDone
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                            color: isDone ? Colors.grey : null,
                          ),
                        ),

                        trailing: IconButton(
                          tooltip: 'Delete task',
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                          onPressed: () async {
                            await box.delete(key);
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () => showAddTaskDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}

// Separate dialog to manage the text controller safely.
class AddTaskDialog extends StatefulWidget {
  const AddTaskDialog({super.key, required this.onSave});

  final Future<void> Function(String title) onSave;

  @override
  State<AddTaskDialog> createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends State<AddTaskDialog> {
  final TextEditingController controller = TextEditingController();

  bool isSaving = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> saveTask() async {
    final title = controller.text.trim();

    if (title.isEmpty || isSaving) return;

    setState(() {
      isSaving = true;
    });

    try {
      await widget.onSave(title);

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          isSaving = false;
        });

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not save task: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add New Task'),

      content: TextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(hintText: 'Enter your task'),
        onSubmitted: (_) => saveTask(),
      ),

      actions: [
        TextButton(
          onPressed: isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),

        FilledButton(
          onPressed: isSaving ? null : saveTask,
          child: isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Add'),
        ),
      ],
    );
  }
}
