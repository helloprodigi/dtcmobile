import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/co_guide_document_model.dart';
import '../../services/database_service.dart';

class CoGuideScreen extends StatefulWidget {
  const CoGuideScreen({super.key});

  @override
  State<CoGuideScreen> createState() => _CoGuideScreenState();
}

class _CoGuideScreenState extends State<CoGuideScreen> {
  final _db = DatabaseService();
  final _searchController = TextEditingController();

  String _searchQuery = '';
  String _competitionFilter = 'all';
  String _typeFilter = 'all';
  String _yearFilter = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CoGuideDocument> _filterDocuments(List<CoGuideDocument> documents) {
    return documents.where((doc) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          doc.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          doc.description.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesCompetition =
          _competitionFilter == 'all' || doc.competition == _competitionFilter;
      final matchesType = _typeFilter == 'all' || doc.type == _typeFilter;
      final matchesYear =
          _yearFilter == 'all' || doc.year.toString() == _yearFilter;
      return matchesSearch && matchesCompetition && matchesType && matchesYear;
    }).toList();
  }

  Future<void> _downloadDocument(String url, String fileName) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Cannot open document')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Co-Guide'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(180),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search documents...',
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
                        value: _competitionFilter,
                        decoration: InputDecoration(
                          labelText: 'Competition',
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
                            value: 'Gemastik',
                            child: Text('Gemastik'),
                          ),
                          DropdownMenuItem(value: 'LIDM', child: Text('LIDM')),
                          DropdownMenuItem(value: 'PKM', child: Text('PKM')),
                          DropdownMenuItem(value: 'P2MW', child: Text('P2MW')),
                          DropdownMenuItem(
                            value: 'Satria Data',
                            child: Text('Satria Data'),
                          ),
                          DropdownMenuItem(
                            value: 'MTQMN',
                            child: Text('MTQMN'),
                          ),
                          DropdownMenuItem(
                            value: 'Non-Belmawa',
                            child: Text('Non-Belmawa'),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _competitionFilter = value!;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _typeFilter,
                        decoration: InputDecoration(
                          labelText: 'Type',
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
                            value: 'Template',
                            child: Text('Template'),
                          ),
                          DropdownMenuItem(
                            value: 'Panduan',
                            child: Text('Panduan'),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _typeFilter = value!;
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: DropdownButtonFormField<String>(
                  value: _yearFilter,
                  decoration: InputDecoration(
                    labelText: 'Year',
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
                  items: [
                    const DropdownMenuItem(value: 'all', child: Text('All')),
                    ...List.generate(
                      DateTime.now().year - 2024 + 1,
                      (index) => DropdownMenuItem(
                        value: (2024 + index).toString(),
                        child: Text((2024 + index).toString()),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _yearFilter = value!;
                    });
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
      body: StreamBuilder<List<CoGuideDocument>>(
        stream: _db.coGuideDocuments,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final allDocuments = snapshot.data ?? [];
          final filteredDocuments = _filterDocuments(allDocuments);

          if (filteredDocuments.isEmpty) {
            return const Center(child: Text('No documents found'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: filteredDocuments.length,
            itemBuilder: (context, index) {
              final doc = filteredDocuments[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.file_present),
                  ),
                  title: Text(
                    doc.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(doc.description),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          Chip(
                            label: Text(doc.competition),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                          ),
                          Chip(
                            label: Text(doc.type),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.download),
                    onPressed: () =>
                        _downloadDocument(doc.fileUrl, doc.fileName),
                  ),
                  isThreeLine: true,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
