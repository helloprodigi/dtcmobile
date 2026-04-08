import 'package:flutter/material.dart';
import 'tabs/attendance_qr_view.dart';
import 'tabs/attendance_daily_view.dart';
import 'tabs/attendance_weekly_view.dart';

class AttendanceDashboardScreen extends StatelessWidget {
  const AttendanceDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Attendance'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'QR Code'),
              Tab(text: 'Logs History'),
              Tab(text: 'Weekly Report'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            AttendanceQrView(),
            AttendanceDailyView(),
            AttendanceWeeklyView(),
          ],
        ),
      ),
    );
  }
}
