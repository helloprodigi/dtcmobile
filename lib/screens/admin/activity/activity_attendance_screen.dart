import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../models/activity_model.dart';
import '../../../models/activity_attendee_model.dart';
import '../../../services/database_service.dart';

class ActivityAttendanceScreen extends StatelessWidget {
  final ActivityModel activity;

  const ActivityAttendanceScreen({super.key, required this.activity});

  Future<void> _printPdf(List<ActivityAttendeeModel> attendees) async {
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Header(
                level: 0,
                child: pw.Text('Attendance Report: ${activity.title}'),
              ),
              pw.Text(
                'Date: ${DateFormat('dd MMM yyyy').format(activity.startTime)}',
              ),
              pw.Text('Location: ${activity.location}'),
              pw.SizedBox(height: 20),
              pw.Table.fromTextArray(
                context: context,
                data: <List<String>>[
                  <String>['No', 'Name', 'NIM', 'Time'],
                  ...attendees.asMap().entries.map((entry) {
                    final index = entry.key + 1;
                    final attendee = entry.value;
                    return [
                      index.toString(),
                      attendee.userName,
                      attendee.userNim,
                      DateFormat('HH:mm').format(attendee.timestamp),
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
    return Scaffold(
      appBar: AppBar(title: Text('Attendance: ${activity.title}')),
      body: StreamBuilder<List<ActivityAttendeeModel>>(
        stream: DatabaseService().getActivityAttendees(activity.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final attendees = snapshot.data ?? [];

          if (attendees.isEmpty) {
            return const Center(child: Text('No attendees yet.'));
          }

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: attendees.length,
                  itemBuilder: (context, index) {
                    final attendee = attendees[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(
                            attendee.userName.isNotEmpty
                                ? attendee.userName[0].toUpperCase()
                                : '?',
                          ),
                        ),
                        title: Text(attendee.userName),
                        subtitle: Text(attendee.userNim),
                        trailing: Text(
                          DateFormat('HH:mm').format(attendee.timestamp),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _printPdf(attendees),
                    icon: const Icon(Icons.print),
                    label: const Text('Print Attendance'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
