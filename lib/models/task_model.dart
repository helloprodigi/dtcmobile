import 'package:cloud_firestore/cloud_firestore.dart';

class TaskModel {
  final String id;
  final String title;
  final String description;
  final String? attachmentUrl;
  final List<String> assignedTo;
  final String? assignedReviewer;
  final DateTime deadline;
  final String status; // 'todo', 'ongoing', 'need_review', 'done'
  final String priority; // 'Urgent', 'High', 'Medium', 'Low'
  final String createdBy;

  TaskModel({
    required this.id,
    required this.title,
    required this.description,
    this.attachmentUrl,
    required this.assignedTo,
    this.assignedReviewer,
    required this.deadline,
    required this.status,
    this.priority = 'Medium',
    required this.createdBy,
  });

  factory TaskModel.fromMap(Map<String, dynamic> data, String id) {
    return TaskModel(
      id: id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      attachmentUrl: data['attachmentUrl'],
      assignedTo: List<String>.from(data['assignedTo'] ?? []),
      assignedReviewer: data['assignedReviewer'],
      deadline: (data['deadline'] as Timestamp).toDate(),
      status: data['status'] ?? 'todo',
      priority: data['priority'] ?? 'Medium',
      createdBy: data['createdBy'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'attachmentUrl': attachmentUrl,
      'assignedTo': assignedTo,
      'assignedReviewer': assignedReviewer,
      'deadline': Timestamp.fromDate(deadline),
      'status': status,
      'priority': priority,
      'createdBy': createdBy,
    };
  }
}
