import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/auth_service.dart';
import 'attendance/attendance_screen.dart';
import 'activity/aslab_activity_list_screen.dart';
import 'task/aslab_task_list_screen.dart';
import '../profile/profile_screen.dart';
import '../shared/co_guide_screen.dart';
import '../shared/co_library_screen.dart';

class AslabDashboard extends StatelessWidget {
  final AuthService _auth = AuthService();

  AslabDashboard({super.key});

  Widget _buildMenuCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(icon, size: 32, color: color),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              backgroundColor: Colors.transparent,
              elevation: 0,
              expandedHeight: 140,
              flexibleSpace: FlexibleSpaceBar(
                background: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            child: Image.asset(
                              'assets/images/prodigi-icon.png',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                'DTC Mobile',
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF1A1A1A),
                                    ),
                              ),
                              Text(
                                'Creating future innovators',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: Colors.grey[600]),
                              ),
                            ],
                          ),
                        ],
                      ),
                      SizedBox(height: 16),
                      if (user != null)
                        FutureBuilder(
                          future: _auth.getUserDetails(user.uid),
                          builder: (context, snapshot) {
                            if (snapshot.hasData) {
                              return Text(
                                'Hi, ${snapshot.data!.name}!',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      color: const Color(0xFFFFC101),
                                      fontWeight: FontWeight.w400,
                                    ),
                              );
                            }
                            return const SizedBox(height: 8);
                          },
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.logout_rounded),
                      color: Colors.red[700],
                      onPressed: () async {
                        await _auth.signOut();
                      },
                    ),
                  ),
                ),
              ],
            ),
            SliverPadding(
              padding: const EdgeInsets.all(24),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.0,
                ),
                delegate: SliverChildListDelegate([
                  _buildMenuCard(
                    context,
                    'Daily Attendance',
                    Icons.schedule_rounded,
                    const Color(0xFFFFC101),
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AttendanceScreen(),
                      ),
                    ),
                  ),
                  _buildMenuCard(
                    context,
                    'Activities',
                    Icons.event_rounded,
                    const Color(0xFF6366F1),
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AslabActivityListScreen(),
                      ),
                    ),
                  ),
                  _buildMenuCard(
                    context,
                    'My Tasks',
                    Icons.task_alt_rounded,
                    const Color(0xFF10B981),
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AslabTaskListScreen(),
                      ),
                    ),
                  ),
                  _buildMenuCard(
                    context,
                    'Submit Achievement',
                    Icons.emoji_events_rounded,
                    const Color(0xFFF59E0B),
                    () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Coming Soon!')),
                      );
                    },
                  ),
                  _buildMenuCard(
                    context,
                    'Profile',
                    Icons.person_rounded,
                    const Color(0xFFA855F7),
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ProfileScreen()),
                    ),
                  ),
                  _buildMenuCard(
                    context,
                    'Co-Guide',
                    Icons.menu_book_rounded,
                    const Color(0xFF06B6D4),
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const CoGuideScreen()),
                    ),
                  ),
                  _buildMenuCard(
                    context,
                    'Co-Library',
                    Icons.library_books_rounded,
                    const Color(0xFFEC4899),
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CoLibraryScreen(),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
