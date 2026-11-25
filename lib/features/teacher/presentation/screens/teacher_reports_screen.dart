import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/teacher_monthly_report_model.dart';
import '../../data/firebase_daily_activity_repository.dart';
import '../../data/firebase_teacher_monthly_reports.dart';
import '../../data/teacher_live_mode.dart';
import 'teacher_lesson_plans_screen.dart';
import 'teacher_observations_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Complete Teacher Monthly Classroom Report Screen.
/// Provides a comprehensive overview of classroom attendance, learning activities,
/// lesson completion, child observations, and teacher reflections for a selected month.
class TeacherReportsScreen extends StatefulWidget {
  final bool showAppBarBackButton;
  final bool showAppBar;
  final TeacherMonthlyReports? liveReports;
  final VoidCallback? onBack;

  const TeacherReportsScreen({
    super.key,
    this.showAppBarBackButton = false,
    this.showAppBar = true,
    this.liveReports,
    this.onBack,
  });

  @override
  State<TeacherReportsScreen> createState() => _TeacherReportsScreenState();
}

class _TeacherReportsScreenState extends State<TeacherReportsScreen> {
  MockTeacherRepository get repo => MockTeacherRepository.instance;
  late final bool _demo;
  TeacherMonthlyReportModel? _liveReport;
  bool _loadFailed = false;
  int _request = 0;
  StreamSubscription<TeacherMonthlyReportModel>? _reportSubscription;
  DateTime get _now =>
      _demo ? DateTime.now() : dailyActivityWallTime(DateTime.now());

  int _excused(ReportAttendanceAnalytics stats) =>
      stats.totalRecords -
      stats.presentCount -
      stats.lateCount -
      stats.absentCount -
      stats.unmarkedCount;

  String _attendanceRate(ReportAttendanceAnalytics stats) =>
      !_demo && stats.presentCount + stats.lateCount + stats.absentCount == 0
      ? '—'
      : '${stats.attendanceRate}%';

  late int _selectedYear;
  late int _selectedMonth;

  @override
  void initState() {
    super.initState();
    _demo = widget.liveReports == null && !useLiveTeacherData();
    final now = _now;
    _selectedYear = now.year;
    _selectedMonth = now.month;
    if (_demo) {
      repo.addListener(_onRepoChanged);
    } else {
      _loadReport();
    }
  }

  @override
  void dispose() {
    unawaited(_reportSubscription?.cancel());
    if (_demo) repo.removeListener(_onRepoChanged);
    super.dispose();
  }

  void _onRepoChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadReport() async {
    final live = widget.liveReports;
    if (live == null) return;
    final request = ++_request;
    unawaited(_reportSubscription?.cancel());
    setState(() {
      _liveReport = null;
      _loadFailed = false;
    });
    final month = TeacherReportMonth(_selectedYear, _selectedMonth);
    final stream = live is TeacherMonthlyReportsWatchSource
        ? (live as TeacherMonthlyReportsWatchSource).watch(month)
        : live.load(month).asStream();
    _reportSubscription = stream.listen((report) {
      if (mounted && request == _request) {
        setState(() {
          _liveReport = report;
          _loadFailed = false;
        });
      }
    }, onError: (Object error) {
      if (mounted && request == _request) {
        setState(() {
          _liveReport = null;
          _loadFailed = true;
        });
      }
    });
  }

  void _previousMonth() {
    if (!_demo && _selectedYear == 1970 && _selectedMonth == 1) return;
    setState(() {
      if (_selectedMonth == 1) {
        _selectedMonth = 12;
        _selectedYear--;
      } else {
        _selectedMonth--;
      }
    });
    _loadReport();
  }

  void _nextMonth() {
    if (!_demo && _selectedYear == 9998 && _selectedMonth == 12) return;
    setState(() {
      if (_selectedMonth == 12) {
        _selectedMonth = 1;
        _selectedYear++;
      } else {
        _selectedMonth++;
      }
    });
    _loadReport();
  }

  void _resetToCurrentMonth() {
    final now = _now;
    setState(() {
      _selectedYear = now.year;
      _selectedMonth = now.month;
    });
    _loadReport();
  }

  @override
  Widget build(BuildContext context) {
    final report = _demo
        ? repo.getMonthlyReport(_selectedYear, _selectedMonth)
        : _liveReport;
    final now = _now;
    final isCurrentMonth =
        _selectedYear == now.year && _selectedMonth == now.month;

    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: widget.showAppBar ? AppBar(
        backgroundColor: context.palette.card,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: widget.showAppBarBackButton,
        leading: widget.onBack == null
            ? null
            : BackButton(onPressed: widget.onBack),
        centerTitle: true,
        title: Text(
          'Monthly Classroom Report',
          style: TeacherTextStyles.cardTitle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: context.palette.textPrimary,
          ),
        ),
        actions: [
          if (report != null)
            IconButton(
              icon: const Icon(
                Icons.preview_rounded,
                color: AppColors.skyBlueDark,
              ),
              tooltip: 'Report Preview'.tr(),
              onPressed: () => _openReportPreviewModal(report),
            ),
          if (_demo && report != null)
            IconButton(
              icon: const Icon(Icons.share_rounded, color: AppColors.peachDark),
              tooltip: 'Share Summary',
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Monthly Report for ${report.monthName} prepared for administrative review.',
                      style: TeacherTextStyles.caption(color: Colors.white),
                    ),
                    backgroundColor: AppColors.skyBlueDark,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              },
            ),
          const SizedBox(width: 4),
        ],
      ) : null,
      body: report == null
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (widget.liveReports != null)
                      _buildMonthSelector(isCurrentMonth),
                    Expanded(
                      child: Center(
                        child: widget.liveReports == null
                            ? const Text(
                                'Open Monthly Report from an assigned classroom.',
                              )
                            : _loadFailed
                            ? TextButton(
                                onPressed: _loadReport,
                                child: const Text(
                                  'Could not load report. Retry',
                                ),
                              )
                            : const CircularProgressIndicator(),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Report Header Card
                    _buildHeaderCard(report),

                    const SizedBox(height: 14),

                    // 2. Month Selector Navigation
                    _buildMonthSelector(isCurrentMonth),

                    const SizedBox(height: 16),

                    // 3. Classroom Overview 6 Summary Cards
                    _buildClassroomOverview(report),

                    const SizedBox(height: 20),

                    // 4. Attendance Analytics Section
                    _buildAttendanceAnalytics(report),

                    const SizedBox(height: 20),

                    // 5. Learning Activities Summary Section
                    if (_demo) ...[
                      _buildLearningActivitiesSummary(report),
                      const SizedBox(height: 20),
                    ],

                    // 6. Lesson Plan Summary Section
                    _buildLessonPlanSummary(report),

                    const SizedBox(height: 20),

                    // 7. Child Observation Overview Section
                    _buildObservationOverview(report),

                    const SizedBox(height: 20),

                    // 8. Classroom Highlights Section
                    if (_demo) ...[
                      _buildClassroomHighlights(report),
                      const SizedBox(height: 20),
                      _buildAiMonthlyInsights(report),
                      const SizedBox(height: 20),
                    ],

                    // 10. Monthly Teacher Reflection (Editable)
                    _buildTeacherReflectionCard(report),

                    const SizedBox(height: 24),

                    // Bottom In-App Report Preview Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _openReportPreviewModal(report),
                        icon: const Icon(Icons.document_scanner_rounded),
                        label: const Text('View Formal Report Preview'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.peachDark,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          textStyle: TeacherTextStyles.button(fontSize: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  // ==========================================
  // 1. REPORT HEADER
  // ==========================================
  Widget _buildHeaderCard(TeacherMonthlyReportModel report) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEAF5FF), Color(0xFFF7FCFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.skyBlueDark.withValues(alpha: 0.3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A273449),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration:  BoxDecoration(
                  color: context.palette.card,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x142B7EC9),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Text('📊', style: TextStyle(fontSize: 28)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Classroom Monthly Summary',
                      style: TeacherTextStyles.pageTitle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: context.palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'A month of learning and growth!',
                      style: TeacherTextStyles.caption(
                        fontSize: 12.5,
                        color: AppColors.skyBlueDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              // Friendly decorative illustration tag
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: context.palette.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: context.palette.skyTint),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('📈', style: TextStyle(fontSize: 14)),
                    SizedBox(width: 4),
                    Text('🌱', style: TextStyle(fontSize: 14)),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFD8ECFC)),
          const SizedBox(height: 10),

          // Teacher Name & Classroom Pill
          Row(
            children: [
              const Icon(
                Icons.person_outline_rounded,
                size: 15,
                color: AppColors.skyBlueDark,
              ),
              const SizedBox(width: 5),
              Text(
                report.teacherName,
                style: TeacherTextStyles.caption(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: context.palette.textPrimary,
                ),
              ),
              const Spacer(),
              // Classroom pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: context.palette.card,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: context.palette.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _demo ? repo.currentClassroom.emoji : '🌱',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      report.classroomName,
                      style: TeacherTextStyles.caption(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: context.palette.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 2. MONTH SELECTOR
  // ==========================================
  Widget _buildMonthSelector(bool isCurrentMonth) {
    const monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final monthLabel =
        '${monthNames[(_selectedMonth - 1) % 12]} $_selectedYear';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded, size: 24),
            tooltip: 'Previous Month'.tr(),
            onPressed: _previousMonth,
          ),

          // Month picker trigger
          InkWell(
            onTap: _showMonthYearPickerModal,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.calendar_month_rounded,
                    size: 17,
                    color: AppColors.peachDark,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    monthLabel,
                    style: TeacherTextStyles.cardTitle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: context.palette.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 4),
                   Icon(
                    Icons.arrow_drop_down_rounded,
                    size: 18,
                    color: context.palette.textSecondary,
                  ),
                ],
              ),
            ),
          ),

          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isCurrentMonth)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: ActionChip(
                    label: const Text('This Month'),
                    labelStyle: TeacherTextStyles.caption(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.peachDark,
                    ),
                    backgroundColor: context.palette.peachTint,
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onPressed: _resetToCurrentMonth,
                  ),
                ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded, size: 24),
                tooltip: 'Next Month'.tr(),
                onPressed: _nextMonth,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showMonthYearPickerModal() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) {
        const monthNames = [
          'January',
          'February',
          'March',
          'April',
          'May',
          'June',
          'July',
          'August',
          'September',
          'October',
          'November',
          'December',
        ];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select Reporting Month',
                  style: TeacherTextStyles.cardTitle(fontSize: 16),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(12, (index) {
                    final m = index + 1;
                    final isSel =
                        m == _selectedMonth &&
                        (!_demo || _selectedYear == 2026);
                    return ChoiceChip(
                      label: Text(monthNames[index]),
                      selected: isSel,
                      selectedColor: AppColors.peachDark,
                      backgroundColor: context.palette.card,
                      labelStyle: TeacherTextStyles.caption(
                        fontSize: 12,
                        fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                        color: isSel ? Colors.white : context.palette.textPrimary,
                      ),
                      onSelected: (_) {
                        setState(() {
                          _selectedMonth = m;
                          if (_demo) _selectedYear = 2026;
                        });
                        Navigator.pop(context);
                        _loadReport();
                      },
                    );
                  }),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ==========================================
  // 3. CLASSROOM OVERVIEW (6 Summary Cards)
  // ==========================================
  Widget _buildClassroomOverview(TeacherMonthlyReportModel report) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Classroom Overview'.tr(),
          style: TeacherTextStyles.sectionHeading(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _buildOverviewSummaryCard(
              title: _demo ? 'Total Students' : 'Current Roster',
              value: '${report.observationStats.totalClassStudents}',
              icon: Icons.groups_rounded,
              color: AppColors.peachDark,
              bgColor: context.palette.peachTint,
            ),
            const SizedBox(width: 10),
            _buildOverviewSummaryCard(
              title: _demo ? 'Scheduled Days' : 'Register Days',
              value: '${report.totalScheduledDays}',
              icon: Icons.calendar_today_rounded,
              color: AppColors.skyBlueDark,
              bgColor: context.palette.skyTint,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _buildOverviewSummaryCard(
              title: 'Avg Attendance',
              value: _attendanceRate(report.attendanceStats),
              icon: Icons.how_to_reg_rounded,
              color: AppColors.mintGreenDark,
              bgColor: context.palette.mintTint,
            ),
            const SizedBox(width: 10),
            _buildOverviewSummaryCard(
              title: _demo ? 'Activities Done' : 'Attendance Records',
              value: _demo
                  ? '${report.activitiesStats.completedCount}'
                  : '${report.attendanceStats.totalRecords}',
              icon: Icons.palette_rounded,
              color: AppColors.lavenderDark,
              bgColor: context.palette.lavenderTint,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _buildOverviewSummaryCard(
              title: 'Lessons Delivered',
              value: '${report.lessonPlanStats.completedCount}',
              icon: Icons.menu_book_rounded,
              color: AppColors.yellowDark,
              bgColor: context.palette.yellowTint,
            ),
            const SizedBox(width: 10),
            _buildOverviewSummaryCard(
              title: 'Observations',
              value: '${report.totalObservationsCompleted}',
              icon: Icons.visibility_rounded,
              color: AppColors.peachDark,
              bgColor: context.palette.peachTint,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOverviewSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: context.palette.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.palette.border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x06000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: TeacherTextStyles.statistics(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: context.palette.textPrimary,
                    ),
                  ),
                  Text(
                    title,
                    style: TeacherTextStyles.caption(
                      fontSize: 11,
                      color: context.palette.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 4. ATTENDANCE ANALYTICS SECTION
  // ==========================================
  Widget _buildAttendanceAnalytics(TeacherMonthlyReportModel report) {
    final stats = report.attendanceStats;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.analytics_rounded,
                    size: 19,
                    color: AppColors.mintGreenDark,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Attendance Analytics',
                    style: TeacherTextStyles.cardTitle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: context.palette.mintTint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${_attendanceRate(stats)} Average',
                  style: TeacherTextStyles.caption(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.mintGreenDark,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Visual Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (stats.attendanceRate / 100).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: context.palette.progressTrack,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.mintGreenDark,
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Attendance Counts Breakdown Row
          Row(
            children: [
              _buildAttendanceMetricPill(
                label: 'Present',
                value: '${stats.presentCount}',
                color: AppColors.mintGreenDark,
                bgColor: context.palette.mintTint,
              ),
              const SizedBox(width: 8),
              _buildAttendanceMetricPill(
                label: 'Late',
                value: '${stats.lateCount}',
                color: AppColors.skyBlueDark,
                bgColor: context.palette.skyTint,
              ),
              const SizedBox(width: 8),
              _buildAttendanceMetricPill(
                label: 'Absent',
                value: '${stats.absentCount}',
                color: AppColors.error,
                bgColor: const Color(0xFFFDE8E8),
              ),
              const SizedBox(width: 8),
              _buildAttendanceMetricPill(
                label: 'Unmarked',
                value: '${stats.unmarkedCount}',
                color: context.palette.textMuted,
                bgColor: context.palette.background,
              ),
            ],
          ),

          if (!_demo)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Excused: ${_excused(stats)}',
                style: TeacherTextStyles.caption(),
              ),
            ),

          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFF3EDE7)),
          const SizedBox(height: 12),

          // Weekly Attendance Trends
          Text(
            !_demo && stats.totalRecords == 0
                ? 'No attendance records this month.'
                : 'Weekly Attendance Trends',
            style: TeacherTextStyles.formLabel(fontSize: 12.5),
          ),
          const SizedBox(height: 8),
          ...stats.weeklyTrends.map((w) {
            final rate = w['rate'] as double;
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 58,
                    child: Text(
                      w['week'] as String,
                      style: TeacherTextStyles.caption(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (rate / 100).clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: context.palette.progressTrack,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.mintGreenDark,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '$rate%',
                      style: TeacherTextStyles.caption(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAttendanceMetricPill({
    required String label,
    required String value,
    required Color color,
    required Color bgColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TeacherTextStyles.statistics(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            Text(
              label,
              style: TeacherTextStyles.caption(
                fontSize: 10.5,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 5. LEARNING ACTIVITIES SUMMARY
  // ==========================================
  Widget _buildLearningActivitiesSummary(TeacherMonthlyReportModel report) {
    final act = report.activitiesStats;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.palette_rounded,
                size: 19,
                color: AppColors.peachDark,
              ),
              const SizedBox(width: 6),
              Text(
                'Learning Activities Summary',
                style: TeacherTextStyles.cardTitle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Activity Stats Cards
          Row(
            children: [
              _buildMiniMetricBox(
                'Total',
                '${act.totalScheduled}',
                context.palette.textPrimary,
              ),
              const SizedBox(width: 8),
              _buildMiniMetricBox(
                'Completed',
                '${act.completedCount}',
                AppColors.mintGreenDark,
              ),
              const SizedBox(width: 8),
              _buildMiniMetricBox(
                'Cancelled',
                '${act.cancelledCount}',
                AppColors.error,
              ),
              const SizedBox(width: 8),
              _buildMiniMetricBox(
                'Logged Daily',
                '${act.dailyRecordsLogged}',
                AppColors.skyBlueDark,
              ),
            ],
          ),

          const SizedBox(height: 14),
          Text(
            'Activity Categories Logged'.tr(),
            style: TeacherTextStyles.formLabel(fontSize: 12.5),
          ),
          const SizedBox(height: 8),

          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: act.categoryBreakdown.entries.map((e) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: context.palette.peachTint,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.accentPeach.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      e.key,
                      style: TeacherTextStyles.caption(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.peachDark,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: context.palette.card,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${e.value}',
                        style: TeacherTextStyles.caption(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.peachDark,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniMetricBox(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF9F7F5),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: context.palette.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TeacherTextStyles.statistics(fontSize: 15, color: color),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              style: TeacherTextStyles.caption(
                fontSize: 10,
                color: context.palette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 6. LESSON PLAN SUMMARY
  // ==========================================
  Widget _buildLessonPlanSummary(TeacherMonthlyReportModel report) {
    final lp = report.lessonPlanStats;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.menu_book_rounded,
                    size: 19,
                    color: AppColors.skyBlueDark,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Lesson Plan Summary',
                    style: TeacherTextStyles.cardTitle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (_demo)
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const TeacherLessonPlansScreen(
                          showAppBarBackButton: true,
                        ),
                      ),
                    );
                  },
                  child: const Text('Manage Plans'),
                ),
            ],
          ),

          Row(
            children: [
              _buildMiniMetricBox(
                'Planned',
                '${lp.plannedCount + lp.completedCount}',
                AppColors.skyBlueDark,
              ),
              const SizedBox(width: 8),
              _buildMiniMetricBox(
                'Completed',
                '${lp.completedCount}',
                AppColors.mintGreenDark,
              ),
              const SizedBox(width: 8),
              _buildMiniMetricBox(
                'Drafts',
                '${lp.draftCount}',
                context.palette.textMuted,
              ),
              const SizedBox(width: 8),
              _buildMiniMetricBox(
                'Cancelled',
                '${lp.cancelledCount}',
                AppColors.error,
              ),
            ],
          ),

          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Completion Rate: ${lp.completionRate}%',
                style: TeacherTextStyles.caption(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: context.palette.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '${lp.completedCount} of ${lp.plannedCount + lp.completedCount} delivered',
                style: TeacherTextStyles.caption(
                  fontSize: 11,
                  color: context.palette.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (lp.completionRate / 100).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: context.palette.progressTrack,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.skyBlueDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 7. CHILD OBSERVATION OVERVIEW
  // ==========================================
  Widget _buildObservationOverview(TeacherMonthlyReportModel report) {
    final obs = report.observationStats;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.visibility_rounded,
                    size: 19,
                    color: AppColors.lavenderDark,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Child Observation Overview',
                    style: TeacherTextStyles.cardTitle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (_demo)
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const TeacherObservationsScreen(
                          showAppBarBackButton: true,
                        ),
                      ),
                    );
                  },
                  child: const Text('View Observations'),
                ),
            ],
          ),

          Row(
            children: [
              _buildMiniMetricBox(
                'Total Obs',
                '${obs.totalObservations}',
                AppColors.lavenderDark,
              ),
              const SizedBox(width: 8),
              _buildMiniMetricBox(
                'Students',
                _demo
                    ? '${obs.studentsObservedCount}/${obs.totalClassStudents}'
                    : '${obs.studentsObservedCount}',
                AppColors.peachDark,
              ),
              const SizedBox(width: 8),
              _buildMiniMetricBox(
                'Parent Visible',
                '${obs.parentVisibleCount}',
                AppColors.mintGreenDark,
              ),
              const SizedBox(width: 8),
              _buildMiniMetricBox(
                'Private Notes',
                '${obs.privateTeacherCount}',
                context.palette.textMuted,
              ),
            ],
          ),

          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: context.palette.lavenderTint.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.shield_outlined,
                  size: 15,
                  color: AppColors.lavenderDark,
                ),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Aggregated summary statistics only. Individual private notes remain protected.',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.lavenderDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 8. CLASSROOM HIGHLIGHTS
  // ==========================================
  Widget _buildClassroomHighlights(TeacherMonthlyReportModel report) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.stars_rounded,
                size: 20,
                color: AppColors.yellowDark,
              ),
              const SizedBox(width: 6),
              Text(
                'Classroom Highlights & Milestones',
                style: TeacherTextStyles.cardTitle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          ...report.highlights.map((h) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.palette.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.palette.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(h.emoji, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                h.title,
                                style: TeacherTextStyles.cardTitle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: context.palette.card,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                h.category,
                                style: TeacherTextStyles.caption(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.peachDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          h.description,
                          style: TeacherTextStyles.bodyText(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ==========================================
  // 9. SMARTNEST AI MONTHLY INSIGHTS
  // ==========================================
  Widget _buildAiMonthlyInsights(TeacherMonthlyReportModel report) {
    final ai = report.aiInsight;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.lavender.withValues(alpha: 0.7),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x066B48B8),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AiBadge(
                label: 'Simulated AI Monthly Insights',
                showSparkle: true,
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            ai.trendSummary,
            style: TeacherTextStyles.bodyText(fontSize: 13.5, height: 1.45),
          ),

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.palette.lavenderTint.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 16,
                      color: AppColors.lavenderDark,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Suggested Curriculum Balance',
                      style: TeacherTextStyles.caption(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.lavenderDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  ai.suggestedImprovement,
                  style: TeacherTextStyles.bodyText(fontSize: 12.5),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text(
                      'Recommended: ',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        ai.recommendedActivity,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.lavenderDark,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),
          Text(
            'Simulated heuristic insight for teacher reflection. Does not evaluate or rank individual children.',
            style: TeacherTextStyles.caption(
              fontSize: 10.5,
              color: context.palette.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 10. MONTHLY TEACHER REFLECTION (Editable)
  // ==========================================
  Widget _buildTeacherReflectionCard(TeacherMonthlyReportModel report) {
    final ref = report.reflection;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.edit_note_rounded,
                    size: 22,
                    color: AppColors.peachDark,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Monthly Teacher Reflection',
                    style: TeacherTextStyles.cardTitle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 20,
                  color: AppColors.peachDark,
                ),
                tooltip: 'Edit Reflection',
                onPressed: () => _openEditReflectionSheet(report),
              ),
            ],
          ),

          const SizedBox(height: 8),

          _buildReflectionBlock(
            'What Went Well',
            ref.whatWentWell,
            Icons.check_circle_outline_rounded,
            AppColors.mintGreenDark,
          ),
          const SizedBox(height: 10),
          _buildReflectionBlock(
            'Challenges Encountered',
            ref.challengesEncountered,
            Icons.flag_outlined,
            AppColors.error,
          ),
          const SizedBox(height: 10),
          _buildReflectionBlock(
            'Classroom Learning Highlights',
            ref.learningHighlights,
            Icons.star_outline_rounded,
            AppColors.yellowDark,
          ),
          const SizedBox(height: 10),
          _buildReflectionBlock(
            'Priorities for Next Month',
            ref.prioritiesNextMonth,
            Icons.trending_up_rounded,
            AppColors.skyBlueDark,
          ),

          if (ref.teacherNotes.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildReflectionBlock(
              'Teacher Notes',
              ref.teacherNotes,
              Icons.notes_rounded,
              context.palette.textSecondary,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReflectionBlock(
    String title,
    String content,
    IconData icon,
    Color color,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFBF9F7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 5),
              Text(
                title,
                style: TeacherTextStyles.caption(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: context.palette.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            content.isNotEmpty ? content : 'No notes entered for this section.',
            style: TeacherTextStyles.bodyText(fontSize: 12.5),
          ),
        ],
      ),
    );
  }

  void _openEditReflectionSheet(TeacherMonthlyReportModel report) {
    final ref = report.reflection;
    final whatWentWellCtrl = TextEditingController(text: ref.whatWentWell);
    final challengesCtrl = TextEditingController(
      text: ref.challengesEncountered,
    );
    final highlightsCtrl = TextEditingController(text: ref.learningHighlights);
    final prioritiesCtrl = TextEditingController(text: ref.prioritiesNextMonth);
    final notesCtrl = TextEditingController(text: ref.teacherNotes);
    var saving = false;
    final year = _selectedYear;
    final month = _selectedMonth;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            top: 20,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Edit Teacher Reflection',
                      style: TeacherTextStyles.cardTitle(fontSize: 16),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: whatWentWellCtrl,
                  decoration: const InputDecoration(
                    labelText: 'What Went Well',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: challengesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Challenges Encountered',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: highlightsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Classroom Learning Highlights',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: prioritiesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Priorities for Next Month',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Additional Notes',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (saving) return;
                      final updated = MonthlyTeacherReflection(
                        whatWentWell: whatWentWellCtrl.text.trim(),
                        challengesEncountered: challengesCtrl.text.trim(),
                        learningHighlights: highlightsCtrl.text.trim(),
                        prioritiesNextMonth: prioritiesCtrl.text.trim(),
                        teacherNotes: notesCtrl.text.trim(),
                        lastUpdated: DateTime.now(),
                      );
                      final live = widget.liveReports;
                      if (live == null) {
                        repo.saveMonthlyReflection(year, month, updated);
                      } else {
                        saving = true;
                        try {
                          await live.saveReflection(
                            TeacherReportMonth(year, month),
                            updated,
                          );
                        } catch (_) {
                          saving = false;
                          if (mounted && ctx.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Could not save the reflection. Check your access and try again.',
                                ),
                              ),
                            );
                          }
                          return;
                        }
                      }
                      if (!mounted) return;
                      if (ctx.mounted &&
                          ModalRoute.of(ctx)?.isCurrent == true) {
                        Navigator.pop(ctx);
                      }
                      if (live != null &&
                          year == _selectedYear &&
                          month == _selectedMonth) {
                        _loadReport();
                      }
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Monthly reflection saved successfully.',
                          ),
                          backgroundColor: AppColors.peachDark,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.peachDark,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text('Save Reflection'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ==========================================
  // 11. FORMAL REPORT PREVIEW MODAL
  // ==========================================
  void _openReportPreviewModal(TeacherMonthlyReportModel report) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.90,
          decoration:  BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),

              // Preview Title Bar
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.description_rounded,
                      color: AppColors.peachDark,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Formal Report Preview',
                      style: TeacherTextStyles.cardTitle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // Preview Document Sheet (Letterhead layout)
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAFAFA),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Letterhead
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('🏫', style: TextStyle(fontSize: 32)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'SmartNest Preschool'.tr(),
                                    style: TeacherTextStyles.cardTitle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'Monthly Classroom Progress & Administrative Summary',
                                    style: TeacherTextStyles.caption(
                                      fontSize: 11,
                                      color: context.palette.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),
                        const Divider(height: 1),
                        const SizedBox(height: 12),

                        // Metadata Grid
                        Row(
                          children: [
                            Expanded(
                              child: _buildPreviewField(
                                'Reporting Period',
                                report.monthName,
                              ),
                            ),
                            Expanded(
                              child: _buildPreviewField(
                                'Classroom',
                                report.classroomName,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _buildPreviewField(
                                'Lead Teacher',
                                report.teacherName,
                              ),
                            ),
                            Expanded(
                              child: _buildPreviewField(
                                _demo ? 'Scheduled Days' : 'Register Days',
                                '${report.totalScheduledDays} Days',
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),
                        const Divider(height: 1),
                        const SizedBox(height: 12),

                        // Attendance Summary
                        Text(
                          'Attendance Overview'.tr(),
                          style: TeacherTextStyles.formLabel(fontSize: 13),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Average Attendance Rate: ${_attendanceRate(report.attendanceStats)}\n'
                          'Total Attendance Records: ${report.attendanceStats.totalRecords}\n'
                          'Present: ${report.attendanceStats.presentCount} • Late: ${report.attendanceStats.lateCount} • Absent: ${report.attendanceStats.absentCount}'
                          '${_demo ? '' : '\nUnmarked: ${report.attendanceStats.unmarkedCount} • Excused: ${_excused(report.attendanceStats)}'}',
                          style: TeacherTextStyles.bodyText(fontSize: 12),
                        ),

                        const SizedBox(height: 14),

                        // Activities & Lessons
                        Text(
                          _demo
                              ? 'Activities & Lessons Delivered'
                              : 'Lessons & Observations',
                          style: TeacherTextStyles.formLabel(fontSize: 13),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${_demo ? 'Activities Completed: ${report.activitiesStats.completedCount} of ${report.activitiesStats.totalScheduled} scheduled\n' : ''}'
                          'Lesson Plans Delivered: ${report.lessonPlanStats.completedCount} (Completion Rate: ${report.lessonPlanStats.completionRate}%)\n'
                          'Observations Documented: ${report.totalObservationsCompleted} across ${report.observationStats.studentsObservedCount} children',
                          style: TeacherTextStyles.bodyText(fontSize: 12),
                        ),

                        const SizedBox(height: 14),

                        // Teacher Reflection Summary
                        Text(
                          'Teacher Reflection',
                          style: TeacherTextStyles.formLabel(fontSize: 13),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Successes: ${report.reflection.whatWentWell}\n\n'
                          'Challenges: ${report.reflection.challengesEncountered}\n\n'
                          'Next Month Priorities: ${report.reflection.prioritiesNextMonth}',
                          style: TeacherTextStyles.bodyText(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Action Bar
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.palette.card,
                  border: Border(top: BorderSide(color: Colors.grey.shade200)),
                ),
                child: SafeArea(
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded),
                          label: Text('Close'.tr()),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Report exported to administrative archive.',
                                ),
                                backgroundColor: AppColors.mintGreenDark,
                              ),
                            );
                          },
                          icon: const Icon(Icons.check_circle_rounded),
                          label: Text('Archive Report'.tr()),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.peachDark,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPreviewField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TeacherTextStyles.caption(
            fontSize: 10.5,
            color: context.palette.textMuted,
          ),
        ),
        Text(
          value,
          style: TeacherTextStyles.cardTitle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

