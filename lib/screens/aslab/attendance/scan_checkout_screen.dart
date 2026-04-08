import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import '../../../services/database_service.dart';

class ScanCheckOutScreen extends StatefulWidget {
  const ScanCheckOutScreen({super.key});

  @override
  State<ScanCheckOutScreen> createState() => _ScanCheckOutScreenState();
}

class _ScanCheckOutScreenState extends State<ScanCheckOutScreen> {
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
      if (!code.startsWith('DTC_LAB_PRESENCE_')) {
        throw Exception(
          'Invalid QR Code. Please scan the Daily Attendance QR.',
        );
      }

      // Validate against DB
      final activeQr = await DatabaseService().getActiveQr();

      if (activeQr == null) {
        throw Exception(
          'No active QR code found. Please ask admin to generate one.',
        );
      }

      if (activeQr.code != code) {
        throw Exception('Invalid or expired QR Code.');
      }

      if (activeQr.expiresAt.isBefore(DateTime.now())) {
        throw Exception('QR Code has expired.');
      }

      // Get Location
      final position = await _determinePosition();
      final location = {
        'latitude': position.latitude,
        'longitude': position.longitude,
      };

      // Check Out
      await DatabaseService().checkOut(user.uid, location);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Check-out Successful!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true); // Return true to refresh
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<Position> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permissions are permanently denied.');
    }

    return await Geolocator.getCurrentPosition();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
    // Resume scanning after delay
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Check-Out QR')),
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
