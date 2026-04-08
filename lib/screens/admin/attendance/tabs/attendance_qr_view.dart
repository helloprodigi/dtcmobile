import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../models/attendance_qr_model.dart';
import '../../../../services/database_service.dart';

class AttendanceQrView extends StatefulWidget {
  const AttendanceQrView({super.key});

  @override
  State<AttendanceQrView> createState() => _AttendanceQrViewState();
}

class _AttendanceQrViewState extends State<AttendanceQrView> {
  AttendanceQrModel? _currentQr;
  bool _isLoading = true;
  Timer? _timer;
  String _timeLeft = '';

  @override
  void initState() {
    super.initState();
    _checkAndGenerateQr();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _checkAndGenerateQr() async {
    setState(() => _isLoading = true);
    try {
      final existingQr = await DatabaseService().getActiveQr();
      final now = DateTime.now();

      if (existingQr != null && existingQr.expiresAt.isAfter(now)) {
        // Valid QR exists
        _setQr(existingQr);
      } else {
        // No QR or expired, generate new one
        await _generateNewQr();
      }
    } catch (e) {
      debugPrint('Error checking QR: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading QR: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _generateNewQr() async {
    final now = DateTime.now();
    final expiresAt = now.add(const Duration(minutes: 15));
    // Unique code based on timestamp
    final code = 'DTC_LAB_PRESENCE_${now.millisecondsSinceEpoch}';

    final newQr = AttendanceQrModel(
      code: code,
      createdAt: now,
      expiresAt: expiresAt,
    );

    await DatabaseService().saveActiveQr(newQr);
    _setQr(newQr);
  }

  void _setQr(AttendanceQrModel qr) {
    setState(() {
      _currentQr = qr;
    });
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_currentQr == null) return;

      final now = DateTime.now();
      final difference = _currentQr!.expiresAt.difference(now);

      if (difference.isNegative) {
        timer.cancel();
        setState(() {
          _timeLeft = 'Expired';
        });
        // Optionally auto-refresh or just show expired
      } else {
        final minutes = difference.inMinutes;
        final seconds = difference.inSeconds % 60;
        setState(() {
          _timeLeft =
              '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Scan to Check-In/Out',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          if (_currentQr != null) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.3),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: QrImageView(
                data: _currentQr!.code,
                version: QrVersions.auto,
                size: 250.0,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Expires in: $_timeLeft',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _timeLeft == 'Expired' ? Colors.red : Colors.blue,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Generated at: ${DateFormat('HH:mm').format(_currentQr!.createdAt)}',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
          const SizedBox(height: 30),
          ElevatedButton.icon(
            onPressed: _isLoading ? null : _checkAndGenerateQr,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh QR Code'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}
