import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../../models/attendance_log_model.dart';
import '../../../services/database_service.dart';
import 'scan_checkin_screen.dart';
import 'scan_checkout_screen.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final User? user = FirebaseAuth.instance.currentUser;
  AttendanceLogModel? _todayLog;
  bool _isLoading = true;
  Timer? _timer;
  String _durationStr = '00:00:00';

  @override
  void initState() {
    super.initState();
    _fetchTodayLog();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _fetchTodayLog() async {
    if (user == null) return;
    setState(() => _isLoading = true);
    try {
      final log = await DatabaseService().getTodayLog(user!.uid);
      setState(() {
        _todayLog = log;
      });
      if (log != null && log.checkOutTime == null) {
        _startTimer();
      }
    } catch (e) {
      debugPrint('Error fetching log: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_todayLog == null) return;

      final now = DateTime.now();
      final checkIn = _todayLog!.checkInTime;

      // Calculate duration
      // If paused, duration is fixed at the moment of pause
      // If running, duration is (Now - CheckIn) - TotalPauseDuration

      Duration diff;
      if (_todayLog!.isPaused && _todayLog!.pauseStartTime != null) {
        // If paused, the effective duration is (PauseStart - CheckIn) - PreviousPauses
        // Or simply: The duration displayed should be static.
        // Let's calculate the "worked" duration.
        final pauseStart = _todayLog!.pauseStartTime!;
        final totalPause = Duration(minutes: _todayLog!.totalPauseDuration);
        diff = pauseStart.difference(checkIn) - totalPause;
      } else {
        final totalPause = Duration(minutes: _todayLog!.totalPauseDuration);
        diff = now.difference(checkIn) - totalPause;
      }

      if (diff.isNegative) diff = Duration.zero;

      final hours = diff.inHours.toString().padLeft(2, '0');
      final minutes = (diff.inMinutes % 60).toString().padLeft(2, '0');
      final seconds = (diff.inSeconds % 60).toString().padLeft(2, '0');

      if (mounted) {
        setState(() {
          _durationStr = '$hours:$minutes:$seconds';
        });
      }
    });
  }

  Future<void> _handleCheckIn() async {
    // Open Scanner
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ScanCheckInScreen()),
    );

    if (result == true) {
      _fetchTodayLog();
    }
  }

  Future<void> _handlePauseResume() async {
    if (_todayLog == null) return;
    try {
      if (_todayLog!.isPaused) {
        await DatabaseService().resumeWork(user!.uid);
      } else {
        await DatabaseService().pauseWork(user!.uid);
      }
      _fetchTodayLog();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _handleCheckOut() async {
    if (_todayLog == null) return;

    // Open Scanner for Check-Out
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ScanCheckOutScreen()),
    );

    if (result == true) {
      _fetchTodayLog();
    }
  }

  // _determinePosition is no longer needed here as it is handled in Scan screens
  // Future<Position> _determinePosition() async { ... }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Daily Attendance')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    // State 1: Not Checked In
    if (_todayLog == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.work_off_outlined, size: 100, color: Colors.grey),
            const SizedBox(height: 20),
            const Text(
              'You haven\'t checked in yet.',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: _handleCheckIn,
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Check In Now'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                textStyle: const TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
      );
    }

    // State 2: Checked Out
    if (_todayLog!.checkOutTime != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.check_circle_outline,
              size: 100,
              color: Colors.green,
            ),
            const SizedBox(height: 20),
            const Text(
              'You have checked out for today.',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              'Duration: ${_todayLog!.duration} minutes',
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      );
    }

    // State 3: Checked In (Working)
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Illustration (Placeholder Icon)
          Icon(
            _todayLog!.isPaused ? Icons.pause_circle_filled : Icons.work,
            size: 120,
            color: _todayLog!.isPaused ? Colors.orange : Colors.blue,
          ),
          const SizedBox(height: 20),
          Text(
            _todayLog!.isPaused ? 'Paused' : 'Happy Working!',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Text(
            'Checked in at: ${DateFormat('HH:mm').format(_todayLog!.checkInTime)}',
            style: const TextStyle(fontSize: 16, color: Colors.grey),
          ),
          if (_todayLog!.checkInLocation != null)
            Text(
              'Loc: ${_todayLog!.checkInLocation!['latitude']!.toStringAsFixed(4)}, ${_todayLog!.checkInLocation!['longitude']!.toStringAsFixed(4)}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          const SizedBox(height: 40),

          // Timer
          Text(
            _durationStr,
            style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              fontFamily: 'Monospace',
            ),
          ),
          const SizedBox(height: 40),

          // Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: _handlePauseResume,
                icon: Icon(
                  _todayLog!.isPaused ? Icons.play_arrow : Icons.pause,
                ),
                label: Text(_todayLog!.isPaused ? 'Resume' : 'Pause'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _todayLog!.isPaused
                      ? Colors.green
                      : Colors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(width: 20),
              ElevatedButton.icon(
                onPressed: _todayLog!.isPaused
                    ? null
                    : _handleCheckOut, // Disable checkout if paused? Or allow it.
                icon: const Icon(Icons.logout),
                label: const Text('Check Out'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ),
          if (_todayLog!.isPaused)
            const Padding(
              padding: EdgeInsets.only(top: 16.0),
              child: Text(
                'Resume work to Check Out',
                style: TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}
