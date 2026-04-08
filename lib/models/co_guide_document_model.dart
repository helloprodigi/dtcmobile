class CoGuideDocument {
  final String id;
  final String title;
  final String description;
  final String
  competition; // 'Gemastik', 'LIDM', 'PKM', 'P2MW', 'Satria Data', 'MTQMN', 'Non-Belmawa'
  final String type; // 'Template', 'Panduan'
  final int year; // Year (2024-current)
  final String fileUrl;
  final String fileName;
  final DateTime createdAt;
  final DateTime updatedAt;

  CoGuideDocument({
    required this.id,
    required this.title,
    required this.description,
    required this.competition,
    required this.type,
    required this.year,
    required this.fileUrl,
    required this.fileName,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CoGuideDocument.fromMap(Map<String, dynamic> data, String id) {
    return CoGuideDocument(
      id: id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      competition: data['competition'] ?? '',
      type: data['type'] ?? '',
      year: data['year'] ?? DateTime.now().year,
      fileUrl: data['fileUrl'] ?? '',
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
      'type': type,
      'year': year,
      'fileUrl': fileUrl,
      'fileName': fileName,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }
}
