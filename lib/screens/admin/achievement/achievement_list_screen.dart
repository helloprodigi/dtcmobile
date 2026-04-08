import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../models/achievement_model.dart';
import '../../../services/database_service.dart';
import '../../../services/auth_service.dart';
import 'achievement_detail_screen.dart';
import 'achievement_form_screen.dart';

class AchievementListScreen extends StatelessWidget {
  final AuthService _auth = AuthService();
  final DatabaseService _db = DatabaseService();

  AchievementListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prestasi'),
        actions: [
          StreamBuilder(
            stream: _auth.user,
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                return FutureBuilder(
                  future: _auth.getUserDetails(snapshot.data!.uid),
                  builder: (context, userSnapshot) {
                    if (userSnapshot.hasData) {
                      final role = userSnapshot.data!.role;
                      // Aslab dan Talent bisa submit achievement
                      if (role == 'aslab' || role == 'talent') {
                        return IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const AchievementFormScreen(),
                              ),
                            );
                          },
                        );
                      }
                    }
                    return const SizedBox.shrink();
                  },
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: StreamBuilder<List<AchievementModel>>(
        stream: _db.achievements,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text('Belum ada prestasi yang ditampilkan.'),
            );
          }

          // Filter hanya yang visible dan approved untuk non-admin
          return StreamBuilder(
            stream: _auth.user,
            builder: (context, userSnapshot) {
              return FutureBuilder(
                future: userSnapshot.hasData
                    ? _auth.getUserDetails(userSnapshot.data!.uid)
                    : null,
                builder: (context, roleSnapshot) {
                  final isAdmin =
                      roleSnapshot.hasData &&
                      roleSnapshot.data!.role == 'admin';

                  final achievements = isAdmin
                      ? snapshot.data!
                      : snapshot.data!
                            .where((a) => a.isVisible && a.status == 'approved')
                            .toList();

                  if (achievements.isEmpty) {
                    return const Center(
                      child: Text('Belum ada prestasi yang ditampilkan.'),
                    );
                  }

                  return SingleChildScrollView(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Foto')),
                          DataColumn(label: Text('Nama Kegiatan')),
                          DataColumn(label: Text('Kategori')),
                          DataColumn(label: Text('Tempat')),
                          DataColumn(label: Text('Tanggal')),
                          DataColumn(label: Text('Anggota')),
                          DataColumn(label: Text('Status')),
                          DataColumn(label: Text('Aksi')),
                        ],
                        rows: achievements.map((achievement) {
                          return DataRow(
                            cells: [
                              DataCell(
                                achievement.photoUrl.isNotEmpty
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: Image.network(
                                          achievement.photoUrl,
                                          width: 60,
                                          height: 60,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                                return Container(
                                                  width: 60,
                                                  height: 60,
                                                  color: Colors.grey[300],
                                                  child: const Icon(
                                                    Icons.image,
                                                  ),
                                                );
                                              },
                                        ),
                                      )
                                    : Container(
                                        width: 60,
                                        height: 60,
                                        color: Colors.grey[300],
                                        child: const Icon(Icons.image),
                                      ),
                              ),
                              DataCell(
                                SizedBox(
                                  width: 200,
                                  child: Text(
                                    achievement.title,
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 2,
                                  ),
                                ),
                              ),
                              DataCell(Text(achievement.category)),
                              DataCell(
                                SizedBox(
                                  width: 150,
                                  child: Text(
                                    achievement.place,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  DateFormat(
                                    'dd MMM yyyy',
                                  ).format(achievement.eventDate),
                                ),
                              ),
                              DataCell(
                                SizedBox(
                                  width: 150,
                                  child: Text(
                                    achievement.teamMembers,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              DataCell(
                                Chip(
                                  label: Text(
                                    achievement.status.toUpperCase(),
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                  backgroundColor:
                                      achievement.status == 'approved'
                                      ? Colors.green[100]
                                      : achievement.status == 'rejected'
                                      ? Colors.red[100]
                                      : Colors.orange[100],
                                ),
                              ),
                              DataCell(
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.visibility),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                AchievementDetailScreen(
                                                  achievement: achievement,
                                                ),
                                          ),
                                        );
                                      },
                                    ),
                                    if (isAdmin) ...[
                                      IconButton(
                                        icon: const Icon(Icons.edit),
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  AchievementFormScreen(
                                                    achievement: achievement,
                                                  ),
                                            ),
                                          );
                                        },
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          achievement.isVisible
                                              ? Icons.visibility
                                              : Icons.visibility_off,
                                        ),
                                        onPressed: () async {
                                          await _db.updateAchievement(
                                            achievement.id,
                                            {
                                              'isVisible':
                                                  !achievement.isVisible,
                                            },
                                          );
                                        },
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete),
                                        color: Colors.red,
                                        onPressed: () async {
                                          final confirm = await showDialog<bool>(
                                            context: context,
                                            builder: (context) => AlertDialog(
                                              title: const Text(
                                                'Hapus Prestasi',
                                              ),
                                              content: const Text(
                                                'Yakin ingin menghapus prestasi ini?',
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                        context,
                                                        false,
                                                      ),
                                                  child: const Text('Batal'),
                                                ),
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                        context,
                                                        true,
                                                      ),
                                                  child: const Text('Hapus'),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (confirm == true) {
                                            await _db.deleteAchievement(
                                              achievement.id,
                                            );
                                          }
                                        },
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
