import 'package:cloud_firestore/cloud_firestore.dart';

class ActivityAttendeeModel {
  final String id;
  final String activityId;
  final String userId;
  final String userName;
  final String userNim;
  final DateTime timestamp;

  ActivityAttendeeModel({
    required this.id,
    required this.activityId,
    required this.userId,
    required this.userName,
    required this.userNim,
    required this.timestamp,
  });

  factory ActivityAttendeeModel.fromMap(Map<String, dynamic> data, String id) {
    return ActivityAttendeeModel(
      id: id,
      activityId: data['activityId'] ?? '',
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? 'Unknown',
      userNim: data['userNim'] ?? '-',
      timestamp: (data['timestamp'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'activityId': activityId,
      'userId': userId,
      'userName': userName,
      'userNim': userNim,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}
