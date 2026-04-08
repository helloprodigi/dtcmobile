import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../models/task_model.dart';
import '../../../models/user_model.dart';
import '../../../services/database_service.dart';
import '../../../services/notification_service.dart';

class TaskFormScreen extends StatefulWidget {
  final TaskModel? task;
  const TaskFormScreen({super.key, this.task});

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _attachmentController = TextEditingController();
  DateTime? _deadline;
  final List<String> _selectedUserIds = [];
  String? _selectedReviewerId;
  String _priority = 'Medium';

  final List<String> _priorities = ['Urgent', 'High', 'Medium', 'Low'];

  @override
  void initState() {
    super.initState();
    if (widget.task != null) {
      _titleController.text = widget.task!.title;
      _descriptionController.text = widget.task!.description;
      _attachmentController.text = widget.task!.attachmentUrl ?? '';
      _deadline = widget.task!.deadline;
      _selectedUserIds.addAll(widget.task!.assignedTo);
      _selectedReviewerId = widget.task!.assignedReviewer;
      _priority = widget.task!.priority;
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _deadline = picked;
      });
    }
  }

  void _showMemberSelection() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StreamBuilder<List<UserModel>>(
          stream: DatabaseService().aslabs,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final allUsers = snapshot.data!;
            String searchQuery = '';

            return StatefulBuilder(
              builder: (context, setModalState) {
                final filteredUsers = allUsers.where((user) {
                  final query = searchQuery.toLowerCase();
                  return user.name.toLowerCase().contains(query) ||
                      user.position.toLowerCase().contains(query);
                }).toList();

                return DraggableScrollableSheet(
                  initialChildSize: 0.7,
                  minChildSize: 0.5,
                  maxChildSize: 0.9,
                  expand: false,
                  builder: (context, scrollController) {
                    return Column(
                      children: [
                        const Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Text(
                            'Select Members',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: TextField(
                            decoration: const InputDecoration(
                              labelText: 'Search Members (Name or Position)',
                              prefixIcon: Icon(Icons.search),
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (val) {
                              setModalState(() {
                                searchQuery = val;
                              });
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: ListView.builder(
                            controller: scrollController,
                            itemCount: filteredUsers.length,
                            itemBuilder: (context, index) {
                              final user = filteredUsers[index];
                              final isSelected = _selectedUserIds.contains(
                                user.uid,
                              );
                              return CheckboxListTile(
                                title: Text(user.name),
                                subtitle: Text(user.position),
                                value: isSelected,
                                onChanged: (val) {
                                  setModalState(() {
                                    if (val == true) {
                                      _selectedUserIds.add(user.uid);
                                    } else {
                                      _selectedUserIds.remove(user.uid);
                                    }
                                  });
                                  setState(() {}); // Update parent UI
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  void _showReviewerSelection() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StreamBuilder<List<UserModel>>(
          stream: DatabaseService().aslabs,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final allUsers = snapshot.data!;
            String searchQuery = '';

            return StatefulBuilder(
              builder: (context, setModalState) {
                final filteredUsers = allUsers.where((user) {
                  final query = searchQuery.toLowerCase();
                  return user.name.toLowerCase().contains(query) ||
                      user.position.toLowerCase().contains(query);
                }).toList();

                return DraggableScrollableSheet(
                  initialChildSize: 0.7,
                  minChildSize: 0.5,
                  maxChildSize: 0.9,
                  expand: false,
                  builder: (context, scrollController) {
                    return Column(
                      children: [
                        const Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Text(
                            'Select Reviewer',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: TextField(
                            decoration: const InputDecoration(
                              labelText: 'Search Reviewer (Name or Position)',
                              prefixIcon: Icon(Icons.search),
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (val) {
                              setModalState(() {
                                searchQuery = val;
                              });
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: ListView.builder(
                            controller: scrollController,
                            itemCount: filteredUsers.length,
                            itemBuilder: (context, index) {
                              final user = filteredUsers[index];
                              return ListTile(
                                title: Text(user.name),
                                subtitle: Text(user.position),
                                trailing: _selectedReviewerId == user.uid
                                    ? const Icon(
                                        Icons.check,
                                        color: Colors.green,
                                      )
                                    : null,
                                onTap: () {
                                  setState(() {
                                    _selectedReviewerId = user.uid;
                                  });
                                  Navigator.pop(context);
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      if (_deadline == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a deadline')),
        );
        return;
      }
      if (_selectedUserIds.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please assign to at least one member')),
        );
        return;
      }

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final task = TaskModel(
        id: widget.task?.id ?? '', // Use existing ID if editing
        title: _titleController.text,
        description: _descriptionController.text,
        attachmentUrl: _attachmentController.text.isNotEmpty
            ? _attachmentController.text
            : null,
        deadline: _deadline!,
        assignedTo: _selectedUserIds,
        assignedReviewer: _selectedReviewerId,
        status: widget.task?.status ?? 'todo',
        priority: _priority,
        createdBy: widget.task?.createdBy ?? user.uid,
      );

      try {
        if (widget.task == null) {
          await DatabaseService().createTask(task);
        } else {
          await DatabaseService().updateTask(task);
        }

        // Send WhatsApp Notification
        final targets = [..._selectedUserIds];
        if (_selectedReviewerId != null) {
          targets.add(_selectedReviewerId!);
        }

        final action = widget.task == null ? 'tugas' : 'pembaruan tugas';
        final message =
            'Halo, kamu mendapatkan $action untuk: "${task.title}".\n'
            'Prioritas: $_priority\n'
            'Deadline: ${DateFormat('dd MMM yyyy').format(task.deadline)}.\n'
            'Cek DTC Mobile segera!';

        await NotificationService().sendWhatsAppNotification(
          userIds: targets,
          message: message,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.task == null
                    ? 'Task created successfully'
                    : 'Task updated successfully',
              ),
            ),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Task')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Task Title',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.title),
              ),
              validator: (val) => val!.isEmpty ? 'Enter a title' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
              ),
              maxLines: 3,
              validator: (val) => val!.isEmpty ? 'Enter a description' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _attachmentController,
              decoration: const InputDecoration(
                labelText: 'Attachment URL (Optional)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.link),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _priority,
              decoration: const InputDecoration(
                labelText: 'Priority',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.flag),
              ),
              items: _priorities.map((p) {
                return DropdownMenuItem(value: p, child: Text(p));
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _priority = val);
              },
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                _deadline == null
                    ? 'Select Deadline'
                    : 'Deadline: ${DateFormat('dd MMM yyyy').format(_deadline!)}',
              ),
              trailing: const Icon(Icons.calendar_today),
              onTap: () => _selectDate(context),
            ),
            const Divider(),
            ListTile(
              title: const Text('Assigned Members'),
              subtitle: Text(
                _selectedUserIds.isEmpty
                    ? 'No members selected'
                    : '${_selectedUserIds.length} members selected',
              ),
              trailing: const Icon(Icons.people),
              onTap: _showMemberSelection,
            ),
            ListTile(
              title: const Text('Assigned Reviewer'),
              subtitle: Text(
                _selectedReviewerId == null
                    ? 'No reviewer selected'
                    : 'Reviewer selected',
              ),
              trailing: const Icon(Icons.person_search),
              onTap: _showReviewerSelection,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _submit,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.black,
              ),
              child: const Text('Create Task'),
            ),
          ],
        ),
      ),
    );
  }
}
