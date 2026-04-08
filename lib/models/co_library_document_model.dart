class CoLibraryDocument {
  final String id;
  final String title;
  final String description;
  final String
  competition; // 'Gemastik', 'LIDM', 'PKM', 'P2MW', 'Satria Data', 'MTQMN', 'Non-Belmawa'
  final String level; // 'Universitas', 'Finalis', 'Juara'
  final String type; // 'Proposal', 'Laporan Akhir', 'Slide', 'Paper', 'Lainnya'
  final int year; // Year (2024-current)
  final String encryptedUrl; // Encrypted/obfuscated URL for view-only access
  final String fileName;
  final DateTime createdAt;
  final DateTime updatedAt;

  CoLibraryDocument({
    required this.id,
    required this.title,
    required this.description,
    required this.competition,
    required this.level,
    required this.type,
    required this.year,
    required this.encryptedUrl,
    required this.fileName,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CoLibraryDocument.fromMap(Map<String, dynamic> data, String id) {
    return CoLibraryDocument(
      id: id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      competition: data['competition'] ?? '',
      level: data['level'] ?? '',
      type: data['type'] ?? '',
      year: data['year'] ?? DateTime.now().year,
      encryptedUrl: data['encryptedUrl'] ?? '',
      fileName: data['fileName'] ?? '',
      createdAt: data['createdAt']?.toDate() ?? DateTime.now(),
      updatedAt: data['updatedAt']?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'competition': competition,
      'level': level,
      'type': type,
      'year': year,
      'encryptedUrl': encryptedUrl,
      'fileName': fileName,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }
}
