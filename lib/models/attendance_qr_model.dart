import 'package:cloud_firestore/cloud_firestore.dart';

class AttendanceQrModel {
  final String code;
  final DateTime createdAt;
  final DateTime expiresAt;

  AttendanceQrModel({
    required this.code,
    required this.createdAt,
    required this.expiresAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
    };
  }

  factory AttendanceQrModel.fromMap(Map<String, dynamic> map) {
    return AttendanceQrModel(
      code: map['code'] ?? '',
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      expiresAt: (map['expiresAt'] as Timestamp).toDate(),
    );
  }
}
