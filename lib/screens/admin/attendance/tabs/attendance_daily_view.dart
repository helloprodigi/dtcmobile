import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../../models/attendance_log_model.dart';
import '../../../../models/user_model.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';

class AttendanceDailyView extends StatefulWidget {
  const AttendanceDailyView({super.key});

  @override
  State<AttendanceDailyView> createState() => _AttendanceDailyViewState();
}

class _AttendanceDailyViewState extends State<AttendanceDailyView> {
  DateTime _selectedDate = DateTime.now();

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _printPdf(List<AttendanceLogModel> logs) async {
    final doc = pw.Document();
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);

    // Fetch all user details first
    final userDetails = <String, UserModel?>{};
    for (final log in logs) {
      if (!userDetails.containsKey(log.userId)) {
        userDetails[log.userId] = await AuthService().getUserDetails(
          log.userId,
        );
      }
    }

    doc.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Header(level: 0, child: pw.Text('Daily Attendance Report')),
              pw.Text('Date: $dateStr'),
              pw.SizedBox(height: 20),
              pw.Table.fromTextArray(
                context: context,
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                data: <List<String>>[
                  <String>[
                    'No',
                    'Name',
                    'NIM',
                    'Check In',
                    'Check Out',
                    'Duration',
                  ],
                  ...logs.asMap().entries.map((entry) {
                    final index = entry.key + 1;
                    final log = entry.value;
                    final user = userDetails[log.userId];
                    final name = user?.name ?? 'Unknown';
                    final nim = user?.nim ?? '-';
                    final checkIn = DateFormat('HH:mm').format(log.checkInTime);
                    final checkOut = log.checkOutTime != null
                        ? DateFormat('HH:mm').format(log.checkOutTime!)
                        : '-';
                    final duration = log.checkOutTime != null
                        ? '${(log.duration / 60).floor()}h ${log.duration % 60}m'
                        : '-';

                    return [
                      index.toString(),
                      name,
                      nim,
                      checkIn,
                      checkOut,
                      duration,
                    ];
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
                'Date: ${DateFormat('dd MMM yyyy').format(_selectedDate)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _selectDate(context),
                icon: const Icon(Icons.calendar_today, size: 18),
                label: const Text('Change Date'),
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
            stream: DatabaseService().getLogsByDate(_selectedDate),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(
                  child: Text('No attendance logs for this date.'),
                );
              }

              final logs = snapshot.data!;
              return Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: logs.length,
                      itemBuilder: (context, index) {
                        final log = logs[index];
                        return FutureBuilder<UserModel?>(
                          future: AuthService().getUserDetails(log.userId),
                          builder: (context, userSnapshot) {
                            if (!userSnapshot.hasData) {
                              return const Card(
                                child: ListTile(
                                  leading: CircularProgressIndicator(),
                                  title: Text('Loading...'),
                                ),
                              );
                            }

                            final user = userSnapshot.data;
                            final name = user?.name ?? 'Unknown';
                            final nim = user?.nim ?? '-';

                            final checkIn = DateFormat(
                              'HH:mm',
                            ).format(log.checkInTime);
                            final checkOut = log.checkOutTime != null
                                ? DateFormat('HH:mm').format(log.checkOutTime!)
                                : '-';

                            final duration = log.checkOutTime != null
                                ? '${(log.duration / 60).floor()}h ${log.duration % 60}m'
                                : '-';

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          backgroundColor: Colors.blue.shade100,
                                          child: Text(
                                            name.isNotEmpty
                                                ? name[0].toUpperCase()
                                                : '?',
                                            style: TextStyle(
                                              color: Colors.blue.shade900,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                name,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                ),
                                              ),
                                              Text(
                                                nim,
                                                style: TextStyle(
                                                  color: Colors.grey[600],
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (log.checkOutTime == null)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.green.withOpacity(
                                                0.1,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: Colors.green,
                                              ),
                                            ),
                                            child: const Text(
                                              'Active',
                                              style: TextStyle(
                                                color: Colors.green,
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const Divider(height: 24),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceAround,
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.login,
                                              color: Colors.green,
                                            ),
                                            const SizedBox(width: 10),
                                            Column(
                                              children: [
                                                const Text(
                                                  'Check In',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey,
                                                  ),
                                                ),
                                                Text(
                                                  checkIn,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.logout,
                                              color: Colors.red,
                                            ),
                                            const SizedBox(width: 10),
                                            Column(
                                              children: [
                                                const Text(
                                                  'Check Out',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey,
                                                  ),
                                                ),
                                                Text(
                                                  checkOut,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.timer,
                                              color: Colors.blue,
                                            ),
                                            const SizedBox(width: 10),
                                            Column(
                                              children: [
                                                const Text(
                                                  'Duration',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey,
                                                  ),
                                                ),
                                                Text(
                                                  duration,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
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
                      child: ElevatedButton.icon(
                        onPressed: () => _printPdf(logs),
                        icon: const Icon(Icons.print),
                        label: const Text('Print Daily Report'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          backgroundColor: Colors.black,
                          foregroundColor: const Color(0xFFFFC101),
                        ),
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
