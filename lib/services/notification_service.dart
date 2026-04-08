import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> sendWhatsAppNotification({
    required List<String> userIds,
    required String message,
  }) async {
    try {
      // 1. Get Credentials
      final credDoc = await _firestore
          .collection('credentials')
          .doc('whatsapp')
          .get();
      if (!credDoc.exists) {
        print('WhatsApp credentials not found');
        return;
      }
      final credData = credDoc.data() as Map<String, dynamic>;
      final baseUrl = credData['base_url'];
      final session = credData['session'];

      if (baseUrl == null || session == null) {
        print('Invalid WhatsApp credentials');
        return;
      }

      // Deduplicate user IDs
      final uniqueUserIds = userIds.toSet().toList();

      // 2. Get Users and Send
      for (String uid in uniqueUserIds) {
        final userDoc = await _firestore.collection('users').doc(uid).get();
        if (!userDoc.exists) continue;

        final userData = userDoc.data() as Map<String, dynamic>;
        String? phone = userData['whatsapp'];

        if (phone != null && phone.isNotEmpty) {
          // Sanitize phone number
          // Remove all non-digit characters first
          phone = phone.replaceAll(RegExp(r'\D'), '');

          if (phone.startsWith('0')) {
            phone = '62${phone.substring(1)}';
          } else if (phone.startsWith('62')) {
            // Already correct
          } else if (phone.startsWith('8')) {
            phone = '62$phone';
          }

          await _sendToApi(baseUrl, session, phone, message);
        }
      }
    } catch (e) {
      print('Error sending WhatsApp notification: $e');
    }
  }

  Future<void> _sendToApi(
    String baseUrl,
    String session,
    String target,
    String message,
  ) async {
    // Ensure baseUrl doesn't end with slash if we append /api...
    // But usually base_url is just the domain.
    // The prompt says POST: [BASE_URL]/api/sendtext
    // If base_url is "https://wa.helloprodigi.web.id", then it's fine.

    final url = Uri.parse('$baseUrl/api/sendtext');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'sessions': session,
          'target': target,
          'message': message,
        }),
      );

      if (response.statusCode == 200) {
        print('Notification sent to $target');
      } else {
        print('Failed to send to $target: ${response.body}');
      }
    } catch (e) {
      print('Exception sending to $target: $e');
    }
  }
}
