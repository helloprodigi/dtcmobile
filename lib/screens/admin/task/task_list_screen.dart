import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../models/task_model.dart';
import '../../../models/user_model.dart';
import '../../../services/database_service.dart';
import '../../../services/notification_service.dart';
import 'task_form_screen.dart';

class TaskListScreen extends StatelessWidget {
  const TaskListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tasks Management'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'To Do'),
              Tab(text: 'Ongoing'),
              Tab(text: 'Need Review'),
              Tab(text: 'Done'),
            ],
          ),
        ),
        body: StreamBuilder<List<UserModel>>(
          stream: DatabaseService().allUsers,
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final users = userSnapshot.data ?? [];
            final userMap = {for (var u in users) u.uid: u.name};

            return StreamBuilder<List<TaskModel>>(
              stream: DatabaseService().tasks,
              builder: (context, taskSnapshot) {
                if (taskSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final allTasks = taskSnapshot.data ?? [];

                return TabBarView(
                  children: [
                    TaskTabContent(
                      tasks: allTasks.where((t) => t.status == 'todo').toList(),
                      userMap: userMap,
                    ),
                    TaskTabContent(
                      tasks: allTasks
                          .where((t) => t.status == 'ongoing')
                          .toList(),
                      userMap: userMap,
                    ),
                    TaskTabContent(
                      tasks: allTasks
                          .where((t) => t.status == 'need_review')
                          .toList(),
                      userMap: userMap,
                    ),
                    TaskTabContent(
                      tasks: allTasks.where((t) => t.status == 'done').toList(),
                      userMap: userMap,
                    ),
                  ],
                );
              },
            );
          },
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const TaskFormScreen()),
            );
          },
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}

class TaskTabContent extends StatefulWidget {
  final List<TaskModel> tasks;
  final Map<String, String> userMap;

  const TaskTabContent({super.key, required this.tasks, required this.userMap});

  @override
  State<TaskTabContent> createState() => _TaskTabContentState();
}

class _TaskTabContentState extends State<TaskTabContent> {
  String _searchQuery = '';
  String _priorityFilter = 'All';

  void _showAdminActions(BuildContext context, TaskModel task) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Admin Actions',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    leading: const Icon(Icons.edit, color: Colors.blue),
                    title: const Text('Edit Task'),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TaskFormScreen(task: task),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.notifications,
                      color: Colors.green,
                    ),
                    title: const Text('Send Notification'),
                    onTap: () async {
                      Navigator.pop(context); // Close sheet first
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Sending notification...'),
                        ),
                      );

                      final targets = [...task.assignedTo];
                      if (task.assignedReviewer != null) {
                        targets.add(task.assignedReviewer!);
                      }

                      final message =
                          'Pengingat! Kamu memiliki tugas: "${task.title}".\n'
                          'Status: ${task.status.toUpperCase()}.\n'
                          'Prioritas: ${task.priority}\n'
                          'Deadline: ${DateFormat('dd MMM yyyy').format(task.deadline)}.';

                      await NotificationService().sendWhatsAppNotification(
                        userIds: targets,
                        message: message,
                      );

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Notification sent!')),
                        );
                      }
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.delete, color: Colors.red),
                    title: const Text('Delete Task'),
                    onTap: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Delete Task'),
                          content: const Text(
                            'Are you sure you want to delete this task?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text(
                                'Delete',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        await DatabaseService().deleteTask(task.id);
                        if (context.mounted) Navigator.pop(context);
                      }
                    },
                  ),
                  const Divider(),
                  const Text(
                    'Move Status To:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  ListTile(
                    title: const Text('To Do'),
                    onTap: () {
                      DatabaseService().updateTaskStatus(task.id, 'todo');
                      Navigator.pop(context);
                    },
                  ),
                  ListTile(
                    title: const Text('Ongoing'),
                    onTap: () {
                      DatabaseService().updateTaskStatus(task.id, 'ongoing');
                      Navigator.pop(context);
                    },
                  ),
                  ListTile(
                    title: const Text('Need Review'),
                    onTap: () {
                      DatabaseService().updateTaskStatus(
                        task.id,
                        'need_review',
                      );
                      Navigator.pop(context);
                    },
                  ),
                  ListTile(
                    title: const Text('Done'),
                    onTap: () {
                      DatabaseService().updateTaskStatus(task.id, 'done');
                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredTasks = widget.tasks.where((task) {
      final matchesSearch =
          task.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          task.description.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesPriority =
          _priorityFilter == 'All' || task.priority == _priorityFilter;
      return matchesSearch && matchesPriority;
    }).toList();

    filteredTasks.sort((a, b) => a.deadline.compareTo(b.deadline));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search tasks...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
              ),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: _priorityFilter,
                items: ['All', 'Urgent', 'High', 'Medium', 'Low']
                    .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                    .toList(),
                onChanged: (val) => setState(() => _priorityFilter = val!),
              ),
            ],
          ),
        ),
        Expanded(
          child: filteredTasks.isEmpty
              ? const Center(child: Text('No tasks found'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredTasks.length,
                  itemBuilder: (context, index) {
                    final task = filteredTasks[index];
                    final isOverdue =
                        task.deadline.isBefore(DateTime.now()) &&
                        task.status != 'done';
                    final assignedNames = task.assignedTo
                        .map((uid) => widget.userMap[uid] ?? 'Unknown')
                        .join(', ');
                    final reviewerName = task.assignedReviewer != null
                        ? (widget.userMap[task.assignedReviewer!] ?? 'Unknown')
                        : '-';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: InkWell(
                        onTap: () => _showAdminActions(context, task),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      task.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _getPriorityColor(task.priority),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      task.priority,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(task.description),
                              if (task.attachmentUrl != null &&
                                  task.attachmentUrl!.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                InkWell(
                                  onTap: () async {
                                    final uri = Uri.parse(task.attachmentUrl!);
                                    if (await canLaunchUrl(uri)) {
                                      await launchUrl(uri);
                                    }
                                  },
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.link,
                                        color: Colors.blue,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          task.attachmentUrl!,
                                          style: const TextStyle(
                                            color: Colors.blue,
                                            decoration:
                                                TextDecoration.underline,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.calendar_today,
                                    size: 16,
                                    color: Colors.grey,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${DateFormat('dd MMM yyyy').format(task.deadline)}${isOverdue ? ' (Terlambat)' : ''}',
                                    style: TextStyle(
                                      color: isOverdue
                                          ? Colors.red
                                          : Colors.grey,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Assigned to : $assignedNames',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                              Text(
                                'Reviewer : $reviewerName',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'Urgent':
        return Colors.red;
      case 'High':
        return Colors.orange;
      case 'Medium':
        return Colors.blue;
      case 'Low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }
}
