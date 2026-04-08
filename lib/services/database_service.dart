import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/activity_model.dart';
import '../models/task_model.dart';
import '../models/attendance_log_model.dart';
import '../models/achievement_model.dart';
import '../models/activity_attendee_model.dart';
import '../models/attendance_qr_model.dart';
import '../models/co_guide_document_model.dart';
import '../models/co_library_document_model.dart';

class DatabaseService {
  final String? uid;
  DatabaseService({this.uid});

  final CollectionReference userCollection = FirebaseFirestore.instance
      .collection('users');
  final CollectionReference activityCollection = FirebaseFirestore.instance
      .collection('activities');
  final CollectionReference taskCollection = FirebaseFirestore.instance
      .collection('tasks');
  final CollectionReference attendanceCollection = FirebaseFirestore.instance
      .collection('attendance_logs');
  final CollectionReference achievementCollection = FirebaseFirestore.instance
      .collection('achievements');
  final CollectionReference activityAttendeeCollection = FirebaseFirestore
      .instance
      .collection('activity_attendees');
  final CollectionReference attendanceQrCollection = FirebaseFirestore.instance
      .collection('attendance_qr');
  final CollectionReference coGuideCollection = FirebaseFirestore.instance
      .collection('co_guide_documents');
  final CollectionReference coLibraryCollection = FirebaseFirestore.instance
      .collection('co_library_documents');

  // --- User ---
  Stream<List<UserModel>> get aslabs {
    return userCollection
        .where('role', isEqualTo: 'aslab')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => UserModel.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ),
              )
              .toList(),
        );
  }

  Stream<List<UserModel>> get allUsers {
    return userCollection.snapshots().map(
      (snapshot) => snapshot.docs
          .map(
            (doc) =>
                UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id),
          )
          .toList(),
    );
  }

  Future<void> createUserDoc(UserModel user) async {
    await userCollection.doc(user.uid).set(user.toMap());
  }

  Future<void> deleteUser(String uid) async {
    await userCollection.doc(uid).delete();
  }

  Future<void> updateUser(UserModel user) async {
    await userCollection.doc(user.uid).update(user.toMap());
  }

  // --- Activities ---
  Future<void> createActivity(ActivityModel activity) async {
    await activityCollection.add(activity.toMap());
  }

  Stream<List<ActivityModel>> get activities {
    return activityCollection
        .orderBy('startTime', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => ActivityModel.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ),
              )
              .toList(),
        );
  }

  Future<ActivityModel?> getActivity(String activityId) async {
    final doc = await activityCollection.doc(activityId).get();
    if (doc.exists) {
      return ActivityModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    }
    return null;
  }

  // --- Tasks ---
  Future<void> createTask(TaskModel task) async {
    await taskCollection.add(task.toMap());
  }

  Future<void> updateTaskStatus(String taskId, String status) async {
    await taskCollection.doc(taskId).update({'status': status});
  }

  Future<void> updateTask(TaskModel task) async {
    await taskCollection.doc(task.id).update(task.toMap());
  }

  Stream<List<TaskModel>> get tasks {
    return taskCollection
        .orderBy('deadline', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => TaskModel.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ),
              )
              .toList(),
        );
  }

  Stream<List<TaskModel>> getUserTasks(String userId) {
    return taskCollection
        .where('assignedTo', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
          final tasks = snapshot.docs
              .map(
                (doc) => TaskModel.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ),
              )
              .toList();

          // Sort in memory to avoid Firestore composite index requirement
          tasks.sort((a, b) => a.deadline.compareTo(b.deadline));

          return tasks;
        });
  }

  Stream<List<TaskModel>> getReviewerTasks(String userId) {
    return taskCollection
        .where('assignedReviewer', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final tasks = snapshot.docs
              .map(
                (doc) => TaskModel.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ),
              )
              .toList();

          tasks.sort((a, b) => a.deadline.compareTo(b.deadline));
          return tasks;
        });
  }

  Future<void> deleteTask(String taskId) async {
    await taskCollection.doc(taskId).delete();
  }

  // --- Attendance Logs ---
  Future<AttendanceLogModel?> getTodayLog(String userId) async {
    String today = DateTime.now().toIso8601String().substring(0, 10);
    final query = await attendanceCollection
        .where('userId', isEqualTo: userId)
        .where('date', isEqualTo: today)
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      return AttendanceLogModel.fromMap(
        query.docs.first.data() as Map<String, dynamic>,
        query.docs.first.id,
      );
    }
    return null;
  }

  Future<void> checkIn(String userId, Map<String, double> location) async {
    String today = DateTime.now().toIso8601String().substring(0, 10);

    // Check if already checked in
    final query = await attendanceCollection
        .where('userId', isEqualTo: userId)
        .where('date', isEqualTo: today)
        .get();

    if (query.docs.isNotEmpty) {
      throw Exception('Already checked in today');
    }

    final log = AttendanceLogModel(
      id: '',
      userId: userId,
      date: today,
      checkInTime: DateTime.now(),
      duration: 0,
      type: 'qr_daily',
      checkInLocation: location,
    );

    await attendanceCollection.add(log.toMap());
  }

  Future<void> checkOut(String userId, Map<String, double> location) async {
    String today = DateTime.now().toIso8601String().substring(0, 10);

    final query = await attendanceCollection
        .where('userId', isEqualTo: userId)
        .where('date', isEqualTo: today)
        .get();

    if (query.docs.isEmpty) {
      throw Exception('No check-in record found for today');
    }

    final doc = query.docs.first;
    final data = doc.data() as Map<String, dynamic>;

    if (data['checkOutTime'] != null) {
      throw Exception('Already checked out today');
    }

    final checkInTime = (data['checkInTime'] as Timestamp).toDate();
    final checkOutTime = DateTime.now();

    // Calculate duration excluding pauses
    int totalPauseDuration = data['totalPauseDuration'] ?? 0;

    // If currently paused, we need to account for that?
    // Usually you can't checkout while paused, or we just auto-resume then checkout.
    // Let's assume we just take the difference and subtract totalPauseDuration.
    // If it was paused, the pause duration is already in totalPauseDuration (if we updated it on pause stop)
    // But if we checkout WHILE paused, we should probably close the pause session first.

    bool isPaused = data['isPaused'] ?? false;
    if (isPaused) {
      // If paused, the duration since pauseStartTime is not work time.
      // So effective work time is (pauseStartTime - checkInTime) - previousPauses
      // Or simply: (Now - CheckIn) - (Now - PauseStart) - PreviousPauses
      // Which simplifies to: (PauseStart - CheckIn) - PreviousPauses

      // However, simpler logic: Resume first then checkout.
      // Or just calculate:
      // Duration = (Now - CheckIn) - TotalPauseDuration - (Now - PauseStart)

      DateTime pauseStart = (data['pauseStartTime'] as Timestamp).toDate();
      int currentPauseSession = checkOutTime.difference(pauseStart).inMinutes;
      totalPauseDuration += currentPauseSession;
    }

    final duration =
        checkOutTime.difference(checkInTime).inMinutes - totalPauseDuration;

    await attendanceCollection.doc(doc.id).update({
      'checkOutTime': Timestamp.fromDate(checkOutTime),
      'duration': duration > 0 ? duration : 0,
      'checkOutLocation': location,
      'isPaused': false, // Reset state
      'totalPauseDuration': totalPauseDuration,
    });
  }

  Future<void> pauseWork(String userId) async {
    final log = await getTodayLog(userId);
    if (log == null) throw Exception('Not checked in');
    if (log.isPaused) return; // Already paused

    await attendanceCollection.doc(log.id).update({
      'isPaused': true,
      'pauseStartTime': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> resumeWork(String userId) async {
    final log = await getTodayLog(userId);
    if (log == null) throw Exception('Not checked in');
    if (!log.isPaused || log.pauseStartTime == null) return; // Not paused

    final now = DateTime.now();
    final pauseDuration = now.difference(log.pauseStartTime!).inMinutes;

    await attendanceCollection.doc(log.id).update({
      'isPaused': false,
      'pauseStartTime': null,
      'totalPauseDuration': log.totalPauseDuration + pauseDuration,
    });
  }

  // --- Activity Management ---
  Future<void> updateActivityStatus(
    String activityId,
    String status,
    String? qrCode,
  ) async {
    await activityCollection.doc(activityId).update({
      'status': status,
      'qrCode': qrCode,
    });
  }

  Stream<List<AttendanceLogModel>> get todayLogs {
    String today = DateTime.now().toIso8601String().substring(0, 10);
    return attendanceCollection
        .where('date', isEqualTo: today)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => AttendanceLogModel.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ),
              )
              .toList(),
        );
  }

  Stream<List<AttendanceLogModel>> getLogsByDate(DateTime date) {
    String dateStr = date.toIso8601String().substring(0, 10);
    return attendanceCollection
        .where('date', isEqualTo: dateStr)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => AttendanceLogModel.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ),
              )
              .toList(),
        );
  }

  Stream<List<AttendanceLogModel>> getLogsByDateRange(
    DateTime start,
    DateTime end,
  ) {
    String startStr = start.toIso8601String().substring(0, 10);
    String endStr = end.toIso8601String().substring(0, 10);

    return attendanceCollection
        .where('date', isGreaterThanOrEqualTo: startStr)
        .where('date', isLessThanOrEqualTo: endStr)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => AttendanceLogModel.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ),
              )
              .toList(),
        );
  }

  // --- Achievements ---
  Future<void> createAchievement(Map<String, dynamic> data) async {
    await achievementCollection.add(data);
  }

  Future<void> updateAchievement(
    String achievementId,
    Map<String, dynamic> data,
  ) async {
    await achievementCollection.doc(achievementId).update(data);
  }

  Future<void> deleteAchievement(String achievementId) async {
    await achievementCollection.doc(achievementId).delete();
  }

  Stream<List<AchievementModel>> get achievements {
    return achievementCollection
        .orderBy('submittedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => AchievementModel.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ),
              )
              .toList(),
        );
  }

  // --- Activity Attendees ---
  Future<void> recordActivityAttendance(ActivityAttendeeModel attendee) async {
    // Check for duplicate
    final query = await activityAttendeeCollection
        .where('activityId', isEqualTo: attendee.activityId)
        .where('userId', isEqualTo: attendee.userId)
        .get();

    if (query.docs.isNotEmpty) {
      throw Exception('Already attended this activity');
    }

    await activityAttendeeCollection.add(attendee.toMap());
  }

  Stream<List<ActivityAttendeeModel>> getActivityAttendees(String activityId) {
    return activityAttendeeCollection
        .where('activityId', isEqualTo: activityId)
        .snapshots()
        .map((snapshot) {
          final attendees = snapshot.docs
              .map(
                (doc) => ActivityAttendeeModel.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ),
              )
              .toList();

          // Sort in memory to avoid Firestore composite index requirement
          attendees.sort((a, b) => b.timestamp.compareTo(a.timestamp));

          return attendees;
        });
  }

  Future<List<String>> getUserAttendedActivityIds(String userId) async {
    final snapshot = await activityAttendeeCollection
        .where('userId', isEqualTo: userId)
        .get();

    return snapshot.docs
        .map(
          (doc) => (doc.data() as Map<String, dynamic>)['activityId'] as String,
        )
        .toList();
  }

  // --- Attendance QR ---
  Future<AttendanceQrModel?> getActiveQr() async {
    final doc = await attendanceQrCollection.doc('current').get();
    if (doc.exists && doc.data() != null) {
      return AttendanceQrModel.fromMap(doc.data() as Map<String, dynamic>);
    }
    return null;
  }

  Future<void> saveActiveQr(AttendanceQrModel qr) async {
    await attendanceQrCollection.doc('current').set(qr.toMap());
  }

  // --- Co-Guide Documents ---
  Future<void> createCoGuideDocument(CoGuideDocument document) async {
    await coGuideCollection.add(document.toMap());
  }

  Stream<List<CoGuideDocument>> get coGuideDocuments {
    return coGuideCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => CoGuideDocument.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ),
              )
              .toList(),
        );
  }

  Future<void> updateCoGuideDocument(CoGuideDocument document) async {
    await coGuideCollection.doc(document.id).update(document.toMap());
  }

  Future<void> deleteCoGuideDocument(String id) async {
    await coGuideCollection.doc(id).delete();
  }

  // --- Co-Library Documents ---
  Future<void> createCoLibraryDocument(CoLibraryDocument document) async {
    await coLibraryCollection.add(document.toMap());
  }

  Stream<List<CoLibraryDocument>> get coLibraryDocuments {
    return coLibraryCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => CoLibraryDocument.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ),
              )
              .toList(),
        );
  }

  Future<void> updateCoLibraryDocument(CoLibraryDocument document) async {
    await coLibraryCollection.doc(document.id).update(document.toMap());
  }

  Future<void> deleteCoLibraryDocument(String id) async {
    await coLibraryCollection.doc(id).delete();
  }
}
