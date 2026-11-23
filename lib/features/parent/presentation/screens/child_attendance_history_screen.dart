import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/widgets/parent_page_scroll_view.dart';

import 'package:intl/intl.dart';

import '../../data/parent_module_environment.dart';
import '../session/parent_live_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/dashboard_states.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../data/history/firestore_parent_history_gateway.dart';
import '../../data/history/parent_history_codec.dart';
import '../../data/history/parent_history_controller.dart';
import '../../data/history/parent_history_snapshot.dart';
import '../../data/repositories/firebase_parent_repository.dart';
import '../../data/sources/firebase_parent_auth_session.dart';
import '../session/parent_child_scope.dart';
import '../session/parent_child_selection.dart';
import '../session/parent_child_view_sync.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../../data/models/child_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';
import '../../../../core/widgets/dashboard_footer.dart';
import '../../../../core/widgets/smartnest_dashboard_app_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/data/models/user_role.dart';

class ChildAttendanceHistoryScreen extends StatefulWidget {
  final bool showAppBarBackButton;
  final ParentHistoryController? history;

  const ChildAttendanceHistoryScreen({
    super.key,
    this.showAppBarBackButton = true,
    this.history,
  });

  @override
  State<ChildAttendanceHistoryScreen> createState() =>
      _ChildAttendanceHistoryScreenState();
}

class _ChildAttendanceHistoryScreenState
    extends State<ChildAttendanceHistoryScreen>
    with SingleTickerProviderStateMixin, ParentChildViewSync {
  late DateTime _selectedMonth;
  late DateTime _selectedDate;
  String _selectedFilter = 'All'; // 'All', 'Present', 'Absent', 'Late'

  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  ParentHistoryController? _ownedHistory;

  ParentHistoryController? get _history => widget.history ?? _ownedHistory;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOut,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _ownedHistory?.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindHistory();
  }

  @override
  void onParentChildChanged() {
    _bindHistory();
    super.onParentChildChanged();
  }

  void _bindHistory() {
    if (!mounted) return;
    final subject =
        ParentChildScope.readOf(context)?.dashboardSubject ??
        ParentChildSessionBinding.attached?.dashboardSubject;
    final range = parentHistoryMonthWindow(_selectedMonth);
    final injected = widget.history;
    if (injected != null) {
      injected.watchAttendance(subject, range);
      return;
    }
    if (!ParentModuleEnvironment.instance.attachFirestore) return;
    final repository =
        ParentChildScope.readOf(context) ?? ParentChildSessionBinding.attached;
    if (repository is! FirebaseParentRepository) return;
    _ownedHistory ??= ParentHistoryController(
      gateway: FirestoreParentHistoryGateway(),
      authSession: FirebaseParentAuthSession(),
    );
    _ownedHistory!.watchAttendance(repository.dashboardSubject, range);
  }

  void _onMonthChanged(DateTime newMonth) {
    setState(() {
      _selectedMonth = DateTime(newMonth.year, newMonth.month, 1);
      // If selected date isn't in new month, default to 1st of month
      if (_selectedDate.year != newMonth.year ||
          _selectedDate.month != newMonth.month) {
        _selectedDate = DateTime(newMonth.year, newMonth.month, 1);
      }
    });
    _bindHistory();
    _animController.reset();
    _animController.forward();
  }

  void _onDateSelected(DateTime date) {
    setState(() {
      _selectedDate = date;
    });
  }

  void _onFilterChanged(String filter) {
    setState(() {
      _selectedFilter = filter;
    });
    _animController.reset();
    _animController.forward();
  }

  void _openChildSwitcher(BuildContext context) {
    ParentChildSelection.openSwitcher(
      context,
      onChanged: () => setState(() {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final history = _history;
    if (history == null) return _buildReady(context, null);
    return AnimatedBuilder(
      animation: history,
      builder: (context, _) => _buildLive(context, history.snapshot),
    );
  }

  Widget _buildLive(BuildContext context, ParentHistorySnapshot snapshot) {
    if (snapshot.isLoading) {
      return Scaffold(
        backgroundColor: context.palette.background,
        body: AppLoadingIndicator(
          key: Key('parent_attendance_loading'),
          message: 'Loading attendance',
        ),
      );
    }
    if (snapshot.isPermissionDenied) {
      return Scaffold(
        backgroundColor: context.palette.background,
        body: AppErrorState(
          key: const Key('parent_attendance_denied'),
          title: 'Attendance unavailable',
          message: snapshot.message,
        ),
      );
    }
    if (snapshot.isFailure) {
      return Scaffold(
        backgroundColor: context.palette.background,
        body: AppErrorState(
          key: const Key('parent_attendance_failure'),
          title: 'Attendance unavailable',
          message: snapshot.message,
          onRetry: _bindHistory,
        ),
      );
    }
    return _buildReady(context, snapshot);
  }

  Widget _buildReady(BuildContext context, ParentHistorySnapshot? live) {
    final demo = ParentModuleEnvironment.instance.demoCatalog;
    if (live == null && demo == null) {
      return const ParentLiveDisconnected(
        gateKey: 'parent_attendance_disconnected',
        title: 'Attendance is not connected',
      );
    }
    final child = ParentChildSelection.childOf(context);
    final monthRecords = live == null
        ? demo!.getAttendanceForMonth(_selectedMonth, child.id)
        : parentAttendanceForMonth(live.attendance, _selectedMonth);
    final monthlyStats = live == null
        ? demo!.getMonthlyStats(_selectedMonth, child.id)
        : _liveStats(live.attendance);
    AttendanceRecord? selectedRecord;
    for (final record in monthRecords) {
      if (record.date.year == _selectedDate.year &&
          record.date.month == _selectedDate.month &&
          record.date.day == _selectedDate.day) {
        selectedRecord = record;
        break;
      }
    }
    final filteredRecords = filterParentAttendance(
      monthRecords,
      _selectedFilter,
    );
    final unmarked = live == null
        ? 0
        : parentAttendanceTotals(monthRecords).unmarked;

    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: widget.showAppBarBackButton
          ? SmartNestDashboardAppBar(
              role: UserRole.parent,
              title: l10n?.attendanceTitle ?? 'Child Attendance',
              showLogout: false,
            )
          : null,
      bottomNavigationBar: widget.showAppBarBackButton
          ? const DashboardFooter()
          : null,
      body: SafeArea(
        child: ParentPageScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Illustrated Screen Header
              _buildIllustratedHeader(context, child),

              const SizedBox(height: 18),

              // 2. Attendance Overview (4 Summary Cards)
              _buildAttendanceOverview(monthlyStats),
              if (live != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Unmarked $unmarked',
                    key: const Key('parent_attendance_unmarked'),
                  ),
                ),

              const SizedBox(height: 20),

              // 3. Interactive Monthly Calendar
              _buildMonthlyCalendarSection(child.id, monthRecords),

              const SizedBox(height: 18),

              // 4. Attendance Details Card (for selected date)
              _buildSelectedDateDetailsCard(selectedRecord),

              const SizedBox(height: 20),

              // 6. Attendance Insights Section
              _buildAttendanceInsightsSection(child, monthlyStats),

              const SizedBox(height: 22),

              // 5. Attendance History List with Filter Chips
              _buildAttendanceHistorySection(filteredRecords, child.name),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  MonthlyAttendanceStats _liveStats(List<AttendanceRecord> records) {
    final current = parentAttendanceTotals(
      parentAttendanceForMonth(records, _selectedMonth),
    );
    final previousMonth = DateTime(
      _selectedMonth.year,
      _selectedMonth.month - 1,
      1,
    );
    final previous = parentAttendanceTotals(
      parentAttendanceForMonth(records, previousMonth),
    );
    final previousName = DateFormat('MMMM').format(previousMonth);
    final String comparison;
    if (previous.total == 0) {
      comparison = 'No $previousName records';
    } else {
      final diff = current.attendancePercentage - previous.attendancePercentage;
      if (diff.abs() < 0.5) {
        comparison =
            'Consistent with $previousName (${previous.attendancePercentage.toStringAsFixed(0)}%)';
      } else if (diff > 0) {
        comparison =
            '+${diff.toStringAsFixed(0)}% vs $previousName (${previous.attendancePercentage.toStringAsFixed(0)}%)';
      } else {
        comparison =
            '${diff.toStringAsFixed(0)}% vs $previousName (${previous.attendancePercentage.toStringAsFixed(0)}%)';
      }
    }
    return MonthlyAttendanceStats(
      totalScheduledDays: current.total,
      daysPresent: current.present,
      daysAbsent: current.absent,
      lateArrivals: current.lateArrivals,
      attendancePercentage: current.attendancePercentage,
      comparisonToPreviousMonth: comparison,
      encouragementMessage:
          '${current.present + current.lateArrivals} attended, ${current.absent} absent, ${current.unmarked} unmarked.',
    );
  }

  // ===========================================================================
  // 1. ILLUSTRATED SCREEN HEADER
  // ===========================================================================
  Widget _buildIllustratedHeader(BuildContext context, ChildModel child) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: context.palette.surfaceColors(const [
            Color(0xFFE8F4FD),
            Color(0xFFEFFBEF),
            Color(0xFFFFF9F2),
          ]),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.primarySkyBlue.withValues(alpha: 0.4),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A273449),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Calendar-themed playful illustration doodles
            Positioned.fill(
              child: CustomPaint(painter: _CalendarHeaderDoodlePainter()),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (widget.showAppBarBackButton ||
                          Navigator.canPop(context)) ...[
                        InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: context.palette.card,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: context.palette.border),
                            ),
                            child: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 16,
                              color: context.palette.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Attendance History',
                              style: AppTextStyles.screenTitle(fontSize: 22),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Every school day counts! 📅',
                              style: AppTextStyles.caption(
                                color: context.palette.mint,
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      // Child thumbnail with switch trigger
                      Tooltip(
                        message: 'Switch Child Profile',
                        child: InkWell(
                          onTap: () => _openChildSwitcher(context),
                          borderRadius: BorderRadius.circular(30),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primarySkyBlue,
                                width: 2,
                              ),
                            ),
                            child: ChildAvatar(
                              emoji: child.avatarEmoji,
                              radius: 20,
                              isPresent: true,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Child info pill
                  InkWell(
                    onTap: () => _openChildSwitcher(context),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: context.palette.card.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: context.palette.border.withValues(alpha: 0.8),
                        ),
                      ),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Icon(
                            Icons.school_rounded,
                            size: 15,
                            color: SmartNestPalette.active.accentFor(
                              AppColors.skyBlueDark,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            child.name,
                            style: AppTextStyles.badge(
                              color: context.palette.textPrimary,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '• ${child.className}',
                            style: AppTextStyles.caption(
                              color: context.palette.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.swap_horiz_rounded,
                            size: 14,
                            color: SmartNestPalette.active.accentFor(
                              AppColors.skyBlueDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 2. ATTENDANCE OVERVIEW (4 SUMMARY CARDS)
  // ===========================================================================
  Widget _buildAttendanceOverview(MonthlyAttendanceStats stats) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Attendance Overview', style: AppTextStyles.sectionHeading()),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: context.palette.skyTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                DateFormat('MMMM yyyy').format(_selectedMonth),
                style: AppTextStyles.badge(color: context.palette.sky),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildOverviewMetricCard(
                title: 'Days Present',
                value: stats.daysPresent.toDouble(),
                unit: 'days',
                icon: Icons.check_circle_rounded,
                bgColor: context.palette.surfaceFor(const Color(0xFFE8F5E9)),
                borderColor: const Color(0xFFA5D6A7),
                iconColor: context.palette.accentFor(const Color(0xFF2E7D32)),
                textColor: context.palette.accentFor(const Color(0xFF1B5E20)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildOverviewMetricCard(
                title: 'Days Absent',
                value: stats.daysAbsent.toDouble(),
                unit: 'days',
                icon: Icons.cancel_rounded,
                bgColor: context.palette.surfaceFor(const Color(0xFFFFEBEE)),
                borderColor: SmartNestPalette.active.surfaceFor(
                  const Color(0xFFFFCDD2),
                ),
                iconColor: context.palette.accentFor(const Color(0xFFD32F2F)),
                textColor: context.palette.accentFor(const Color(0xFFB71C1C)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildOverviewMetricCard(
                title: 'Late Arrivals',
                value: stats.lateArrivals.toDouble(),
                unit: 'days',
                icon: Icons.schedule_rounded,
                bgColor: context.palette.surfaceFor(const Color(0xFFFFF3E0)),
                borderColor: SmartNestPalette.active.accentFor(
                  const Color(0xFFFFCC80),
                ),
                iconColor: context.palette.accentFor(const Color(0xFFE65100)),
                textColor: context.palette.accentFor(const Color(0xFFE65100)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildOverviewMetricCard(
                title: 'Attendance Rate',
                value: stats.attendancePercentage,
                unit: '%',
                icon: Icons.verified_rounded,
                bgColor: context.palette.surfaceFor(const Color(0xFFE1F5FE)),
                borderColor: SmartNestPalette.active.accentFor(
                  const Color(0xFF81D4FA),
                ),
                iconColor: context.palette.accentFor(const Color(0xFF0288D1)),
                textColor: context.palette.accentFor(const Color(0xFF01579B)),
                isPercentage: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOverviewMetricCard({
    required String title,
    required double value,
    required String unit,
    required IconData icon,
    required Color bgColor,
    required Color borderColor,
    required Color iconColor,
    required Color textColor,
    bool isPercentage = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: SmartNestPalette.active.surfaceFor(bgColor),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: textColor.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: context.palette.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: borderColor.withValues(alpha: 0.8)),
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
              Text(
                unit == 'days' ? 'Scheduled' : 'Monthly',
                style: AppTextStyles.caption(
                  color: textColor.withValues(alpha: 0.7),
                ).copyWith(fontSize: 10, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: value),
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeOutCubic,
            builder: (context, animatedVal, _) {
              final formattedNumber = isPercentage
                  ? '${animatedVal.toStringAsFixed(0)}%'
                  : '${animatedVal.toInt()}';
              return Text(
                formattedNumber,
                style: AppTextStyles.screenTitle(
                  color: SmartNestPalette.active.accentFor(textColor),
                  fontSize: 22,
                ),
              );
            },
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: AppTextStyles.caption(color: context.palette.textPrimary)
                .copyWith(fontWeight: FontWeight.w600, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3. INTERACTIVE MONTHLY CALENDAR
  // ===========================================================================
  Widget _buildMonthlyCalendarSection(
    String childId,
    List<AttendanceRecord> monthRecords,
  ) {
    final now = DateTime.now();
    final monthTitle = DateFormat('MMMM yyyy').format(_selectedMonth);
    final daysInMonth = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + 1,
      0,
    ).day;
    // Weekday of the 1st day of month (Monday=1, Sunday=7)
    final firstWeekday = DateTime(
      _selectedMonth.year,
      _selectedMonth.month,
      1,
    ).weekday;

    return CustomCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Month navigation bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Previous month
              IconButton(
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: context.palette.textPrimary,
                  size: 26,
                ),
                onPressed: () {
                  _onMonthChanged(
                    DateTime(_selectedMonth.year, _selectedMonth.month - 1, 1),
                  );
                },
                tooltip: 'Previous Month',
              ),
              // Month Heading with cute calendar icon
              Row(
                children: [
                  Icon(
                    Icons.event_note_rounded,
                    color: SmartNestPalette.active.accentFor(
                      AppColors.skyBlueDark,
                    ),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    monthTitle,
                    style: AppTextStyles.cardTitle().copyWith(fontSize: 17),
                  ),
                ],
              ),
              // Next month
              IconButton(
                icon: Icon(
                  Icons.chevron_right_rounded,
                  color: context.palette.textPrimary,
                  size: 26,
                ),
                onPressed: () {
                  _onMonthChanged(
                    DateTime(_selectedMonth.year, _selectedMonth.month + 1, 1),
                  );
                },
                tooltip: 'Next Month',
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Day of week header row (Mon, Tue, Wed, Thu, Fri, Sat, Sun)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: const [
              _CalendarDayNameHeader('Mon'),
              _CalendarDayNameHeader('Tue'),
              _CalendarDayNameHeader('Wed'),
              _CalendarDayNameHeader('Thu'),
              _CalendarDayNameHeader('Fri'),
              _CalendarDayNameHeader('Sat', isWeekend: true),
              _CalendarDayNameHeader('Sun', isWeekend: true),
            ],
          ),

          const SizedBox(height: 10),

          // Monthly Calendar Grid
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) {
              return FadeTransition(opacity: animation, child: child);
            },
            child: _buildCalendarDaysGrid(
              key: ValueKey('${_selectedMonth.year}_${_selectedMonth.month}'),
              firstWeekday: firstWeekday,
              daysInMonth: daysInMonth,
              now: now,
              monthRecords: monthRecords,
            ),
          ),

          const SizedBox(height: 16),
          Divider(height: 1, color: context.palette.border),
          const SizedBox(height: 14),

          // Calendar Legend (Both Icons and Colors)
          _buildCalendarLegend(),
        ],
      ),
    );
  }

  Widget _buildCalendarDaysGrid({
    required Key key,
    required int firstWeekday,
    required int daysInMonth,
    required DateTime now,
    required List<AttendanceRecord> monthRecords,
  }) {
    // Total cells in grid = (firstWeekday - 1) offset + daysInMonth
    final offset = firstWeekday - 1; // 0 for Monday, 6 for Sunday
    final totalCells = offset + daysInMonth;
    final rowCount = (totalCells / 7).ceil();

    return Column(
      key: key,
      children: List.generate(rowCount, (rowIndex) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(7, (colIndex) {
              final cellIndex = rowIndex * 7 + colIndex;
              final dayNumber = cellIndex - offset + 1;

              if (dayNumber < 1 || dayNumber > daysInMonth) {
                // Empty slot before month starts or after month ends
                return const SizedBox(width: 38, height: 46);
              }

              final cellDate = DateTime(
                _selectedMonth.year,
                _selectedMonth.month,
                dayNumber,
              );

              final isToday =
                  cellDate.year == now.year &&
                  cellDate.month == now.month &&
                  cellDate.day == now.day;

              final isSelected =
                  cellDate.year == _selectedDate.year &&
                  cellDate.month == _selectedDate.month &&
                  cellDate.day == _selectedDate.day;

              final isWeekend =
                  cellDate.weekday == DateTime.saturday ||
                  cellDate.weekday == DateTime.sunday;

              // Find record if any
              final record = monthRecords.cast<AttendanceRecord?>().firstWhere(
                (r) =>
                    r?.date.year == cellDate.year &&
                    r?.date.month == cellDate.month &&
                    r?.date.day == cellDate.day,
                orElse: () => null,
              );

              return _buildCalendarDayCell(
                cellDate: cellDate,
                dayNumber: dayNumber,
                isToday: isToday,
                isSelected: isSelected,
                isWeekend: isWeekend,
                record: record,
              );
            }),
          ),
        );
      }),
    );
  }

  Widget _buildCalendarDayCell({
    required DateTime cellDate,
    required int dayNumber,
    required bool isToday,
    required bool isSelected,
    required bool isWeekend,
    required AttendanceRecord? record,
  }) {
    // Determine cell styling
    Color bgColor = Colors.transparent;
    Color textColor = isWeekend
        ? context.palette.textSecondary
        : context.palette.textPrimary;
    Color indicatorColor = Colors.transparent;
    IconData? indicatorIcon;

    if (record != null) {
      switch (record.status) {
        case AttendanceStatus.present:
          bgColor = context.palette.surfaceFor(const Color(0xFFE8F5E9));
          textColor = context.palette.accentFor(const Color(0xFF1B5E20));
          indicatorColor = context.palette.accentFor(const Color(0xFF2E7D32));
          indicatorIcon = Icons.check_circle_rounded;
          break;
        case AttendanceStatus.absent:
          bgColor = context.palette.surfaceFor(const Color(0xFFFFEBEE));
          textColor = context.palette.accentFor(const Color(0xFFB71C1C));
          indicatorColor = context.palette.accentFor(const Color(0xFFD32F2F));
          indicatorIcon = Icons.cancel_rounded;
          break;
        case AttendanceStatus.lateArrival:
          bgColor = context.palette.surfaceFor(const Color(0xFFFFF3E0));
          textColor = context.palette.accentFor(const Color(0xFFE65100));
          indicatorColor = context.palette.accentFor(const Color(0xFFE65100));
          indicatorIcon = Icons.schedule_rounded;
          break;
        case AttendanceStatus.excused:
          bgColor = context.palette.surfaceFor(const Color(0xFFE1F5FE));
          textColor = context.palette.accentFor(const Color(0xFF01579B));
          indicatorColor = context.palette.accentFor(const Color(0xFF0288D1));
          indicatorIcon = Icons.info_rounded;
          break;
        case AttendanceStatus.unmarked:
          bgColor = context.palette.surfaceFor(const Color(0xFFF1F5F9));
          textColor = context.palette.accentFor(const Color(0xFF64748B));
          indicatorColor = context.palette.accentFor(const Color(0xFF94A3B8));
          indicatorIcon = Icons.help_outline_rounded;
          break;
      }
    } else if (isWeekend) {
      bgColor = context.palette.surfaceFor(const Color(0xFFF7F7F7));
    }

    return InkWell(
      onTap: () => _onDateSelected(cellDate),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 38,
        height: 48,
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primarySkyBlue.withValues(alpha: 0.25)
              : bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? AppColors.skyBlueDark
                : (isToday ? AppColors.accentPeach : Colors.transparent),
            width: isSelected ? 2 : (isToday ? 1.5 : 0),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.skyBlueDark.withValues(alpha: 0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$dayNumber',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: isSelected || isToday
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: isSelected ? AppColors.skyBlueDark : textColor,
              ),
            ),
            const SizedBox(height: 2),
            if (indicatorIcon != null)
              Icon(indicatorIcon, size: 11, color: indicatorColor)
            else if (isToday)
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: SmartNestPalette.active.accentFor(AppColors.peachDark),
                  shape: BoxShape.circle,
                ),
              )
            else
              const SizedBox(height: 11),
          ],
        ),
      ),
    );
  }

  // Legend including both icons and colors
  Widget _buildCalendarLegend() {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        _LegendItem(
          label: 'Present',
          color: SmartNestPalette.active.accentFor(Color(0xFF2E7D32)),
          bgColor: SmartNestPalette.active.surfaceFor(Color(0xFFE8F5E9)),
          icon: Icons.check_circle_rounded,
        ),
        _LegendItem(
          label: 'Late',
          color: SmartNestPalette.active.accentFor(Color(0xFFE65100)),
          bgColor: SmartNestPalette.active.surfaceFor(Color(0xFFFFF3E0)),
          icon: Icons.schedule_rounded,
        ),
        _LegendItem(
          label: 'Absent',
          color: SmartNestPalette.active.accentFor(Color(0xFFD32F2F)),
          bgColor: SmartNestPalette.active.surfaceFor(Color(0xFFFFEBEE)),
          icon: Icons.cancel_rounded,
        ),
        _LegendItem(
          label: 'No School / Weekend',
          color: context.palette.textSecondary,
          bgColor: SmartNestPalette.active.surfaceFor(Color(0xFFEEEEEE)),
          icon: Icons.weekend_rounded,
        ),
      ],
    );
  }

  // ===========================================================================
  // 4. ATTENDANCE DETAILS CARD (FOR SELECTED DATE)
  // ===========================================================================
  Widget _buildSelectedDateDetailsCard(AttendanceRecord? record) {
    final formattedDate = DateFormat('EEEE, MMMM d, yyyy')
        .format(_selectedDate);
    final isWeekend =
        _selectedDate.weekday == DateTime.saturday ||
        _selectedDate.weekday == DateTime.sunday;

    return CustomCard(
      padding: const EdgeInsets.all(18),
      borderColor: record?.statusBorderColor ?? context.palette.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header of detail card
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: record != null
                          ? SmartNestPalette.active.surfaceFor(
                              record.statusBgColor,
                            )
                          : SmartNestPalette.active.surfaceFor(
                              const Color(0xFFF0F0F0),
                            ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      record != null
                          ? record.statusIcon
                          : Icons.calendar_today_rounded,
                      size: 18,
                      color: record != null
                          ? SmartNestPalette.active.accentFor(
                              record.statusColor,
                            )
                          : context.palette.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Date Attendance Details',
                        style: AppTextStyles.cardTitle().copyWith(fontSize: 16),
                      ),
                      Text(
                        formattedDate,
                        style: AppTextStyles.caption().copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              StatusPill(
                label: record != null
                    ? record.statusLabel
                    : (isWeekend ? 'Weekend' : 'No School'),
                backgroundColor: record != null
                    ? SmartNestPalette.active.surfaceFor(record.statusBgColor)
                    : SmartNestPalette.active.surfaceFor(
                        const Color(0xFFF0F0F0),
                      ),
                textColor: record != null
                    ? SmartNestPalette.active.accentFor(record.statusColor)
                    : context.palette.textSecondary,
              ),
            ],
          ),

          const SizedBox(height: 14),
          Divider(height: 1, color: context.palette.border),
          const SizedBox(height: 14),

          if (record != null) ...[
            // Status details grid
            Row(
              children: [
                Expanded(
                  child: _buildDetailField(
                    label: 'Check-In Time',
                    value: record.checkInTime ?? 'Not checked in',
                    icon: Icons.login_rounded,
                    iconColor: SmartNestPalette.active.accentFor(
                      record.statusColor,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildDetailField(
                    label: 'Check-Out Time',
                    value:
                        record.checkOutTime ??
                        (record.status == AttendanceStatus.absent
                            ? 'N/A'
                            : 'Pending (Active day)'),
                    icon: Icons.logout_rounded,
                    iconColor: SmartNestPalette.active.accentFor(
                      AppColors.skyBlueDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildDetailField(
                    label: 'Morning Temperature',
                    value: record.morningTemperatureCelsius != null
                        ? '${record.morningTemperatureCelsius}°C (Normal)'
                        : 'Not logged',
                    icon: Icons.thermostat_rounded,
                    iconColor: SmartNestPalette.active.accentFor(
                      AppColors.peachDark,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildDetailField(
                    label: 'Checked In By',
                    value:
                        record.checkedInBy ??
                        (record.status == AttendanceStatus.absent
                            ? 'Parent Excused'
                            : 'Preschool Staff'),
                    icon: Icons.how_to_reg_rounded,
                    iconColor: SmartNestPalette.active.accentFor(
                      AppColors.mintGreenDark,
                    ),
                  ),
                ),
              ],
            ),

            // Teacher Remarks or Notes
            if (record.remarks != null && record.remarks!.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildNoteCard(
                title: 'Teacher Remarks',
                content: record.remarks!,
                icon: Icons.comment_rounded,
                bgColor: context.palette.mintTint.withValues(alpha: 0.5),
                textColor: context.palette.textPrimary,
              ),
            ],

            // Absence Reason
            if (record.absenceReason != null &&
                record.absenceReason!.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildNoteCard(
                title: 'Absence Reason',
                content: record.absenceReason!,
                icon: Icons.medical_services_rounded,
                bgColor: context.palette.surfaceFor(const Color(0xFFFFEBEE)),
                textColor: context.palette.accentFor(const Color(0xFFB71C1C)),
              ),
            ],

            // Teacher Note
            if (record.teacherNote != null &&
                record.teacherNote!.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildNoteCard(
                title: 'Teacher Communication Note',
                content: record.teacherNote!,
                icon: Icons.mark_chat_unread_rounded,
                bgColor: context.palette.skyTint.withValues(alpha: 0.6),
                textColor: context.palette.textPrimary,
              ),
            ],
          ] else ...[
            // Empty / No school state for selected date
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              decoration: BoxDecoration(
                color: context.palette.surfaceFor(const Color(0xFFFAFAFA)),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.palette.border),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: context.palette.yellowTint,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.celebration_rounded,
                      size: 22,
                      color: SmartNestPalette.active.accentFor(
                        AppColors.yellowDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isWeekend
                              ? 'Nursery Weekend Break'
                              : 'Scheduled Recess / Holiday',
                          style: AppTextStyles.cardTitle().copyWith(
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isWeekend
                              ? 'Preschool is closed on Saturdays and Sundays. Enjoy family time!'
                              : 'No nursery sessions were scheduled or recorded for this weekday.',
                          style: AppTextStyles.caption(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailField({
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: iconColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTextStyles.caption().copyWith(fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTextStyles.cardTitle().copyWith(fontSize: 13),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildNoteCard({
    required String title,
    required String content,
    required IconData icon,
    required Color bgColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: SmartNestPalette.active.surfaceFor(bgColor),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: textColor),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.caption(color: textColor)
                      .copyWith(fontWeight: FontWeight.w700, fontSize: 11),
                ),
                const SizedBox(height: 2),
                Text(
                  content,
                  style: AppTextStyles.caption(color: textColor)
                      .copyWith(fontSize: 12, height: 1.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 6. ATTENDANCE INSIGHTS SECTION
  // ===========================================================================
  Widget _buildAttendanceInsightsSection(
    ChildModel child,
    MonthlyAttendanceStats stats,
  ) {
    return CustomCard(
      padding: const EdgeInsets.all(18),
      gradient: LinearGradient(
        colors: context.palette.surfaceColors(const [
          Color(0xFFF3E5F5), // Lavender soft
          Color(0xFFE8F4FD), // Sky blue soft
        ]),
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: context.palette.card,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 16,
                      color: SmartNestPalette.active.accentFor(
                        AppColors.lavenderDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Attendance Insights',
                    style: AppTextStyles.cardTitle().copyWith(fontSize: 16),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: context.palette.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.palette.border),
                  ),
                  child: Text(
                    stats.comparisonToPreviousMonth,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.badge(color: context.palette.lavender),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              // Circular Progress Ring
              SizedBox(
                width: 76,
                height: 76,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: 0,
                        end: stats.attendancePercentage / 100.0,
                      ),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (context, progressVal, _) {
                        return CircularProgressIndicator(
                          value: progressVal,
                          strokeWidth: 8,
                          backgroundColor: context.palette.card,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.mintGreenDark,
                          ),
                          strokeCap: StrokeCap.round,
                        );
                      },
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${stats.attendancePercentage.toStringAsFixed(0)}%',
                          style: AppTextStyles.screenTitle(
                            color: context.palette.mint,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          'Rate',
                          style: AppTextStyles.caption().copyWith(fontSize: 9),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 18),
              // Positive Encouragement Message & Progress Description
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly Attendance Progress',
                      style: AppTextStyles.cardTitle().copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      stats.encouragementMessage,
                      style: AppTextStyles.caption(
                        color: context.palette.textPrimary,
                      ).copyWith(height: 1.35, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Verified nursery policy badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: context.palette.card.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.verified_user_rounded,
                  size: 14,
                  color: SmartNestPalette.active.accentFor(
                    AppColors.skyBlueDark,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Numerical statistics reflect confirmed preschool check-in scans.',
                    style: AppTextStyles.caption(
                      color: context.palette.textSecondary,
                    ).copyWith(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 5. ATTENDANCE HISTORY LIST & FILTERS
  // ===========================================================================
  Widget _buildAttendanceHistorySection(
    List<AttendanceRecord> records,
    String childName,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Monthly Records List', style: AppTextStyles.sectionHeading()),
            Text(
              '${records.length} logs',
              style: AppTextStyles.caption().copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Filter Chips (All, Present, Absent, Late)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChip('All'),
              const SizedBox(width: 8),
              _buildFilterChip('Present'),
              const SizedBox(width: 8),
              _buildFilterChip('Absent'),
              const SizedBox(width: 8),
              _buildFilterChip('Late'),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Chronological List of Records
        FadeTransition(
          opacity: _fadeAnimation,
          child: records.isEmpty
              ? _buildEmptyState()
              : Column(
                  children: records.map((record) {
                    final dateStr = DateFormat('EEE, MMM d')
                        .format(record.date);
                    final isSelected =
                        record.date.year == _selectedDate.year &&
                        record.date.month == _selectedDate.month &&
                        record.date.day == _selectedDate.day;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        onTap: () => _onDateSelected(record.date),
                        borderRadius: BorderRadius.circular(20),
                        child: CustomCard(
                          padding: const EdgeInsets.all(14),
                          borderColor: isSelected
                              ? AppColors.skyBlueDark
                              : context.palette.border,
                          child: Row(
                            children: [
                              // Status icon circle
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: SmartNestPalette.active.surfaceFor(
                                    record.statusBgColor,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  record.statusIcon,
                                  color: SmartNestPalette.active.accentFor(
                                    record.statusColor,
                                  ),
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              // Date, arrival time and departure
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          dateStr,
                                          style: AppTextStyles.cardTitle()
                                              .copyWith(fontSize: 14),
                                        ),
                                        if (isSelected) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: context.palette.skyTint,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              'Selected',
                                              style:
                                                  AppTextStyles.caption(
                                                    color: SmartNestPalette
                                                        .active
                                                        .accentFor(
                                                          AppColors.skyBlueDark,
                                                        ),
                                                  ).copyWith(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      record.status == AttendanceStatus.absent
                                          ? (record.absenceReason ??
                                                'Excused Absence')
                                          : 'In: ${record.checkInTime ?? "--"} • Out: ${record.checkOutTime ?? "Pending"}',
                                      style: AppTextStyles.caption(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (record.remarks != null &&
                                        record.status !=
                                            AttendanceStatus.absent) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        record.remarks!,
                                        style: AppTextStyles.caption(
                                          color: context.palette.textSecondary,
                                        ).copyWith(fontSize: 11),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              // Status Pill
                              StatusPill(
                                label: record.statusLabel,
                                backgroundColor: SmartNestPalette.active
                                    .surfaceFor(record.statusBgColor),
                                textColor: SmartNestPalette.active.accentFor(
                                  record.statusColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return InkWell(
      key: ValueKey('filter_chip_$label'),
      onTap: () => _onFilterChanged(label),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.skyBlueDark : context.palette.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.skyBlueDark : context.palette.border,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.skyBlueDark.withValues(alpha: 0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? Colors.white : context.palette.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.palette.mintTint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_circle_outline_rounded,
              size: 32,
              color: SmartNestPalette.active.accentFor(AppColors.mintGreenDark),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'No $_selectedFilter Records Found',
            style: AppTextStyles.cardTitle().copyWith(fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            'There are no attendance records matching this filter for ${DateFormat('MMMM yyyy').format(_selectedMonth)}.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption(),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// CALENDAR HELPER WIDGETS & PAINTERS
// =============================================================================
class _CalendarDayNameHeader extends StatelessWidget {
  final String name;
  final bool isWeekend;

  const _CalendarDayNameHeader(this.name, {this.isWeekend = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 38,
      child: Center(
        child: Text(
          name,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isWeekend
                ? context.palette.textSecondary
                : context.palette.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final String label;
  final Color color;
  final Color bgColor;
  final IconData icon;

  const _LegendItem({
    required this.label,
    required this.color,
    required this.bgColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: SmartNestPalette.active.surfaceFor(bgColor),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 12, color: color),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTextStyles.caption().copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// Doodles for calendar header: miniature calendars, clouds, pencil, stars
class _CalendarHeaderDoodlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF64B5F6).withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final fillPaint = Paint()
      ..color = const Color(0xFFFFD54F).withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;

    // Mini cute cloud at top right
    final path = Path();
    path.moveTo(size.width - 70, 20);
    path.cubicTo(size.width - 75, 10, size.width - 50, 8, size.width - 45, 18);
    path.cubicTo(size.width - 40, 10, size.width - 25, 12, size.width - 25, 22);
    path.close();
    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, paint);

    // Decorative star
    _drawStar(canvas, Offset(size.width - 100, 36), 6, fillPaint);

    // Mini circle doodle at bottom right
    canvas.drawCircle(
      Offset(size.width - 40, size.height - 24),
      14,
      paint..color = const Color(0xFF81C784).withValues(alpha: 0.15),
    );
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (int i = 0; i < 5; i++) {
      final double angle = (i * 4 * math.pi) / 5 - math.pi / 2;
      final double x = center.dx + radius * math.cos(angle);
      final double y = center.dy + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
