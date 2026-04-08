import 'package:cloud_firestore/cloud_firestore.dart';

class AttendanceLogModel {
  final String id;
  final String userId;
  final String date; // YYYY-MM-DD
  final DateTime checkInTime;
  final DateTime? checkOutTime;
  final int duration; // minutes
  final String type; // 'free' | 'qr_private'
  final Map<String, double>? checkInLocation;
  final Map<String, double>? checkOutLocation;
  final bool isPaused;
  final DateTime? pauseStartTime;
  final int totalPauseDuration; // minutes

  AttendanceLogModel({
    required this.id,
    required this.userId,
    required this.date,
    required this.checkInTime,
    this.checkOutTime,
    required this.duration,
    required this.type,
    this.checkInLocation,
    this.checkOutLocation,
    this.isPaused = false,
    this.pauseStartTime,
    this.totalPauseDuration = 0,
  });

  factory AttendanceLogModel.fromMap(Map<String, dynamic> data, String id) {
    return AttendanceLogModel(
      id: id,
      userId: data['userId'] ?? '',
      date: data['date'] ?? '',
      checkInTime: (data['checkInTime'] as Timestamp).toDate(),
      checkOutTime: data['checkOutTime'] != null
          ? (data['checkOutTime'] as Timestamp).toDate()
          : null,
      duration: data['duration'] ?? 0,
      type: data['type'] ?? 'free',
      checkInLocation: data['checkInLocation'] != null
          ? Map<String, double>.from(data['checkInLocation'])
          : null,
      checkOutLocation: data['checkOutLocation'] != null
          ? Map<String, double>.from(data['checkOutLocation'])
          : null,
      isPaused: data['isPaused'] ?? false,
      pauseStartTime: data['pauseStartTime'] != null
          ? (data['pauseStartTime'] as Timestamp).toDate()
          : null,
      totalPauseDuration: data['totalPauseDuration'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'date': date,
      'checkInTime': Timestamp.fromDate(checkInTime),
      'checkOutTime': checkOutTime != null
          ? Timestamp.fromDate(checkOutTime!)
          : null,
      'duration': duration,
      'type': type,
      'checkInLocation': checkInLocation,
      'checkOutLocation': checkOutLocation,
      'isPaused': isPaused,
      'pauseStartTime': pauseStartTime != null
          ? Timestamp.fromDate(pauseStartTime!)
          : null,
      'totalPauseDuration': totalPauseDuration,
    };
  }
}
