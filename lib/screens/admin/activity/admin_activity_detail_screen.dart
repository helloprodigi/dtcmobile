import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../models/activity_model.dart';
import '../../../services/database_service.dart';
import 'activity_attendance_screen.dart';

class AdminActivityDetailScreen extends StatefulWidget {
  final ActivityModel activity;

  const AdminActivityDetailScreen({super.key, required this.activity});

  @override
  State<AdminActivityDetailScreen> createState() =>
      _AdminActivityDetailScreenState();
}

class _AdminActivityDetailScreenState extends State<AdminActivityDetailScreen> {
  late ActivityModel _activity;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _activity = widget.activity;
  }

  Future<void> _startEvent() async {
    setState(() => _isLoading = true);
    try {
      final qrCode =
          'ACTIVITY:${_activity.id}:${DateTime.now().millisecondsSinceEpoch}';
      await DatabaseService().updateActivityStatus(
        _activity.id,
        'ongoing',
        qrCode,
      );

      setState(() {
        _activity = ActivityModel(
          id: _activity.id,
          title: _activity.title,
          description: _activity.description,
          startTime: _activity.startTime,
          endTime: _activity.endTime,
          location: _activity.location,
          createdBy: _activity.createdBy,
          status: 'ongoing',
          qrCode: qrCode,
        );
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _endEvent() async {
    setState(() => _isLoading = true);
    try {
      await DatabaseService().updateActivityStatus(
        _activity.id,
        'completed',
        null,
      );

      setState(() {
        _activity = ActivityModel(
          id: _activity.id,
          title: _activity.title,
          description: _activity.description,
          startTime: _activity.startTime,
          endTime: _activity.endTime,
          location: _activity.location,
          createdBy: _activity.createdBy,
          status: 'completed',
          qrCode: null,
        );
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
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
              _activity.title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Status: ${_activity.status.toUpperCase()}',
              style: TextStyle(
                color: _activity.status == 'ongoing'
                    ? Colors.green
                    : _activity.status == 'completed'
                    ? Colors.grey
                    : Colors.orange,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(_activity.description),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  '${DateFormat('dd MMM yyyy').format(_activity.startTime)}',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.access_time, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  '${DateFormat('HH:mm').format(_activity.startTime)} - ${DateFormat('HH:mm').format(_activity.endTime)}',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text(_activity.location),
              ],
            ),
            const SizedBox(height: 32),

            if (_activity.status == 'ongoing' && _activity.qrCode != null) ...[
              Center(
                child: Column(
                  children: [
                    const Text(
                      'Scan for Attendance',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.3),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: QrImageView(
                        data: _activity.qrCode!,
                        version: QrVersions.auto,
                        size: 250.0,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _buildActionButtons(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    if (_activity.status == 'scheduled') {
      return ElevatedButton.icon(
        onPressed: _startEvent,
        icon: const Icon(Icons.play_arrow),
        label: const Text('Start Event'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
      );
    } else if (_activity.status == 'ongoing') {
      return Column(
        children: [
          ElevatedButton.icon(
            onPressed: _endEvent,
            icon: const Icon(Icons.stop),
            label: const Text('End Event'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              minimumSize: const Size(double.infinity, 50),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      ActivityAttendanceScreen(activity: _activity),
                ),
              );
            },
            icon: const Icon(Icons.people),
            label: const Text('View Attendance History'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              minimumSize: const Size(double.infinity, 50),
            ),
          ),
        ],
      );
    } else {
      return Column(
        children: [
          const Center(
            child: Text(
              'Event Completed',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      ActivityAttendanceScreen(activity: _activity),
                ),
              );
            },
            icon: const Icon(Icons.people),
            label: const Text('View Attendance History'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              minimumSize: const Size(double.infinity, 50),
            ),
          ),
        ],
      );
    }
  }
}
