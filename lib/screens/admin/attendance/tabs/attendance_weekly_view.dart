import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../../models/attendance_log_model.dart';
import '../../../../models/user_model.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';

class AttendanceWeeklyView extends StatefulWidget {
  const AttendanceWeeklyView({super.key});

  @override
  State<AttendanceWeeklyView> createState() => _AttendanceWeeklyViewState();
}

class _AttendanceWeeklyViewState extends State<AttendanceWeeklyView> {
  DateTime _selectedWeekStart = DateTime.now().subtract(
    Duration(days: DateTime.now().weekday - 1),
  );

  Future<void> _selectWeek(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedWeekStart,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      helpText: 'SELECT START OF WEEK',
    );
    if (picked != null) {
      // Adjust to Monday of that week
      final startOfWeek = picked.subtract(Duration(days: picked.weekday - 1));
      if (startOfWeek != _selectedWeekStart) {
        setState(() {
          _selectedWeekStart = startOfWeek;
        });
      }
    }
  }

  Future<void> _printWeeklyPdf(
    Map<String, int> aggregatedData,
    Map<String, UserModel?> userDetails,
  ) async {
    final doc = pw.Document();
    final startStr = DateFormat('dd MMM').format(_selectedWeekStart);
    final endStr = DateFormat(
      'dd MMM yyyy',
    ).format(_selectedWeekStart.add(const Duration(days: 6)));

    doc.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Header(level: 0, child: pw.Text('Weekly Attendance Report')),
              pw.Text('Period: $startStr - $endStr'),
              pw.SizedBox(height: 20),
              pw.Table.fromTextArray(
                context: context,
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                data: <List<String>>[
                  <String>['No', 'Name', 'NIM', 'Total Duration'],
                  ...aggregatedData.entries.toList().asMap().entries.map((
                    entry,
                  ) {
                    final index = entry.key + 1;
                    final userId = entry.value.key;
                    final totalMinutes = entry.value.value;
                    final user = userDetails[userId];
                    final name = user?.name ?? 'Unknown';
                    final nim = user?.nim ?? '-';
                    final duration =
                        '${(totalMinutes / 60).floor()}h ${totalMinutes % 60}m';

                    return [index.toString(), name, nim, duration];
                  }),
                ],
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.save(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Week: ${DateFormat('dd MMM').format(_selectedWeekStart)} - ${DateFormat('dd MMM yyyy').format(_selectedWeekStart.add(const Duration(days: 6)))}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _selectWeek(context),
                icon: const Icon(Icons.calendar_view_week, size: 18),
                label: const Text('Change Week'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey[200],
                  foregroundColor: Colors.black,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<AttendanceLogModel>>(
            stream: DatabaseService().getLogsByDateRange(
              _selectedWeekStart,
              _selectedWeekStart.add(const Duration(days: 6)),
            ),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(
                  child: Text('No attendance logs for this week.'),
                );
              }

              final logs = snapshot.data!;
              // Aggregate data
              final Map<String, int> aggregatedData = {};
              for (final log in logs) {
                if (log.duration > 0) {
                  aggregatedData[log.userId] =
                      (aggregatedData[log.userId] ?? 0) + log.duration;
                }
              }

              return Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: aggregatedData.length,
                      itemBuilder: (context, index) {
                        final userId = aggregatedData.keys.elementAt(index);
                        final totalMinutes = aggregatedData[userId]!;

                        return FutureBuilder<UserModel?>(
                          future: AuthService().getUserDetails(userId),
                          builder: (context, userSnapshot) {
                            final user = userSnapshot.data;
                            final name = user?.name ?? 'Unknown';
                            final nim = user?.nim ?? '-';
                            final duration =
                                '${(totalMinutes / 60).floor()}h ${totalMinutes % 60}m';

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ListTile(
                                leading: CircleAvatar(
                                  child: Text(
                                    name.isNotEmpty
                                        ? name[0].toUpperCase()
                                        : '?',
                                  ),
                                ),
                                title: Text(name),
                                subtitle: Text(nim),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    duration,
                                    style: const TextStyle(
                                      color: Colors.blue,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: SizedBox(
                      width: double.infinity,
                      child: FutureBuilder<Map<String, UserModel?>>(
                        future: () async {
                          final userDetails = <String, UserModel?>{};
                          for (final userId in aggregatedData.keys) {
                            userDetails[userId] = await AuthService()
                                .getUserDetails(userId);
                          }
                          return userDetails;
                        }(),
                        builder: (context, snapshot) {
                          return ElevatedButton.icon(
                            onPressed: snapshot.hasData
                                ? () => _printWeeklyPdf(
                                    aggregatedData,
                                    snapshot.data!,
                                  )
                                : null,
                            icon: const Icon(Icons.print),
                            label: const Text('Print Weekly Report'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              backgroundColor: Colors.black,
                              foregroundColor: const Color(0xFFFFC101),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
