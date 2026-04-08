import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../models/achievement_model.dart';

class AchievementDetailScreen extends StatelessWidget {
  final AchievementModel achievement;

  const AchievementDetailScreen({super.key, required this.achievement});

  Future<void> _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Prestasi')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Photo
            if (achievement.photoUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  achievement.photoUrl,
                  width: double.infinity,
                  height: 250,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.broken_image, size: 100),
                ),
              ),
            const SizedBox(height: 16),

            // Title
            Text(
              achievement.title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            // Status chip
            Chip(
              label: Text(achievement.status.toUpperCase()),
              backgroundColor: achievement.status == 'approved'
                  ? Colors.green[100]
                  : achievement.status == 'rejected'
                  ? Colors.red[100]
                  : Colors.orange[100],
            ),
            const SizedBox(height: 16),

            _buildInfoRow('Kategori', achievement.category),
            _buildInfoRow('Tempat', achievement.place),
            _buildInfoRow(
              'Tanggal',
              DateFormat('dd MMMM yyyy').format(achievement.eventDate),
            ),
            _buildInfoRow('Anggota Tim', achievement.teamMembers),

            if (achievement.documentationLink.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Link Dokumentasi',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              InkWell(
                onTap: () => _launchUrl(achievement.documentationLink),
                child: Text(
                  achievement.documentationLink,
                  style: const TextStyle(
                    color: Colors.blue,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],

            if (achievement.message.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Pesan & Kesan',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 4),
              Text(achievement.message),
            ],

            const SizedBox(height: 24),
            _buildInfoRow(
              'Diajukan pada',
              DateFormat('dd MMMM yyyy HH:mm').format(achievement.submittedAt),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
