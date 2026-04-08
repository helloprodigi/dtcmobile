import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _auth = AuthService();
  final _db = DatabaseService();
  final _firebaseAuth = FirebaseAuth.instance;

  late TextEditingController _nameController;
  late TextEditingController _nimController;
  late TextEditingController _facultyController;
  late TextEditingController _prodiController;
  late TextEditingController _batchController;
  late TextEditingController _positionController;
  late TextEditingController _whatsappController;
  late TextEditingController _linkedinController;
  late TextEditingController _instagramController;

  bool _isLoading = true;
  UserModel? _user;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _nimController = TextEditingController();
    _facultyController = TextEditingController();
    _prodiController = TextEditingController();
    _batchController = TextEditingController();
    _positionController = TextEditingController();
    _whatsappController = TextEditingController();
    _linkedinController = TextEditingController();
    _instagramController = TextEditingController();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = _firebaseAuth.currentUser;
    if (user != null) {
      final userData = await _auth.getUserDetails(user.uid);
      if (userData != null) {
        setState(() {
          _user = userData;
          _nameController.text = userData.name;
          _nimController.text = userData.nim;
          _facultyController.text = userData.faculty;
          _prodiController.text = userData.prodi;
          _batchController.text = userData.batch;
          _positionController.text = userData.position;
          _whatsappController.text = userData.whatsapp;
          _linkedinController.text = userData.linkedin;
          _instagramController.text = userData.instagram;
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nimController.dispose();
    _facultyController.dispose();
    _prodiController.dispose();
    _batchController.dispose();
    _positionController.dispose();
    _whatsappController.dispose();
    _linkedinController.dispose();
    _instagramController.dispose();
    super.dispose();
  }

  Future<void> _updateProfile() async {
    if (_formKey.currentState!.validate() && _user != null) {
      setState(() => _isLoading = true);
      try {
        final updatedUser = UserModel(
          uid: _user!.uid,
          role: _user!.role,
          email: _user!.email,
          name: _nameController.text,
          nim: _nimController.text,
          faculty: _facultyController.text,
          prodi: _prodiController.text,
          batch: _batchController.text,
          position: _positionController.text,
          whatsapp: _whatsappController.text,
          linkedin: _linkedinController.text,
          instagram: _instagramController.text,
          fcmToken: _user!.fcmToken,
        );

        await _db.updateUser(updatedUser);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profile updated successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error updating profile: $e')));
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  void _showChangePasswordDialog() {
    final currentPasswordController = TextEditingController();
    final passwordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isUpdating = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Change Password'),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: currentPasswordController,
                    decoration: const InputDecoration(
                      labelText: 'Current Password',
                    ),
                    obscureText: true,
                    validator: (val) =>
                        val!.isEmpty ? 'Enter current password' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: passwordController,
                    decoration: const InputDecoration(
                      labelText: 'New Password',
                    ),
                    obscureText: true,
                    validator: (val) =>
                        val!.length < 6 ? 'Password must be 6+ chars' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: confirmPasswordController,
                    decoration: const InputDecoration(
                      labelText: 'Confirm Password',
                    ),
                    obscureText: true,
                    validator: (val) => val != passwordController.text
                        ? 'Passwords do not match'
                        : null,
                  ),
                ],
              ),
            ),
            actions: [
              if (!isUpdating)
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              if (isUpdating)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                TextButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      setState(() => isUpdating = true);
                      try {
                        final user = _firebaseAuth.currentUser;
                        if (user != null && user.email != null) {
                          // Re-authenticate
                          final cred = EmailAuthProvider.credential(
                            email: user.email!,
                            password: currentPasswordController.text,
                          );
                          await user.reauthenticateWithCredential(cred);

                          // Update Password
                          await user.updatePassword(passwordController.text);

                          if (context.mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Password updated successfully'),
                              ),
                            );
                          }
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text('Error: $e')));
                        }
                      } finally {
                        if (context.mounted) {
                          setState(() => isUpdating = false);
                        }
                      }
                    }
                  },
                  child: const Text('Update'),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildReadOnlyField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.lock_reset),
            onPressed: _showChangePasswordDialog,
            tooltip: 'Change Password',
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildReadOnlyField('Full Name', _user?.name ?? ''),
            const SizedBox(height: 16),
            _buildReadOnlyField('NIM', _user?.nim ?? ''),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildReadOnlyField('Faculty', _user?.faculty ?? ''),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildReadOnlyField('Prodi', _user?.prodi ?? ''),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildReadOnlyField('Batch', _user?.batch ?? ''),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildReadOnlyField('Position', _user?.position ?? ''),
                ),
              ],
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _whatsappController,
              decoration: const InputDecoration(labelText: 'WhatsApp'),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _linkedinController,
              decoration: const InputDecoration(labelText: 'LinkedIn URL'),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _instagramController,
              decoration: const InputDecoration(labelText: 'Instagram URL'),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _updateProfile,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Update Profile'),
            ),
          ],
        ),
      ),
    );
  }
}
