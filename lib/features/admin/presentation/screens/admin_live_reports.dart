import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/repositories/admin_reporting_repository.dart';
import '../../data/repositories/admin_repository.dart';

/// Live reports intentionally use the reporting endpoint rather than the
/// management screens' in-memory lists or a selected invoice's ledger stream.
class AdminLiveReports extends StatefulWidget {
  const AdminLiveReports({
    super.key,
    required this.session,
    this.createRepository,
  });
  final AdminRepository session;
  final AdminReportingRepository Function(AdminRepository)? createRepository;

  @override
  State<AdminLiveReports> createState() => _AdminLiveReportsState();
}

class _AdminLiveReportsState extends State<AdminLiveReports> {
  late final report =
      widget.createRepository?.call(widget.session) ??
      AdminReportingRepository(widget.session);
  late DateTime start, end;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().toUtc().add(const Duration(minutes: 330));
    start = DateTime(now.year, now.month);
    end = DateTime(now.year, now.month + 1, 0);
    report.load(start, end);
  }

  @override
  void dispose() {
    report.dispose();
    super.dispose();
  }

  String money(Object? value) => NumberFormat.currency(
    locale: 'en_LK',
    symbol: 'LKR ',
    decimalDigits: 2,
  ).format((value as int) / 100);

  Widget metric(String label, Object? value) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Text('$label: $value'),
    ),
  );

  String recordText(Map<String, Object?> row) {
    const labels = {
      'id': 'Record',
      'status': 'Status',
      'classroomId': 'Classroom',
      'enrollmentDate': 'Enrolled',
      'jobTitle': 'Employment title',
      'assignedClassroomIds': 'Assigned classrooms',
      'capacity': 'Capacity',
      'studentId': 'Student',
      'invoiceId': 'Invoice',
      'paymentAt': 'Payment date',
      'amountMinor': 'Amount',
      'paidMinor': 'Paid',
    };
    return row.entries
        .where((entry) => labels.containsKey(entry.key) && entry.value != null)
        .map(
          (entry) =>
              '${labels[entry.key]}: ${entry.key.endsWith('Minor') ? money(entry.value) : entry.value}',
        )
        .join('\n');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: report,
    builder: (context, _) {
      final summary = report.summary;
      final enrollment = summary?['enrollment'] as Map?;
      final staff = summary?['staff'] as Map?;
      final rooms = summary?['classrooms'] as Map?;
      final invoices = summary?['invoices'] as Map?;
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Nursery Reports',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.date_range),
                label: Text(
                  '${AdminReportingRepository.day(start)} – ${AdminReportingRepository.day(end)}',
                ),
                onPressed: report.loading
                    ? null
                    : () async {
                        final range = await showDateRangePicker(
                          context: context,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                          initialDateRange: DateTimeRange(
                            start: start,
                            end: end,
                          ),
                        );
                        if (range == null || !mounted) return;
                        setState(() {
                          start = range.start;
                          end = range.end;
                        });
                        await report.load(start, end);
                      },
              ),
              OutlinedButton.icon(
                onPressed: report.loading
                    ? null
                    : () => report.load(start, end),
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh report'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Asia/Colombo · Maximum 366 days. Membership and capacity are current; invoices include overlapping billing months. Receipts use payment dates.',
          ),
          if (report.loading) const LinearProgressIndicator(),
          if (report.error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                report.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (summary != null) ...[
            Text('Snapshot: ${summary['generatedAt']}'),
            Wrap(
              children: [
                metric('Students', enrollment!['total']),
                metric('New enrollments in period', enrollment['newInPeriod']),
                metric('Staff', staff!['total']),
                metric('Active classrooms', rooms!['active']),
                metric(
                  'Occupied / capacity',
                  '${rooms['occupied']} / ${rooms['capacity']}',
                ),
                metric('Available places', rooms['available']),
                metric('Over-capacity rooms', rooms['overCapacity']),
                metric(
                  'Active students outside active rooms',
                  rooms['activeStudentsOutsideActiveRooms'],
                ),
              ],
            ),
            Text('Enrollment states: ${enrollment['byStatus']}'),
            Text('Staff states: ${staff['byStatus']}'),
            Text(
              'Active staff by employment title: ${staff['activeByJobTitle']}',
            ),
            const SizedBox(height: 16),
            Text('Billing', style: Theme.of(context).textTheme.titleLarge),
            Wrap(
              children: [
                metric('Invoiced', money(invoices!['billedMinor'])),
                metric(
                  'Paid against these invoices',
                  money(invoices['paidMinor']),
                ),
                metric('Outstanding', money(invoices['outstandingMinor'])),
                metric('Overdue now', money(invoices['overdueMinor'])),
                metric('Receipts in period', money(invoices['receiptsMinor'])),
                metric(
                  'Retained payments on void invoices',
                  money(invoices['retainedVoidedMinor']),
                ),
                metric('Voided invoices excluded', invoices['voidedCount']),
              ],
            ),
            const Text(
              'Invoice totals exclude voided invoices. Retained payments on voided invoices are shown separately. Paid-to-date reconciles against the immutable ledger.',
            ),
            const SizedBox(height: 16),
            Text(
              'Observations: unavailable',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text((summary['observations'] as Map)['explanation'] as String),
            const SizedBox(height: 20),
            Text(
              'Check individual records',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Text(
              'Pages show current records at request time; refresh the summary after changes. Student, staff and classroom pages show current membership. Financial pages follow the selected period.',
            ),
            DropdownButton<String>(
              value: report.kind,
              isExpanded: true,
              items:
                  const [
                        'students',
                        'staff',
                        'classrooms',
                        'invoices',
                        'transactions',
                      ]
                      .map(
                        (kind) =>
                            DropdownMenuItem(value: kind, child: Text(kind)),
                      )
                      .toList(),
              onChanged: report.loading
                  ? null
                  : (kind) {
                      if (kind != null) report.page(kind);
                    },
            ),
            TextButton(
              onPressed: report.loading ? null : () => report.page(report.kind),
              child: const Text('Load first page'),
            ),
            for (final row in report.rows)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: SelectableText(recordText(row)),
                ),
              ),
            if (report.nextCursor != null)
              TextButton(
                onPressed: report.loading
                    ? null
                    : () => report.page(report.kind, more: true),
                child: const Text('Load next page'),
              ),
          ],
        ],
      );
    },
  );
}
