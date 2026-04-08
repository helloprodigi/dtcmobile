import 'package:cloud_firestore/cloud_firestore.dart';

class AchievementModel {
  final String id;
  final String photoUrl; // Foto/thumbnail
  final String title; // Title Nama Kegiatan
  final String category; // Kategori
  final String place; // Tempat
  final DateTime eventDate; // Tanggal
  final String teamMembers; // Anggota (comma separated names)
  final String documentationLink; // Link Dokumentasi (Gdrive)
  final String message; // Pesan Kesan atau Motivasi (max 250 words)
  final String submittedBy;
  final DateTime submittedAt;
  final String status; // pending, approved, rejected
  final bool isVisible; // Admin can control visibility

  // Keep old fields for backward compatibility
  final String leaderName;
  final String leaderNim;
  final String leaderMajor;
  final bool isTeam;
  final String teamName;
  final String competitionName;
  final String organizer;
  final String organizerIg;
  final String level;
  final String predicate;
  final String certificateLink;
  final String tips;
  final String contactWa;
  final List<AchievementMember> members;

  AchievementModel({
    required this.id,
    required this.photoUrl,
    required this.title,
    required this.category,
    required this.place,
    required this.eventDate,
    required this.teamMembers,
    required this.documentationLink,
    required this.message,
    required this.submittedBy,
    required this.submittedAt,
    this.status = 'pending',
    this.isVisible = true,
    this.leaderName = '',
    this.leaderNim = '',
    this.leaderMajor = '',
    this.isTeam = false,
    this.teamName = '',
    this.competitionName = '',
    this.organizer = '',
    this.organizerIg = '',
    this.level = '',
    this.predicate = '',
    this.certificateLink = '',
    this.tips = '',
    this.contactWa = '',
    this.members = const [],
  });

  factory AchievementModel.fromMap(Map<String, dynamic> data, String id) {
    return AchievementModel(
      id: id,
      photoUrl: data['photoUrl'] ?? '',
      title: data['title'] ?? data['competitionName'] ?? '',
      category: data['category'] ?? data['level'] ?? '',
      place: data['place'] ?? data['organizer'] ?? '',
      eventDate: data['eventDate'] != null
          ? (data['eventDate'] as Timestamp).toDate()
          : (data['submittedAt'] as Timestamp).toDate(),
      teamMembers: data['teamMembers'] ?? data['leaderName'] ?? '',
      documentationLink: data['documentationLink'] ?? '',
      message: data['message'] ?? data['tips'] ?? '',
      submittedBy: data['submittedBy'] ?? '',
      submittedAt: (data['submittedAt'] as Timestamp).toDate(),
      status: data['status'] ?? 'approved',
      isVisible: data['isVisible'] ?? true,
      leaderName: data['leaderName'] ?? '',
      leaderNim: data['leaderNim'] ?? '',
      leaderMajor: data['leaderMajor'] ?? '',
      isTeam: data['isTeam'] ?? false,
      teamName: data['teamName'] ?? '',
      competitionName: data['competitionName'] ?? '',
      organizer: data['organizer'] ?? '',
      organizerIg: data['organizerIg'] ?? '',
      level: data['level'] ?? '',
      predicate: data['predicate'] ?? '',
      certificateLink: data['certificateLink'] ?? '',
      tips: data['tips'] ?? '',
      contactWa: data['contactWa'] ?? '',
      members:
          (data['members'] as List<dynamic>?)
              ?.map((e) => AchievementMember.fromMap(e))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'photoUrl': photoUrl,
      'title': title,
      'category': category,
      'place': place,
      'eventDate': Timestamp.fromDate(eventDate),
      'teamMembers': teamMembers,
      'documentationLink': documentationLink,
      'message': message,
      'submittedBy': submittedBy,
      'submittedAt': Timestamp.fromDate(submittedAt),
      'status': status,
      'isVisible': isVisible,
      // Old fields for backward compatibility
      'leaderName': leaderName,
      'leaderNim': leaderNim,
      'leaderMajor': leaderMajor,
      'isTeam': isTeam,
      'teamName': teamName,
      'competitionName': competitionName,
      'organizer': organizer,
      'organizerIg': organizerIg,
      'level': level,
      'predicate': predicate,
      'certificateLink': certificateLink,
      'tips': tips,
      'contactWa': contactWa,
      'members': members.map((e) => e.toMap()).toList(),
    };
  }
}

class AchievementMember {
  final String name;
  final String major;
  final String nim;
  final String photoUrl;
  final bool isAslab;
  final String instagram;

  AchievementMember({
    required this.name,
    required this.major,
    required this.nim,
    required this.photoUrl,
    required this.isAslab,
    required this.instagram,
  });

  factory AchievementMember.fromMap(Map<String, dynamic> data) {
    return AchievementMember(
      name: data['name'] ?? '',
      major: data['major'] ?? '',
      nim: data['nim'] ?? '',
      photoUrl: data['photoUrl'] ?? '',
      isAslab: data['isAslab'] ?? false,
      instagram: data['instagram'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'major': major,
      'nim': nim,
      'photoUrl': photoUrl,
      'isAslab': isAslab,
      'instagram': instagram,
    };
  }
}
