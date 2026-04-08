import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../models/task_model.dart';
import '../../../services/database_service.dart';

class AslabTaskListScreen extends StatefulWidget {
  const AslabTaskListScreen({super.key});

  @override
  State<AslabTaskListScreen> createState() => _AslabTaskListScreenState();
}

class _AslabTaskListScreenState extends State<AslabTaskListScreen> {
  final String _userId = FirebaseAuth.instance.currentUser?.uid ?? '';
  List<TaskModel> _allTasks = [];
  StreamSubscription? _assignedSub;
  StreamSubscription? _reviewerSub;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    if (_userId.isNotEmpty) {
      _initStreams();
    }
  }

  void _initStreams() {
    final db = DatabaseService();

    // Listen to assigned tasks
    _assignedSub = db.getUserTasks(_userId).listen((tasks) {
      _updateTasks(assigned: tasks);
    });

    // Listen to reviewer tasks
    _reviewerSub = db.getReviewerTasks(_userId).listen((tasks) {
      _updateTasks(reviewer: tasks);
    });
  }

  List<TaskModel> _assignedTasks = [];
  List<TaskModel> _reviewerTasks = [];

  void _updateTasks({List<TaskModel>? assigned, List<TaskModel>? reviewer}) {
    if (assigned != null) _assignedTasks = assigned;
    if (reviewer != null) _reviewerTasks = reviewer;

    // Merge and remove duplicates
    final Map<String, TaskModel> uniqueTasks = {};
    for (var task in _assignedTasks) {
      uniqueTasks[task.id] = task;
    }
    for (var task in _reviewerTasks) {
      uniqueTasks[task.id] = task;
    }

    if (mounted) {
      setState(() {
        _allTasks = uniqueTasks.values.toList();
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _assignedSub?.cancel();
    _reviewerSub?.cancel();
    super.dispose();
  }

  void _showStatusUpdateDialog(TaskModel task) {
    final isAssignee = task.assignedTo.contains(_userId);
    final isReviewer = task.assignedReviewer == _userId;

    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Update Status',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              if (isAssignee && task.status == 'todo')
                ListTile(
                  leading: const Icon(Icons.play_arrow, color: Colors.blue),
                  title: const Text('Start Working (Ongoing)'),
                  onTap: () {
                    DatabaseService().updateTaskStatus(task.id, 'ongoing');
                    Navigator.pop(context);
                  },
                ),
              if (isAssignee && task.status == 'ongoing')
                ListTile(
                  leading: const Icon(Icons.rate_review, color: Colors.orange),
                  title: const Text('Request Review'),
                  onTap: () {
                    DatabaseService().updateTaskStatus(task.id, 'need_review');
                    Navigator.pop(context);
                  },
                ),
              if (isReviewer && task.status == 'need_review') ...[
                ListTile(
                  leading: const Icon(Icons.check_circle, color: Colors.green),
                  title: const Text('Approve (Done)'),
                  onTap: () {
                    DatabaseService().updateTaskStatus(task.id, 'done');
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.cancel, color: Colors.red),
                  title: const Text('Reject (Back to Ongoing)'),
                  onTap: () {
                    DatabaseService().updateTaskStatus(task.id, 'ongoing');
                    Navigator.pop(context);
                  },
                ),
              ],
              if (!((isAssignee &&
                      (task.status == 'todo' || task.status == 'ongoing')) ||
                  (isReviewer && task.status == 'need_review')))
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text(
                    'No actions available for your role in this status.',
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_userId.isEmpty) {
      return const Scaffold(body: Center(child: Text('Not logged in')));
    }

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Tasks'),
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
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _buildTaskList('todo'),
                  _buildTaskList('ongoing'),
                  _buildTaskList('need_review'),
                  _buildTaskList('done'),
                ],
              ),
      ),
    );
  }

  Widget _buildTaskList(String status) {
    final tasks = _allTasks.where((t) => t.status == status).toList();
    // Sort by deadline
    tasks.sort((a, b) => a.deadline.compareTo(b.deadline));

    if (tasks.isEmpty) {
      return Center(child: Text('No tasks in $status'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: tasks.length,
      itemBuilder: (context, index) {
        final task = tasks[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: InkWell(
            onTap: () => _showStatusUpdateDialog(task),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                      if (task.assignedReviewer == _userId)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.purple.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Reviewer',
                            style: TextStyle(
                              color: Colors.purple,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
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
                          const Icon(Icons.link, color: Colors.blue, size: 16),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              task.attachmentUrl!,
                              style: const TextStyle(
                                color: Colors.blue,
                                decoration: TextDecoration.underline,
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
                        DateFormat('dd MMM yyyy').format(task.deadline),
                        style: TextStyle(
                          color:
                              task.deadline.isBefore(DateTime.now()) &&
                                  task.status != 'done'
                              ? Colors.red
                              : Colors.grey,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
