import 'package:flutter/material.dart';
import '../../../models/user_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/database_service.dart';
import '../../../services/notification_service.dart';
import 'user_form_screen.dart';

class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key});

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  final _db = DatabaseService();
  final _auth = AuthService();
  final _searchController = TextEditingController();

  String _searchQuery = '';
  String _roleFilter = 'all';
  final Set<String> _selectedUserIds = {};
  bool _selectAll = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<UserModel> _filterAndSortUsers(List<UserModel> users) {
    // Filter by search query
    var filtered = users.where((user) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          user.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          user.email.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesRole = _roleFilter == 'all' || user.role == _roleFilter;
      return matchesSearch && matchesRole;
    }).toList();

    // Sort by role priority (admin > aslab > talent), then alphabetically
    final rolePriority = {'admin': 1, 'aslab': 2, 'talent': 3};
    filtered.sort((a, b) {
      final priorityA = rolePriority[a.role] ?? 999;
      final priorityB = rolePriority[b.role] ?? 999;
      if (priorityA != priorityB) {
        return priorityA.compareTo(priorityB);
      }
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    return filtered;
  }

  void _toggleSelectAll(List<UserModel> users) {
    setState(() {
      if (_selectAll) {
        _selectedUserIds.clear();
      } else {
        _selectedUserIds.clear();
        _selectedUserIds.addAll(users.map((u) => u.uid));
      }
      _selectAll = !_selectAll;
    });
  }

  void _bulkDelete() async {
    if (_selectedUserIds.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No users selected')));
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Selected Users'),
        content: Text(
          'Are you sure you want to delete ${_selectedUserIds.length} selected user(s)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      for (final uid in _selectedUserIds) {
        await _db.deleteUser(uid);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${_selectedUserIds.length} user(s) deleted')),
        );
        setState(() {
          _selectedUserIds.clear();
          _selectAll = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _bulkResetPassword(List<UserModel> allUsers) async {
    if (_selectedUserIds.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No users selected')));
      return;
    }

    final selectedUsers = allUsers
        .where((user) => _selectedUserIds.contains(user.uid))
        .toList();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Password for Selected Users'),
        content: Text(
          'Send password reset link to ${_selectedUserIds.length} selected user(s) via email and WhatsApp?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Send'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      for (final user in selectedUsers) {
        // Send email reset link
        await _auth.sendPasswordResetEmail(user.email);

        // Send WhatsApp notification
        if (user.whatsapp.isNotEmpty) {
          final message =
              'Halo ${user.name},\n'
              'Anda telah menerima link reset password melalui email (${user.email}).\n'
              'Silakan cek email Anda dan ikuti instruksi untuk mengatur ulang password Anda.';
          await NotificationService().sendWhatsAppNotification(
            userIds: [user.uid],
            message: message,
          );
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Password reset link sent to ${_selectedUserIds.length} user(s)',
            ),
          ),
        );
        setState(() {
          _selectedUserIds.clear();
          _selectAll = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _showResetPasswordDialog(BuildContext context, UserModel user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Password'),
        content: Text(
          'Send password reset link to ${user.name} (${user.email}) via email and WhatsApp?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                // Send email reset link
                await _auth.sendPasswordResetEmail(user.email);

                // Send WhatsApp notification
                if (user.whatsapp.isNotEmpty) {
                  final message =
                      'Halo ${user.name},\n'
                      'Anda telah menerima link reset password melalui email (${user.email}).\n'
                      'Silakan cek email Anda dan ikuti instruksi untuk mengatur ulang password Anda.';
                  await NotificationService().sendWhatsAppNotification(
                    userIds: [user.uid],
                    message: message,
                  );
                }

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Password reset link sent via email & WA'),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              }
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }

  void _deleteUser(BuildContext context, UserModel user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete User'),
        content: Text('Are you sure you want to delete ${user.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(context);
              try {
                await _db.deleteUser(user.uid);
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('User deleted')));
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Management'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(120),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by name or email...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setState(() {
                                _searchController.clear();
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _roleFilter,
                        decoration: InputDecoration(
                          labelText: 'Filter by Role',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All')),
                          DropdownMenuItem(
                            value: 'admin',
                            child: Text('Admin'),
                          ),
                          DropdownMenuItem(
                            value: 'aslab',
                            child: Text('Aslab'),
                          ),
                          DropdownMenuItem(
                            value: 'talent',
                            child: Text('Talent'),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _roleFilter = value!;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    StreamBuilder<List<UserModel>>(
                      stream: _db.allUsers,
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const SizedBox();
                        }
                        final filteredUsers = _filterAndSortUsers(
                          snapshot.data!,
                        );
                        return ElevatedButton.icon(
                          onPressed: () => _toggleSelectAll(filteredUsers),
                          icon: Icon(
                            _selectAll
                                ? Icons.check_box
                                : Icons.check_box_outline_blank,
                          ),
                          label: const Text('All'),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const UserFormScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<UserModel>>(
        stream: _db.allUsers,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final allUsers = snapshot.data ?? [];
          final filteredUsers = _filterAndSortUsers(allUsers);

          if (filteredUsers.isEmpty) {
            return const Center(child: Text('No users found'));
          }

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: filteredUsers.length,
                  itemBuilder: (context, index) {
                    final user = filteredUsers[index];
                    final isSelected = _selectedUserIds.contains(user.uid);

                    return ListTile(
                      leading: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Checkbox(
                            value: isSelected,
                            onChanged: (value) {
                              setState(() {
                                if (value == true) {
                                  _selectedUserIds.add(user.uid);
                                } else {
                                  _selectedUserIds.remove(user.uid);
                                }
                                _selectAll =
                                    _selectedUserIds.length ==
                                    filteredUsers.length;
                              });
                            },
                          ),
                          CircleAvatar(
                            child: Text(
                              user.name.isNotEmpty ? user.name[0] : '?',
                            ),
                          ),
                        ],
                      ),
                      title: Text(user.name),
                      subtitle: Text('${user.role} • ${user.email}'),
                      trailing: PopupMenuButton(
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit'),
                          ),
                          const PopupMenuItem(
                            value: 'reset_password',
                            child: Text('Reset Password'),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              'Delete',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                        onSelected: (value) {
                          if (value == 'edit') {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => UserFormScreen(user: user),
                              ),
                            );
                          } else if (value == 'reset_password') {
                            _showResetPasswordDialog(context, user);
                          } else if (value == 'delete') {
                            _deleteUser(context, user);
                          }
                        },
                      ),
                    );
                  },
                ),
              ),
              if (_selectedUserIds.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceVariant,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 4,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Text(
                        '${_selectedUserIds.length} selected',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Spacer(),
                      OutlinedButton.icon(
                        onPressed: () => _bulkResetPassword(allUsers),
                        icon: const Icon(Icons.lock_reset),
                        label: const Text('Reset Password'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _bulkDelete,
                        icon: const Icon(Icons.delete),
                        label: const Text('Delete'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
