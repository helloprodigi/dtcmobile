import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../models/achievement_model.dart';
import '../../../services/database_service.dart';
import '../../../services/auth_service.dart';

class AchievementFormScreen extends StatefulWidget {
  const AchievementFormScreen({super.key});

  @override
  State<AchievementFormScreen> createState() => _AchievementFormScreenState();
}

class _AchievementFormScreenState extends State<AchievementFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _competitionNameController = TextEditingController();
  final _organizerController = TextEditingController();
  final _organizerIgController = TextEditingController();
  final _levelController = TextEditingController();
  final _predicateController = TextEditingController();
  final _certificateLinkController = TextEditingController();
  final _documentationLinkController = TextEditingController();
  final _tipsController = TextEditingController();
  final _contactWaController = TextEditingController();
  final _teamNameController = TextEditingController();

  bool _isTeam = false;
  bool _loading = false;

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _loading = true);

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final userDetails = await AuthService().getUserDetails(user.uid);

      final achievement = AchievementModel(
        id: '',
        photoUrl: '',
        title: _competitionNameController.text,
        category: _levelController.text,
        place: _organizerController.text,
        eventDate: DateTime.now(),
        teamMembers: userDetails?.name ?? 'Unknown',
        documentationLink: _documentationLinkController.text,
        message: _tipsController.text,
        submittedBy: user.uid,
        submittedAt: DateTime.now(),
        status: 'pending',
        isVisible: false,
        // Old fields for backward compatibility
        leaderName: userDetails?.name ?? 'Unknown',
        leaderNim: userDetails?.nim ?? '-',
        leaderMajor: userDetails?.prodi ?? '-',
        isTeam: _isTeam,
        teamName: _isTeam ? _teamNameController.text : '',
        competitionName: _competitionNameController.text,
        organizer: _organizerController.text,
        organizerIg: _organizerIgController.text,
        level: _levelController.text,
        predicate: _predicateController.text,
        certificateLink: _certificateLinkController.text,
        tips: _tipsController.text,
        contactWa: _contactWaController.text,
        members: [],
      );

      try {
        await DatabaseService().createAchievement(achievement.toMap());
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Achievement submitted successfully')),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      } finally {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Submit Achievement')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _competitionNameController,
              decoration: const InputDecoration(labelText: 'Competition Name'),
              validator: (val) => val!.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _organizerController,
              decoration: const InputDecoration(labelText: 'Organizer'),
              validator: (val) => val!.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _organizerIgController,
              decoration: const InputDecoration(
                labelText: 'Organizer Instagram',
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _levelController,
              decoration: const InputDecoration(
                labelText: 'Level (e.g. National)',
              ),
              validator: (val) => val!.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _predicateController,
              decoration: const InputDecoration(
                labelText: 'Predicate (e.g. 1st Place)',
              ),
              validator: (val) => val!.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Is Team?'),
              value: _isTeam,
              onChanged: (val) => setState(() => _isTeam = val),
            ),
            if (_isTeam)
              TextFormField(
                controller: _teamNameController,
                decoration: const InputDecoration(labelText: 'Team Name'),
                validator: (val) => val!.isEmpty ? 'Required' : null,
              ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _certificateLinkController,
              decoration: const InputDecoration(
                labelText: 'Certificate Link (GDrive)',
              ),
              validator: (val) => val!.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _documentationLinkController,
              decoration: const InputDecoration(
                labelText: 'Documentation Link',
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _tipsController,
              decoration: const InputDecoration(labelText: 'Tips & Tricks'),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _contactWaController,
              decoration: const InputDecoration(labelText: 'Contact WA'),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loading ? null : _submit,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _loading
                  ? const CircularProgressIndicator()
                  : const Text('Submit Achievement'),
            ),
          ],
        ),
      ),
    );
  }
}
