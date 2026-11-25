import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/admin_models.dart';
import '../../data/models/admin_report_data.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/admin_reporting_repository.dart';
import '../widgets/admin_app_bar.dart';
import '../widgets/admin_scope.dart';
import '../widgets/empty_state_widget.dart';
import 'student_management_screen.dart';
import 'staff_management_screen.dart';
import 'classroom_management_screen.dart';
import 'fee_management_screen.dart';
import 'admin_live_reports.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class AdminReportsScreen extends StatefulWidget {
  final bool showAppBarBackButton;
  final ValueChanged<int>? onNavigateTab;
  const AdminReportsScreen({
    super.key,
    this.showAppBarBackButton = false,
    this.onNavigateTab,
  });
  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  late final repository = AdminScope.repositoryOf(context);
  String period = 'This Month';
  late DateTime start, end;
  @override
  void initState() {
    super.initState();
    _setPeriod(period);
  }

  void _setPeriod(String value) {
    final now = DateTime.now();
    period = value;
    if (value == 'Previous Month') {
      start = DateTime(now.year, now.month - 1);
      end = DateTime(now.year, now.month, 0);
    } else if (value == 'This Year') {
      start = DateTime(now.year);
      end = DateTime(now.year, 12, 31);
    } else {
      start = DateTime(now.year, now.month);
      end = DateTime(now.year, now.month + 1, 0);
    }
  }

  Future<void> _selectPeriod(String value) async {
    if (value == 'Custom Date Range') {
      final range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
        initialDateRange: DateTimeRange(start: start, end: end),
      );
      if (range != null && mounted) {
        setState(() {
          period = value;
          start = range.start;
          end = range.end;
        });
      }
    } else {
      setState(() => _setPeriod(value));
    }
  }

  void _navigate(int index) {
    if (widget.onNavigateTab != null && index != 5) {
      widget.onNavigateTab!(index);
      return;
    }
    final Widget destination = switch (index) {
      1 => const StudentManagementScreen(showAppBarBackButton: true),
      2 => const StaffManagementScreen(showAppBarBackButton: true),
      3 => const ClassroomManagementScreen(showAppBarBackButton: true),
      _ => const FeeManagementScreen(showBackButton: true),
    };
    AdminScope.push(context, destination);
  }

  void _preview(AdminReportData data) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminScope.capture(
          context,
          Scaffold(
            backgroundColor: SmartNestPalette.active.background,
            appBar: const AdminAppBar(
              title: 'Report Preview',
              showBackButton: true,
            ),
            body: SafeArea(child: _ReportBody(data: data, preview: true)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: SmartNestPalette.active.background,
    appBar: widget.showAppBarBackButton
        ? const AdminAppBar(title: 'Nursery Reports', showBackButton: true)
        : null,
    body: SafeArea(
      child: repository is! MockAdminRepository
          ? AdminLiveReports(
              session: repository,
              createRepository: (session) => AdminReportingRepository(
                session,
                call: AdminScope.maybeOf(context)?.reportingCall,
              ),
            )
          : ListenableBuilder(
              listenable: repository,
              builder: (context, _) {
                final data = AdminReportData(repository, start, end);
                return _ReportBody(
                  data: data,
                  onNavigate: _navigate,
                  controls: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: 250,
                        child: DropdownButtonFormField<String>(
                          key: ValueKey(period),
                          initialValue: period,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Reporting period',
                            border: OutlineInputBorder(),
                          ),
                          items:
                              [
                                    'This Month',
                                    'Previous Month',
                                    'This Year',
                                    'Custom Date Range',
                                  ]
                                  .map(
                                    (p) => DropdownMenuItem(
                                      value: p,
                                      child: Text(p),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (value) {
                            if (value != null) _selectPeriod(value);
                          },
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _preview(data),
                        icon: const Icon(Icons.preview_outlined),
                        label: Text('Report Preview'.tr()),
                      ),
                    ],
                  ),
                );
              },
            ),
    ),
  );
}

class _ReportBody extends StatelessWidget {
  final AdminReportData data;
  final ValueChanged<int>? onNavigate;
  final Widget? controls;
  final bool preview;
  const _ReportBody({
    required this.data,
    this.onNavigate,
    this.controls,
    this.preview = false,
  });
  String money(double value) => NumberFormat.currency(
    locale: 'en_LK',
    symbol: 'LKR ',
    decimalDigits: 2,
  ).format(value);
  String date(DateTime value) => DateFormat('d MMM yyyy').format(value);
  String get periodLabel => '${date(data.start)} – ${date(data.end)}';

  Widget _section(
    String title,
    String caption,
    List<Widget> children, {
    int? destination,
  }) => Card(
    margin: const EdgeInsets.only(bottom: 16),
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side:  BorderSide(color: SmartNestPalette.active.border),
    ),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AdminTextStyles.sectionHeading()),
          const SizedBox(height: 6),
          Text(caption, style: AdminTextStyles.caption()),
          const SizedBox(height: 16),
          ...children,
          if (destination != null && onNavigate != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => onNavigate!(destination),
                icon: const Icon(Icons.arrow_forward),
                label: const Text('View supporting records'),
              ),
            ),
        ],
      ),
    ),
  );
  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label, style: AdminTextStyles.tableText())),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AdminTextStyles.bodyMedium(),
          ),
        ),
      ],
    ),
  );
  Widget _bar(String label, int count, int total, Color color) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _row(
          label,
          '$count • ${total == 0 ? '0' : (100 * count / total).toStringAsFixed(1)}%',
        ),
        TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 400),
          tween: Tween(
            begin: 0,
            end: total == 0 ? 0 : (count / total).clamp(0.0, 1.0),
          ),
          builder: (_, value, _) => LinearProgressIndicator(
            value: value,
            minHeight: 9,
            color: color,
            backgroundColor: color.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ],
    ),
  );
  Widget _empty(String message) =>
      EmptyStateWidget(title: 'No data for this period', description: message);
  Widget _metrics(BuildContext context) {
    final metrics = <(String, String, String, Color)>[
      (
        'Total Students',
        '${data.students.length}',
        'Current snapshot • includes all statuses',
        SmartNestPalette.active.skyTint,
      ),
      (
        'Active Staff',
        '${data.activeStaff.length}',
        'Current snapshot',
        SmartNestPalette.active.mintTint,
      ),
      (
        'Active Classrooms',
        '${data.activeClassrooms}',
        'Current snapshot',
        SmartNestPalette.active.lavenderTint,
      ),
      (
        'Classroom Occupancy',
        '${(data.occupancy * 100).toStringAsFixed(1)}%',
        'Current active students / active room capacity',
        SmartNestPalette.active.peachTint,
      ),
      (
        'Total Fees Invoiced',
        money(data.invoiced),
        'Selected billing months • net of voids',
        SmartNestPalette.active.skyTint,
      ),
      (
        'Total Fees Collected',
        money(data.collected),
        'Payments dated within selected period',
        SmartNestPalette.active.mintTint,
      ),
      (
        'Outstanding Fees',
        money(data.outstanding),
        'Selected billing months • balance today',
        SmartNestPalette.active.yellowTint,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 950
            ? 4
            : constraints.maxWidth >= 600
            ? 2
            : 1;
        final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: metrics
              .map(
                (m) => SizedBox(
                  width: width,
                  child: Card(
                    color: m.$4,
                    elevation: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.$1, style: AdminTextStyles.dataLabel()),
                          const SizedBox(height: 10),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            child: Text(
                              m.$2,
                              key: ValueKey(m.$2),
                              style: AdminTextStyles.kpiValue(fontSize: 26),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(m.$3, style: AdminTextStyles.caption()),
                        ],
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  List<Widget> _enrollmentTrend() {
    final months = <DateTime, int>{};
    for (final student in data.newStudents) {
      final month = DateTime(
        student.enrollmentDate.year,
        student.enrollmentDate.month,
      );
      months[month] = (months[month] ?? 0) + 1;
    }
    if (months.length < 2) {
      return [
        const Text(
          'Not enough enrollment records across multiple months to show a trend.',
        ),
      ];
    }
    final keys = months.keys.toList()..sort();
    return [
      for (final month in keys)
        _bar(
          DateFormat('MMM yyyy').format(month),
          months[month]!,
          data.newStudents.length,
          AppColors.skyBlueDark,
        ),
    ];
  }

  List<Widget> _insights() {
    final insights = <(String, int)>[];
    for (final room in data.classrooms.where(
      (c) => c.status == ClassroomStatus.active,
    )) {
      if (data.utilization(room) >= .85) {
        insights.add((
          '${room.name} is nearing maximum capacity (${data.enrolled(room.id)} / ${room.capacity}).',
          3,
        ));
      }
      if (data.teachersFor(room.id).isEmpty) {
        insights.add((
          '${room.name} currently has no active assigned teacher.',
          2,
        ));
      }
    }
    final unpaid = data.fees
        .where((f) => !f.isVoided && f.outstandingAmount > 0)
        .length;
    if (unpaid > 0) {
      insights.add((
        '$unpaid invoice(s) have outstanding balances. Review the fee ledger.',
        5,
      ));
    }
    if (data.unassignedTeachers > 0) {
      insights.add((
        '${data.unassignedTeachers} active teacher(s) have no classroom assignment.',
        2,
      ));
    }
    if (insights.isEmpty) {
      return [
        const Text(
          'No capacity, teacher-assignment or outstanding-fee flags in the current records.',
        ),
      ];
    }
    return [
      for (final insight in insights)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(insight.$1, style: AdminTextStyles.body()),
              if (onNavigate != null)
                TextButton(
                  onPressed: () => onNavigate!(insight.$2),
                  child: const Text('Review records'),
                ),
            ],
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1200),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            color: SmartNestPalette.active.lavenderTint,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          preview
                              ? 'SmartNest • Report Preview'
                              : 'Nursery Reports',
                          style: AdminTextStyles.screenTitle(),
                        ),
                      ),
                      const Icon(
                        Icons.insights_rounded,
                        size: 42,
                        color: AppColors.lavenderDark,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(data.nursery.name, style: AdminTextStyles.cardTitle()),
                  Text(
                    'Insights for a brighter nursery!',
                    style: AdminTextStyles.body(),
                  ),
                  const SizedBox(height: 10),
                  Text(periodLabel, style: AdminTextStyles.dataLabel()),
                  Text(
                    'Generated ${DateFormat('d MMM yyyy, h:mm a').format(data.generatedAt)} • Fictional demonstration data',
                    style: AdminTextStyles.caption(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (controls != null) controls!,
          const SizedBox(height: 20),
          _metrics(context),
          const SizedBox(height: 20),
          if (data.integrityNotes.isNotEmpty)
            _section(
              'Record consistency',
              'Review these current data issues.',
              [for (final note in data.integrityNotes) Text(note)],
            ),
          _section(
            'Student Enrollment Report',
            'Current status snapshot. New enrollments use enrollment dates within $periodLabel.',
            [
              _row('Active students', '${data.activeStudents}'),
              _row('Pending students', '${data.pendingStudents}'),
              _row('Archived / inactive students', '${data.inactiveStudents}'),
              _row('Newly enrolled in period', '${data.newStudents.length}'),
              if (data.newStudents.isEmpty)
                _empty(
                  'No retained student enrollment dates fall in this period.',
                ),
              if (data.newStudents.isNotEmpty)
                ExpansionTile(
                  title: const Text('New enrollment records'),
                  children: [
                    for (final student in data.newStudents)
                      _row(
                        student.fullName,
                        '${student.studentDisplayId} • ${date(student.enrollmentDate)}',
                      ),
                  ],
                ),
              const SizedBox(height: 12),
              Text(
                'Active enrollment by classroom',
                style: AdminTextStyles.cardTitle(),
              ),
              for (final room in data.classrooms)
                _bar(
                  room.name,
                  data.enrolled(room.id),
                  data.activeStudents,
                  AppColors.skyBlueDark,
                ),
              _row(
                'Active students without a classroom',
                '${data.students.where((s) => s.status == StudentEnrollmentStatus.active && s.classroomId.isEmpty).length}',
              ),
              const SizedBox(height: 12),
              Text(
                'Recorded enrollment distribution over time',
                style: AdminTextStyles.cardTitle(),
              ),
              ..._enrollmentTrend(),
              const SizedBox(height: 8),
              const Text(
                'Enrollment dates describe retained records. Historical classroom occupancy and status changes are not reconstructed.',
              ),
            ],
            destination: 1,
          ),
          _section(
            'Classroom Utilization & Comparison',
            'Current snapshot • Active enrolled students / capacity. Archived rooms are shown separately by status.',
            [
              if (data.classrooms.isEmpty)
                _empty('No classrooms have been created.'),
              for (final room in data.classrooms)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${room.emoji} ${room.name}',
                        style: AdminTextStyles.cardTitle(),
                      ),
                      _row('Status', room.status.label),
                      _row(
                        'Students / capacity',
                        '${data.enrolled(room.id)} / ${data.capacity(room)}',
                      ),
                      _row('Available places', '${data.available(room)}'),
                      _row(
                        'Assigned active teachers',
                        data.teachersFor(room.id).isEmpty
                            ? 'None'
                            : data
                                  .teachersFor(room.id)
                                  .map((t) => t.fullName)
                                  .join(', '),
                      ),
                      _bar(
                        'Utilization',
                        data.enrolled(room.id),
                        data.capacity(room),
                        data.utilization(room) >= .85
                            ? AppColors.yellowDark
                            : AppColors.mintGreenDark,
                      ),
                      if (room.capacity <= 0)
                        const Text(
                          'Capacity unavailable; utilization cannot be calculated.',
                        ),
                      if (data.utilization(room) >= .85)
                        Text(
                          data.utilization(room) >= 1
                              ? 'At or above capacity — review placement.'
                              : 'Near capacity — review available places.',
                          style: AdminTextStyles.bodyMedium(
                            color: AppColors.yellowDark,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
            destination: 3,
          ),
          _section(
            'Staff Overview Report',
            'Current employment and assignment snapshot. Ratios are descriptive and do not certify regulatory compliance.',
            [
              _row('Active staff', '${data.activeStaff.length}'),
              _row('Active teachers', '${data.teachers}'),
              _row('Active assistants', '${data.assistants}'),
              _row(
                'Active staff assigned to classrooms',
                '${data.assignedStaff}',
              ),
              _row('Unassigned active teachers', '${data.unassignedTeachers}'),
              if (data.activeStaff.isEmpty) _empty('No active staff records.'),
              for (final role in StaffJobRole.values)
                if (data.activeStaff.any((s) => s.jobRole == role))
                  _bar(
                    role.label,
                    data.activeStaff.where((s) => s.jobRole == role).length,
                    data.activeStaff.length,
                    AppColors.lavenderDark,
                  ),
            ],
            destination: 2,
          ),
          _section(
            'Financial Report',
            'Billing totals include whole billing months overlapping the selection. Collections use transaction dates. Balances and void status are current.',
            [
              _row('Invoiced (selected billing months)', money(data.invoiced)),
              _row(
                'Collected (payment dates in period)',
                money(data.collected),
              ),
              _row(
                'Received against selected invoices (all dates)',
                money(data.cohortCollected),
              ),
              _row('Outstanding balance today', money(data.outstanding)),
              _row('Overdue balance today', money(data.overdue)),
              _row(
                'Collection percentage of selected invoices',
                data.invoiced == 0
                    ? 'No invoices'
                    : '${(data.collectionRate * 100).toStringAsFixed(1)}%',
              ),
              TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 400),
                tween: Tween(
                  begin: 0,
                  end: data.collectionRate.clamp(0.0, 1.0),
                ),
                builder: (_, value, _) => LinearProgressIndicator(
                  value: value,
                  minHeight: 10,
                  color: AppColors.mintGreenDark,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: 12),
              _row('Voided invoices retained', '${data.voidedCount}'),
              const Text(
                'Voiding cancels the remaining charge and retains received money and payment history. No refund or transaction reversal workflow is modeled.',
              ),
              if (data.invoices.isEmpty && data.receipts.isEmpty)
                _empty('No invoices or recorded payments match this period.'),
              if (data.invoices.isNotEmpty)
                ExpansionTile(
                  title: const Text('Supporting invoice records'),
                  children: [
                    for (final fee in data.invoices)
                      _row(
                        '${fee.invoiceNumber} • ${fee.studentName}',
                        '${money(fee.isVoided ? fee.paidAmount : fee.amount)} • ${fee.statusLabel}',
                      ),
                  ],
                ),
              for (final type in AdminFeeType.values)
                if (data.invoices.any((f) => f.feeType == type))
                  _row(
                    type.label,
                    money(
                      data.invoices
                          .where((f) => f.feeType == type)
                          .fold(
                            0.0,
                            (sum, f) =>
                                sum + (f.isVoided ? f.paidAmount : f.amount),
                          ),
                    ),
                  ),
              for (final method
                  in data.receipts.map((t) => t.paymentMethod).toSet())
                _row(
                  method,
                  money(
                    data.receipts
                        .where((t) => t.paymentMethod == method)
                        .fold(0.0, (sum, t) => sum + t.amount),
                  ),
                ),
            ],
            destination: 5,
          ),
          _section(
            'Recent Administrative Activity',
            'Actions actually recorded in memory within $periodLabel. Activity resets with the demonstration session.',
            [
              if (data.recentActivity.isEmpty)
                _empty('No recorded administrative actions in this period.'),
              for (final activity in data.recentActivity.take(20))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activity.action,
                        style: AdminTextStyles.bodyMedium(),
                      ),
                      Text(
                        '${activity.targetType} • ${activity.targetName}',
                        style: AdminTextStyles.body(),
                      ),
                      Text(
                        '${date(activity.timestamp)} • ${activity.formattedTime}',
                        style: AdminTextStyles.caption(),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          _section(
            'SmartNest AI Administrative Insights',
            'Simulated • Deterministic suggestions from current records, independent of the reporting period. No external AI or verified predictions.',
            _insights(),
          ),
          if (preview)
            Text(
              'SmartNest • Generated ${date(data.generatedAt)} • Demonstration report snapshot',
              textAlign: TextAlign.center,
              style: AdminTextStyles.caption(),
            ),
          const SizedBox(height: 24),
        ],
      ),
    ),
  );
}
