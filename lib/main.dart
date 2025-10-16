import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'firebase_option.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aesthetic To-Do',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7B68EE)), // violet-blue
        scaffoldBackgroundColor: const Color(0xFFF2F3FF), // soft bluish background
        useMaterial3: true,
      ),
      home: const TodoListScreen(),
    );
  }
}

class TodoListScreen extends StatefulWidget {
  const TodoListScreen({super.key});

  @override
  State<TodoListScreen> createState() => _TodoListScreenState();
}

class _TodoListScreenState extends State<TodoListScreen> {
  final TextEditingController _taskController = TextEditingController();
  final CollectionReference _todoCollection =
  FirebaseFirestore.instance.collection('todos');

  Future<void> _addTask() async {
    if (_taskController.text.trim().isEmpty) return;
    await _todoCollection.add({
      'task': _taskController.text.trim(),
      'completed': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    _taskController.clear();
  }

  Future<void> _toggleComplete(String id, bool done) async {
    await _todoCollection.doc(id).update({'completed': !done});
  }

  Future<void> _deleteTask(String id) async {
    await _todoCollection.doc(id).delete();
  }

  Future<void> _editTask(String id, String current) async {
    final controller = TextEditingController(text: current);
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFFEAE6FF), // light violet
        title:
        const Text('Edit Task', style: TextStyle(fontWeight: FontWeight.w600)),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Enter new task',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                await _todoCollection
                    .doc(id)
                    .update({'task': controller.text.trim()});
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF9A89FF), // violet-blue button
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  String _formatDate(Timestamp? t) {
    if (t == null) return '';
    return DateFormat('MMM d, y').format(t.toDate());
  }

  @override
  Widget build(BuildContext context) {
    final pastelBlue = const Color(0xFFB3C7F9);
    final pastelViolet = const Color(0xFFD1B3FF);
    final pastelLavender = const Color(0xFFEAE6FF);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Tasks',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Color(0xFF2F2A4A), // dark bluish text
          ),
        ),
        centerTitle: true,
        backgroundColor: pastelLavender,
        elevation: 0,
      ),
      body: Column(
        children: [
          // input
          Padding(
            padding: const EdgeInsets.all(14),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  )
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: TextField(
                        controller: _taskController,
                        decoration: const InputDecoration(
                          hintText: "What's on your mind?",
                          border: InputBorder.none,
                        ),
                        onSubmitted: (_) => _addTask(),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle,
                        color: Color(0xFF7B68EE), size: 32), // blue-violet accent
                    onPressed: _addTask,
                  ),
                ],
              ),
            ),
          ),

          // list
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _todoCollection
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      '💫 No tasks yet 💫',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final doc = docs[i];
                    final data = doc.data() as Map<String, dynamic>;
                    final task = data['task'] ?? '';
                    final done = data['completed'] ?? false;
                    final date = _formatDate(data['createdAt']);

                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: done
                            ? pastelViolet.withOpacity(0.4)
                            : pastelBlue.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 5,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ListTile(
                        leading: Checkbox(
                          value: done,
                          activeColor: const Color(0xFF7B68EE),
                          onChanged: (_) => _toggleComplete(doc.id, done),
                        ),
                        title: Text(
                          task,
                          style: TextStyle(
                            decoration: done ? TextDecoration.lineThrough : null,
                            fontSize: 16,
                            color: done
                                ? Colors.grey.shade600
                                : const Color(0xFF1E1B38),
                          ),
                        ),
                        subtitle: Text(
                          date,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.black54),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () => _editTask(doc.id, task),
                              icon: const Icon(Icons.edit,
                                  size: 20, color: Color(0xFF6C63FF)),
                            ),
                            IconButton(
                              onPressed: () => _deleteTask(doc.id),
                              icon: const Icon(Icons.delete,
                                  color: Color(0xFFB37AFF), size: 20),
                            ),
                          ],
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
    );
  }
}
