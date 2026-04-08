import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../models/activity_model.dart';
import '../../../services/database_service.dart';
import 'aslab_activity_detail_screen.dart';

class AslabActivityListScreen extends StatelessWidget {
  const AslabActivityListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Activities & Events'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Happening'),
              Tab(text: 'History'),
            ],
          ),
        ),
        body: StreamBuilder<List<ActivityModel>>(
          stream: DatabaseService().activities,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Center(child: Text('No activities found.'));
            }

            final allActivities = snapshot.data!;

            // Filter and Sort
            final ongoing = allActivities
                .where((a) => a.status == 'ongoing')
                .toList();
            ongoing.sort((a, b) => a.startTime.compareTo(b.startTime));

            final upcoming = allActivities
                .where((a) => a.status == 'scheduled')
                .toList();
            upcoming.sort((a, b) => a.startTime.compareTo(b.startTime));

            final history = allActivities
                .where((a) => a.status == 'completed')
                .toList();
            history.sort(
              (a, b) => b.startTime.compareTo(a.startTime),
            ); // Newest first

            return TabBarView(
              children: [
                _buildHappeningList(context, ongoing, upcoming),
                _buildHistoryList(context, history),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHappeningList(
    BuildContext context,
    List<ActivityModel> ongoing,
    List<ActivityModel> upcoming,
  ) {
    if (ongoing.isEmpty && upcoming.isEmpty) {
      return const Center(child: Text('No happening events.'));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (ongoing.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'Ongoing Events',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
          ),
          ...ongoing.map(
            (activity) => _OngoingActivityCard(activity: activity),
          ),
          const SizedBox(height: 24),
        ],
        if (upcoming.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'Upcoming Events',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
          ),
          ...upcoming.map((activity) => _ActivityCard(activity: activity)),
        ],
      ],
    );
  }

  Widget _buildHistoryList(BuildContext context, List<ActivityModel> history) {
    if (history.isEmpty) {
      return const Center(child: Text('No history events.'));
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox();

    return FutureBuilder<List<String>>(
      future: DatabaseService().getUserAttendedActivityIds(user.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final attendedIds = snapshot.data ?? [];

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: history.length,
          itemBuilder: (context, index) {
            final activity = history[index];
            final isAttended = attendedIds.contains(activity.id);
            return _ActivityCard(
              activity: activity,
              isHistory: true,
              isAttended: isAttended,
            );
          },
        );
      },
    );
  }
}

class _ActivityCard extends StatelessWidget {
  final ActivityModel activity;
  final bool isHistory;
  final bool isAttended;

  const _ActivityCard({
    required this.activity,
    this.isHistory = false,
    this.isAttended = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: isHistory ? 1 : 3,
      color: isHistory ? Colors.grey[100] : Colors.white,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  AslabActivityDetailScreen(activity: activity),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      activity.title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isHistory ? Colors.grey[700] : Colors.black,
                      ),
                    ),
                  ),
                  if (isAttended)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Hadir',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                activity.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    '${DateFormat('dd MMM yyyy, HH:mm').format(activity.startTime)} - ${DateFormat('HH:mm').format(activity.endTime)}',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    activity.location,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OngoingActivityCard extends StatefulWidget {
  final ActivityModel activity;

  const _OngoingActivityCard({required this.activity});

  @override
  State<_OngoingActivityCard> createState() => _OngoingActivityCardState();
}

class _OngoingActivityCardState extends State<_OngoingActivityCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Color?> _colorAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )..repeat(reverse: true);

    _colorAnimation = ColorTween(
      begin: Colors.green.withOpacity(0.1),
      end: Colors.green.withOpacity(0.3),
    ).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _colorAnimation,
      builder: (context, child) {
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Colors.green, width: 2),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: _colorAnimation.value!,
                blurRadius: 10,
                spreadRadius: 2,
              ),
            ],
          ),
          child: child,
        );
      },
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  AslabActivityDetailScreen(activity: widget.activity),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      widget.activity.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Colors.green,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'ONGOING',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                widget.activity.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.access_time, size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(
                    '${DateFormat('HH:mm').format(widget.activity.startTime)} - ${DateFormat('HH:mm').format(widget.activity.endTime)}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on, size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(
                    widget.activity.location,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
