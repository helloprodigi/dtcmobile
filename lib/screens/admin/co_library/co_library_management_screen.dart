import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:typed_data';
import '../../../models/co_library_document_model.dart';
import '../../../services/database_service.dart';

class CoLibraryManagementScreen extends StatefulWidget {
  const CoLibraryManagementScreen({super.key});

  @override
  State<CoLibraryManagementScreen> createState() =>
      _CoLibraryManagementScreenState();
}

class _CoLibraryManagementScreenState extends State<CoLibraryManagementScreen> {
  final _db = DatabaseService();

  void _showAddEditDialog({CoLibraryDocument? document}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CoLibraryFormScreen(document: document),
      ),
    );
  }

  void _deleteDocument(CoLibraryDocument document) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Document'),
        content: Text('Are you sure you want to delete "${document.title}"?'),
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

    if (confirmed == true) {
      try {
        await _db.deleteCoLibraryDocument(document.id);

        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Document deleted')));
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
      appBar: AppBar(title: const Text('Co-Library Management')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditDialog(),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<CoLibraryDocument>>(
        stream: _db.coLibraryDocuments,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final documents = snapshot.data ?? [];

          if (documents.isEmpty) {
            return const Center(child: Text('No documents yet'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: documents.length,
            itemBuilder: (context, index) {
              final doc = documents[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const Icon(Icons.library_books),
                  title: Text(doc.title),
                  subtitle: Text(
                    '${doc.competition} • ${doc.level} • ${doc.type}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => _showAddEditDialog(document: doc),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteDocument(doc),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class CoLibraryFormScreen extends StatefulWidget {
  final CoLibraryDocument? document;

  const CoLibraryFormScreen({super.key, this.document});

  @override
  State<CoLibraryFormScreen> createState() => _CoLibraryFormScreenState();
}

class _CoLibraryFormScreenState extends State<CoLibraryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _db = DatabaseService();

  late TextEditingController _titleController;
  late TextEditingController _descriptionController;

  String _competition = 'Gemastik';
  String _level = 'Universitas';
  String _type = 'Proposal';
  int _year = DateTime.now().year;
  String? _encryptedUrl;
  String? _fileName;
  bool _isLoading = false;
  Uint8List? _fileBytes;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.document?.title ?? '',
    );
    _descriptionController = TextEditingController(
      text: widget.document?.description ?? '',
    );
    _competition = widget.document?.competition ?? 'Gemastik';
    _level = widget.document?.level ?? 'Universitas';
    _type = widget.document?.type ?? 'Proposal';
    _year = widget.document?.year ?? DateTime.now().year;
    _encryptedUrl = widget.document?.encryptedUrl;
    _fileName = widget.document?.fileName;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'ppt', 'pptx'],
        withData: true,
      );

      if (result != null && result.files.single.bytes != null) {
        setState(() {
          _fileBytes = result.files.single.bytes;
          _fileName = result.files.single.name;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error picking file: $e')));
      }
    }
  }

  // Encrypt URL for protection
  String _encryptUrl(String url) {
    // Simple base64 encode - in production, use proper encryption
    final bytes = utf8.encode(url);
    return base64.encode(bytes);
  }

  Future<String?> _uploadFile() async {
    if (_fileBytes == null) return _encryptedUrl;

    try {
      final storageRef = FirebaseStorage.instance.ref().child(
        'co_library/${DateTime.now().millisecondsSinceEpoch}_$_fileName',
      );

      await storageRef.putData(_fileBytes!);
      final downloadUrl = await storageRef.getDownloadURL();

      // Encrypt the URL before storing
      return _encryptUrl(downloadUrl);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Upload error: $e')));
      }
      return null;
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_encryptedUrl == null && _fileBytes == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a file')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final uploadedUrl = await _uploadFile();
      if (uploadedUrl == null && _encryptedUrl == null) {
        throw Exception('File upload failed');
      }

      final document = CoLibraryDocument(
        id: widget.document?.id ?? '',
        title: _titleController.text,
        description: _descriptionController.text,
        competition: _competition,
        level: _level,
        type: _type,
        year: _year,
        encryptedUrl: uploadedUrl ?? _encryptedUrl!,
        fileName: _fileName!,
        createdAt: widget.document?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      if (widget.document == null) {
        await _db.createCoLibraryDocument(document);
      } else {
        await _db.updateCoLibraryDocument(document);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.document == null ? 'Document created' : 'Document updated',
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
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.document == null ? 'Add Document' : 'Edit Document'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: (val) => val!.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 3,
              validator: (val) => val!.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _competition,
              decoration: const InputDecoration(labelText: 'Competition'),
              items: const [
                DropdownMenuItem(value: 'Gemastik', child: Text('Gemastik')),
                DropdownMenuItem(value: 'LIDM', child: Text('LIDM')),
                DropdownMenuItem(value: 'PKM', child: Text('PKM')),
                DropdownMenuItem(value: 'P2MW', child: Text('P2MW')),
                DropdownMenuItem(
                  value: 'Satria Data',
                  child: Text('Satria Data'),
                ),
                DropdownMenuItem(value: 'MTQMN', child: Text('MTQMN')),
                DropdownMenuItem(
                  value: 'Non-Belmawa',
                  child: Text('Non-Belmawa'),
                ),
              ],
              onChanged: (val) => setState(() => _competition = val!),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _level,
              decoration: const InputDecoration(labelText: 'Level'),
              items: const [
                DropdownMenuItem(
                  value: 'Universitas',
                  child: Text('Universitas'),
                ),
                DropdownMenuItem(value: 'Finalis', child: Text('Finalis')),
                DropdownMenuItem(value: 'Juara', child: Text('Juara')),
              ],
              onChanged: (val) => setState(() => _level = val!),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _type,
              decoration: const InputDecoration(labelText: 'Type'),
              items: const [
                DropdownMenuItem(value: 'Proposal', child: Text('Proposal')),
                DropdownMenuItem(
                  value: 'Laporan Akhir',
                  child: Text('Laporan Akhir'),
                ),
                DropdownMenuItem(value: 'Slide', child: Text('Slide')),
                DropdownMenuItem(value: 'Paper', child: Text('Paper')),
                DropdownMenuItem(value: 'Lainnya', child: Text('Lainnya')),
              ],
              onChanged: (val) => setState(() => _type = val!),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              value: _year,
              decoration: const InputDecoration(labelText: 'Year'),
              items: List.generate(
                DateTime.now().year - 2024 + 1,
                (index) => DropdownMenuItem(
                  value: 2024 + index,
                  child: Text((2024 + index).toString()),
                ),
              ),
              onChanged: (val) => setState(() => _year = val!),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: _pickFile,
              icon: const Icon(Icons.attach_file),
              label: Text(_fileName ?? 'Select File'),
            ),
            if (_fileName != null) ...[
              const SizedBox(height: 8),
              Text(
                'Selected: $_fileName',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isLoading
                  ? const CircularProgressIndicator()
                  : Text(widget.document == null ? 'Create' : 'Update'),
            ),
          ],
        ),
      ),
    );
  }
}
