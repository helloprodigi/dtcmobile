import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:intl/intl.dart';
import '../../../models/achievement_model.dart';
import '../../../services/database_service.dart';
import '../../../services/auth_service.dart';

class AchievementFormScreen extends StatefulWidget {
  final AchievementModel? achievement;

  const AchievementFormScreen({super.key, this.achievement});

  @override
  State<AchievementFormScreen> createState() => _AchievementFormScreenState();
}

class _AchievementFormScreenState extends State<AchievementFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _db = DatabaseService();
  final _auth = AuthService();

  late TextEditingController _titleController;
  late TextEditingController _categoryController;
  late TextEditingController _placeController;
  late TextEditingController _teamMembersController;
  late TextEditingController _docLinkController;
  late TextEditingController _messageController;

  DateTime _eventDate = DateTime.now();
  Uint8List? _photoBytes;
  String? _photoFileName;
  String? _existingPhotoUrl;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.achievement?.title ?? '',
    );
    _categoryController = TextEditingController(
      text: widget.achievement?.category ?? '',
    );
    _placeController = TextEditingController(
      text: widget.achievement?.place ?? '',
    );
    _teamMembersController = TextEditingController(
      text: widget.achievement?.teamMembers ?? '',
    );
    _docLinkController = TextEditingController(
      text: widget.achievement?.documentationLink ?? '',
    );
    _messageController = TextEditingController(
      text: widget.achievement?.message ?? '',
    );

    if (widget.achievement != null) {
      _eventDate = widget.achievement!.eventDate;
      _existingPhotoUrl = widget.achievement!.photoUrl;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _categoryController.dispose();
    _placeController.dispose();
    _teamMembersController.dispose();
    _docLinkController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );

      if (result != null && result.files.single.bytes != null) {
        final fileSize = result.files.single.size;
        // Validate max 2MB
        if (fileSize > 2 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Ukuran foto maksimal 2MB')),
            );
          }
          return;
        }

        setState(() {
          _photoBytes = result.files.single.bytes;
          _photoFileName = result.files.single.name;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error memilih foto: $e')));
      }
    }
  }

  Future<String?> _uploadPhoto(String userId) async {
    if (_photoBytes == null) return _existingPhotoUrl;

    try {
      final storageRef = FirebaseStorage.instance.ref().child(
        'achievements/${DateTime.now().millisecondsSinceEpoch}_$_photoFileName',
      );

      final metadata = SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {'uploadedBy': userId},
      );

      await storageRef.putData(_photoBytes!, metadata);
      return await storageRef.getDownloadURL();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error upload foto: $e')));
      }
      return null;
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _eventDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _eventDate = picked;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // Validate photo
    if (_photoBytes == null && _existingPhotoUrl == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Silakan pilih foto')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('User not logged in');
      }

      // Debug: Check user authentication
      print('User ID: ${user.uid}');
      print('User email: ${user.email}');

      final photoUrl = await _uploadPhoto(user.uid);
      if (photoUrl == null && _existingPhotoUrl == null) {
        throw Exception('Photo upload failed');
      }

      print('Photo uploaded successfully: $photoUrl');

      final userDetails = await _auth.getUserDetails(user.uid);
      final isAdmin = userDetails?.role == 'admin';

      final achievement = AchievementModel(
        id: widget.achievement?.id ?? '',
        photoUrl: photoUrl ?? _existingPhotoUrl!,
        title: _titleController.text.trim(),
        category: _categoryController.text.trim(),
        place: _placeController.text.trim(),
        eventDate: _eventDate,
        teamMembers: _teamMembersController.text.trim(),
        documentationLink: _docLinkController.text.trim(),
        message: _messageController.text.trim(),
        submittedBy: widget.achievement?.submittedBy ?? user.uid,
        submittedAt: widget.achievement?.submittedAt ?? DateTime.now(),
        status: isAdmin ? 'approved' : widget.achievement?.status ?? 'pending',
        isVisible: widget.achievement?.isVisible ?? isAdmin,
      );

      if (widget.achievement == null) {
        await _db.createAchievement(achievement.toMap());
      } else {
        await _db.updateAchievement(achievement.id, achievement.toMap());
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.achievement == null
                  ? 'Prestasi berhasil diajukan${isAdmin ? '' : ', menunggu persetujuan admin'}'
                  : 'Prestasi berhasil diupdate',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.achievement == null ? 'Ajukan Prestasi' : 'Edit Prestasi',
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Photo picker
                    const Text(
                      'Foto Prestasi *',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: _pickPhoto,
                      child: Container(
                        height: 200,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: _photoBytes != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.memory(
                                  _photoBytes!,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : _existingPhotoUrl != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  _existingPhotoUrl!,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(Icons.add_photo_alternate, size: 48),
                                  SizedBox(height: 8),
                                  Text('Pilih Foto (Max 2MB)'),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Title
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Nama Kegiatan *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama kegiatan harus diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Category
                    TextFormField(
                      controller: _categoryController,
                      decoration: const InputDecoration(
                        labelText: 'Kategori *',
                        border: OutlineInputBorder(),
                        hintText: 'Contoh: Lomba Programming, Hackathon, dll',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Kategori harus diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Place
                    TextFormField(
                      controller: _placeController,
                      decoration: const InputDecoration(
                        labelText: 'Tempat *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Tempat harus diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Event Date
                    InkWell(
                      onTap: _selectDate,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Tanggal Kegiatan *',
                          border: OutlineInputBorder(),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(DateFormat('dd MMMM yyyy').format(_eventDate)),
                            const Icon(Icons.calendar_today),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Team Members
                    TextFormField(
                      controller: _teamMembersController,
                      decoration: const InputDecoration(
                        labelText: 'Anggota Tim *',
                        border: OutlineInputBorder(),
                        hintText: 'Pisahkan dengan koma (Nama1, Nama2, Nama3)',
                      ),
                      maxLines: 2,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Anggota tim harus diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Documentation Link
                    TextFormField(
                      controller: _docLinkController,
                      decoration: const InputDecoration(
                        labelText: 'Link Dokumentasi (Google Drive)',
                        border: OutlineInputBorder(),
                        hintText: 'https://drive.google.com/...',
                      ),
                      validator: (value) {
                        if (value != null &&
                            value.isNotEmpty &&
                            !value.contains('drive.google.com')) {
                          return 'Link harus dari Google Drive';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Message
                    TextFormField(
                      controller: _messageController,
                      decoration: const InputDecoration(
                        labelText: 'Pesan, Kesan, atau Motivasi (Opsional)',
                        border: OutlineInputBorder(),
                        hintText: 'Maksimal 250 kata',
                      ),
                      maxLines: 5,
                      maxLength: 1500, // Approx 250 words
                      validator: (value) {
                        if (value != null && value.isNotEmpty) {
                          final wordCount = value.trim().split(' ').length;
                          if (wordCount > 250) {
                            return 'Maksimal 250 kata';
                          }
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    // Submit button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.all(16),
                        ),
                        child: Text(
                          widget.achievement == null
                              ? 'Ajukan Prestasi'
                              : 'Update Prestasi',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
