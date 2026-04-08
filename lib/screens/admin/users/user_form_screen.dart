import 'package:flutter/material.dart';
import '../../../models/user_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/database_service.dart';
import '../../../services/notification_service.dart';

class UserFormScreen extends StatefulWidget {
  final UserModel? user;

  const UserFormScreen({super.key, this.user});

  @override
  State<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends State<UserFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _auth = AuthService();
  final _db = DatabaseService();

  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _nimController;
  late TextEditingController _facultyController;
  late TextEditingController _prodiController;
  late TextEditingController _batchController;
  late TextEditingController _positionController;
  late TextEditingController _whatsappController;
  late TextEditingController _linkedinController;
  late TextEditingController _instagramController;

  String _role = 'aslab';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user?.name ?? '');
    _emailController = TextEditingController(text: widget.user?.email ?? '');
    _nimController = TextEditingController(text: widget.user?.nim ?? '');
    _facultyController = TextEditingController(
      text: widget.user?.faculty ?? '',
    );
    _prodiController = TextEditingController(text: widget.user?.prodi ?? '');
    _batchController = TextEditingController(text: widget.user?.batch ?? '');
    _positionController = TextEditingController(
      text: widget.user?.position ?? '',
    );
    _whatsappController = TextEditingController(
      text: widget.user?.whatsapp ?? '',
    );
    _linkedinController = TextEditingController(
      text: widget.user?.linkedin ?? '',
    );
    _instagramController = TextEditingController(
      text: widget.user?.instagram ?? '',
    );
    _role = widget.user?.role ?? 'aslab';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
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

  String _generateTempPassword() {
    return 'DTC${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}';
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        if (widget.user == null) {
          // Create New User
          final tempPassword = _generateTempPassword();
          final authUser = await _auth.createAccount(
            _emailController.text,
            tempPassword,
          );

          if (authUser != null) {
            final newUser = UserModel(
              uid: authUser.uid,
              role: _role,
              name: _nameController.text,
              nim: _nimController.text,
              faculty: _facultyController.text,
              prodi: _prodiController.text,
              batch: _batchController.text,
              position: _positionController.text,
              email: _emailController.text,
              whatsapp: _whatsappController.text,
              linkedin: _linkedinController.text,
              instagram: _instagramController.text,
            );

            await _db.createUserDoc(newUser);

            // Send Notification via WA
            if (_whatsappController.text.isNotEmpty) {
              final message =
                  'Selamat datang di DTC Mobile!\n'
                  'Akun kamu telah dibuat.\n'
                  'Email: ${_emailController.text}\n'
                  'Password: $tempPassword\n'
                  'Silakan login melalui apps.helloprodigi.web.id atau DTC Mobile dan segera ganti password kamu.';
              await NotificationService().sendWhatsAppNotification(
                userIds: [authUser.uid],
                message: message,
              );
            }

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('User created and notified via WhatsApp'),
                ),
              );
              Navigator.pop(context);
            }
          }
        } else {
          // Update Existing User
          final updatedUser = UserModel(
            uid: widget.user!.uid,
            role: _role,
            name: _nameController.text,
            nim: _nimController.text,
            faculty: _facultyController.text,
            prodi: _prodiController.text,
            batch: _batchController.text,
            position: _positionController.text,
            email:
                _emailController.text, // Email usually can't be changed easily
            whatsapp: _whatsappController.text,
            linkedin: _linkedinController.text,
            instagram: _instagramController.text,
            fcmToken: widget.user!.fcmToken,
          );

          await _db.updateUser(updatedUser);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('User updated successfully')),
            );
            Navigator.pop(context);
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.user == null ? 'Add User' : 'Edit User'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.user == null) ...[
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (val) => val!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
            ] else ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Email',
                      style: TextStyle(color: Colors.grey[700], fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.user!.email,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Full Name'),
              validator: (val) => val!.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _role,
              decoration: const InputDecoration(labelText: 'Role'),
              items: const [
                DropdownMenuItem(value: 'talent', child: Text('Talent')),
                DropdownMenuItem(value: 'aslab', child: Text('Aslab')),
                DropdownMenuItem(value: 'admin', child: Text('Admin')),
              ],
              onChanged: (val) => setState(() => _role = val!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nimController,
              decoration: const InputDecoration(labelText: 'NIM'),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _facultyController,
                    decoration: const InputDecoration(labelText: 'Faculty'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _prodiController,
                    decoration: const InputDecoration(labelText: 'Prodi'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _batchController,
                    decoration: const InputDecoration(labelText: 'Batch'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _positionController,
                    decoration: const InputDecoration(labelText: 'Position'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _whatsappController,
              decoration: const InputDecoration(
                labelText: 'WhatsApp (e.g. 0812...)',
              ),
              keyboardType: TextInputType.phone,
              validator: (val) =>
                  val!.isEmpty ? 'Required for notifications' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _linkedinController,
              decoration: const InputDecoration(labelText: 'LinkedIn URL'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _instagramController,
              decoration: const InputDecoration(labelText: 'Instagram URL'),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isLoading
                  ? const CircularProgressIndicator()
                  : Text(widget.user == null ? 'Create User' : 'Update User'),
            ),
          ],
        ),
      ),
    );
  }
}
