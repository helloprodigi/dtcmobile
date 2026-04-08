import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../services/database_service.dart';
import '../../../models/activity_attendee_model.dart';
import '../../../services/auth_service.dart';

class ScanActivityScreen extends StatefulWidget {
  final String activityId;
  const ScanActivityScreen({super.key, required this.activityId});

  @override
  State<ScanActivityScreen> createState() => _ScanActivityScreenState();
}

class _ScanActivityScreenState extends State<ScanActivityScreen> {
  bool _isProcessing = false;
  final MobileScannerController _controller = MobileScannerController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _processCode(String code) async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showError('User not logged in');
      return;
    }

    try {
      if (!code.startsWith('ACTIVITY:')) {
        throw Exception('Invalid QR Code. Please scan the Activity QR.');
      }

      final parts = code.split(':');
      if (parts.length < 3) throw Exception('Invalid QR Format');

      final activityId = parts[1];
      // final token = parts[2]; // Can be used for expiration check if needed

      if (activityId != widget.activityId) {
        throw Exception('This QR is for a different activity.');
      }

      // Validate with Database
      final activity = await DatabaseService().getActivity(activityId);
      if (activity == null) {
        throw Exception('Activity not found.');
      }

      if (activity.status != 'ongoing') {
        throw Exception(
          'Activity is not ongoing (Status: ${activity.status}).',
        );
      }

      if (activity.qrCode != code) {
        throw Exception('QR Code is invalid or expired.');
      }

      // Fetch user details for name/nim
      final userDetails = await AuthService().getUserDetails(user.uid);

      final attendee = ActivityAttendeeModel(
        id: '',
        activityId: activityId,
        userId: user.uid,
        userName: userDetails?.name ?? 'Unknown',
        userNim: userDetails?.nim ?? '-',
        timestamp: DateTime.now(),
      );

      await DatabaseService().recordActivityAttendance(attendee);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Attendance Recorded!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Activity Attendance')),
      body: MobileScanner(
        controller: _controller,
        onDetect: (capture) {
          final List<Barcode> barcodes = capture.barcodes;
          for (final barcode in barcodes) {
            if (barcode.rawValue != null) {
              _processCode(barcode.rawValue!);
              break;
            }
          }
        },
      ),
    );
  }
}
