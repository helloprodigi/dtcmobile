import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../models/activity_model.dart';
import '../../../services/database_service.dart';
import 'scan_activity_screen.dart';

class AslabActivityDetailScreen extends StatefulWidget {
  final ActivityModel activity;

  const AslabActivityDetailScreen({super.key, required this.activity});

  @override
  State<AslabActivityDetailScreen> createState() =>
      _AslabActivityDetailScreenState();
}

class _AslabActivityDetailScreenState extends State<AslabActivityDetailScreen> {
  final String userId = FirebaseAuth.instance.currentUser!.uid;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Activity Details')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.activity.title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Status: ${widget.activity.status.toUpperCase()}',
              style: TextStyle(
                color: widget.activity.status == 'ongoing'
                    ? Colors.green
                    : widget.activity.status == 'completed'
                    ? Colors.grey
                    : Colors.orange,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(widget.activity.description),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  '${DateFormat('dd MMM yyyy').format(widget.activity.startTime)}',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.access_time, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  '${DateFormat('HH:mm').format(widget.activity.startTime)} - ${DateFormat('HH:mm').format(widget.activity.endTime)}',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text(widget.activity.location),
              ],
            ),
            const SizedBox(height: 32),

            StreamBuilder(
              stream: DatabaseService().getActivityAttendees(
                widget.activity.id,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final attendees = snapshot.data ?? [];
                final isAttended = attendees.any((a) => a.userId == userId);

                if (isAttended) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green, size: 48),
                        SizedBox(height: 8),
                        Text(
                          'You are Present',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                  );
                } else if (widget.activity.status == 'ongoing') {
                  return SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ScanActivityScreen(
                              activityId: widget.activity.id,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('Scan Attendance'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  );
                } else {
                  return const Center(
                    child: Text(
                      'Attendance is not open.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
