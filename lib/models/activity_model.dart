import 'package:cloud_firestore/cloud_firestore.dart';

class ActivityModel {
  final String id;
  final String title;
  final String description;
  final DateTime startTime;
  final DateTime endTime;
  final String location;
  final String createdBy;
  final String status; // 'scheduled', 'ongoing', 'completed'
  final String? qrCode;

  ActivityModel({
    required this.id,
    required this.title,
    required this.description,
    required this.startTime,
    required this.endTime,
    required this.location,
    required this.createdBy,
    this.status = 'scheduled',
    this.qrCode,
  });

  factory ActivityModel.fromMap(Map<String, dynamic> data, String id) {
    return ActivityModel(
      id: id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      startTime: (data['startTime'] as Timestamp).toDate(),
      endTime: (data['endTime'] as Timestamp).toDate(),
      location: data['location'] ?? '',
      createdBy: data['createdBy'] ?? '',
      status: data['status'] ?? 'scheduled',
      qrCode: data['qrCode'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'location': location,
      'createdBy': createdBy,
      'status': status,
      'qrCode': qrCode,
    };
  }
}
