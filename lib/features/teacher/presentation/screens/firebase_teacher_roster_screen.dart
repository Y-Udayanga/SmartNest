import '../../../ai/presentation/screens/ai_chatbot_screen.dart';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_dark_tokens.dart';
import '../../../../core/widgets/smartnest_dashboard_app_bar.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../core/widgets/design_system/app_card.dart';
import '../../../../core/widgets/design_system/app_text_field.dart';
import '../../../../core/widgets/design_system/empty_state.dart';
import '../../../../core/widgets/design_system/status_chip.dart';
import '../../../../data/models/child_model.dart';
import '../../../../data/models/classroom_model.dart';
import '../../data/firebase_classroom_operations.dart';
import '../../data/firebase_daily_activity_repository.dart';
import '../../data/firebase_teacher_attendance_repository.dart';
import '../../data/firebase_teacher_lesson_plans.dart';
import '../../data/firebase_teacher_monthly_reports.dart';
import '../../data/firebase_teacher_observations.dart';
import '../../data/firebase_teacher_repository.dart';
import 'teacher_attendance_marking_screen.dart';
import 'teacher_add_daily_activity_screen.dart';
import 'firebase_teacher_observations_screen.dart';
import 'teacher_lesson_plans_screen.dart';
import 'firebase_classroom_operations_screen.dart';
import 'teacher_reports_screen.dart';
import 'firebase_teacher_home.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
enum _ClassroomTool {
  attendance,
  dailyActivities,
  observations,
  lessonPlans,
  classroomOperations,
  monthlyReport,
}

typedef TeacherMonthlyReportsFactory = TeacherMonthlyReports Function(
  TeacherIdentity identity,
  String classId,
  String classroomName,
  int rosterSize,
);

typedef ClassroomOperationsFactory = ClassroomOperations Function(
  TeacherIdentity identity,
  String classId,
  String classroomName,
);

typedef TeacherLessonPlansFactory = TeacherLessonPlans Function(
  TeacherIdentity identity,
  String classroomId,
  String classroomName,
);

typedef TeacherObservationsFactory = TeacherObservations Function(
  TeacherIdentity identity,
  String classroomId,
  List<ChildModel> students,
);

class FirebaseTeacherRosterScreen extends StatefulWidget {
  const FirebaseTeacherRosterScreen({
    super.key,
    required this.repository,
    this.attendanceRepository,
    this.dailyActivityRepository,
    this.observationsFactory,
    this.lessonPlansFactory,
    this.classroomOperationsFactory,
    this.monthlyReportsFactory,
    this.workflowTab,
    this.onShowStudents,
    this.navigationBar,
    this.attendanceForIdentity,
    this.dailyActivitiesForIdentity,
  });

  final FirebaseTeacherRepository repository;
  final FirebaseTeacherAttendanceRepository? attendanceRepository;
  final FirebaseDailyActivityRepository? dailyActivityRepository;
  final TeacherObservationsFactory? observationsFactory;
  final TeacherLessonPlansFactory? lessonPlansFactory;
  final ClassroomOperationsFactory? classroomOperationsFactory;
  final TeacherMonthlyReportsFactory? monthlyReportsFactory;
  final int? workflowTab;
  final VoidCallback? onShowStudents;
  final Widget? navigationBar;
  final FirebaseTeacherAttendanceRepository Function(TeacherIdentity)?
  attendanceForIdentity;
  final FirebaseDailyActivityRepository Function(TeacherIdentity)?
  dailyActivitiesForIdentity;

  @override
  State<FirebaseTeacherRosterScreen> createState() =>
      _FirebaseTeacherRosterScreenState();
}

class _FirebaseTeacherRosterScreenState
    extends State<FirebaseTeacherRosterScreen> {
  late Stream<TeacherRoster> _roster;
  String _query = '';
  String? _homeClassId;
  ({TeacherIdentity? identity, String classroomId, _ClassroomTool tool})?
  _selection;

  @override
  void initState() {
    super.initState();
    _roster = _watchRoster();
  }

  Stream<TeacherRoster> _watchRoster() =>
      widget.repository.watchRoster().map((roster) {
        if (roster.status != TeacherRosterStatus.ready) {
          _selection = null;
          _homeClassId = null;
          _query = '';
        }
        return roster;
      });

  @override
  void didUpdateWidget(FirebaseTeacherRosterScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      _selection = null;
      _roster = _watchRoster();
    }
    if (oldWidget.workflowTab != widget.workflowTab) _selection = null;
  }

  FirebaseTeacherAttendanceRepository? _attendance(TeacherIdentity? identity) =>
      identity == null
      ? widget.attendanceRepository
      : widget.attendanceForIdentity?.call(identity) ??
            widget.attendanceRepository;

  FirebaseDailyActivityRepository? _daily(TeacherIdentity? identity) =>
      identity == null
      ? widget.dailyActivityRepository
      : widget.dailyActivitiesForIdentity?.call(identity) ??
            widget.dailyActivityRepository;

  void _openTool(
    TeacherIdentity? identity,
    String classId,
    _ClassroomTool tool,
  ) => setState(
    () => _selection = (identity: identity, classroomId: classId, tool: tool),
  );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<TeacherRoster>(
      key: ObjectKey(_roster),
      stream: _roster,
      initialData: const TeacherRoster(TeacherRosterStatus.loading),
      builder: (context, snapshot) {
        final roster = snapshot.data!;
        final selection = _selection;
        if (selection != null &&
            roster.status == TeacherRosterStatus.ready &&
            roster.identity == selection.identity) {
          final students = roster.classrooms[selection.classroomId];
          if (students != null) {
            final tool = _buildClassroomTool(
              selection.tool,
              selection.identity,
              selection.classroomId,
              students,
            );
            if (tool != null) return tool;
          }
        }
        if (roster.status == TeacherRosterStatus.ready &&
            widget.workflowTab == 0) {
          return Scaffold(
            floatingActionButton: const AIChatbotButton(),
            backgroundColor: context.palette.background,
            appBar: const SmartNestDashboardAppBar(
              role: UserRole.teacher,
              title: 'Teacher Portal',
            ),
            body: SafeArea(child: _buildHome(roster)),
            bottomNavigationBar: widget.navigationBar,
          );
        }
        return Scaffold(
          floatingActionButton: const AIChatbotButton(),
          backgroundColor: context.palette.background,
          bottomNavigationBar: widget.navigationBar,
          appBar: SmartNestDashboardAppBar(
            role: UserRole.teacher,
            title: switch (widget.workflowTab) {
              1 => 'My Students',
              2 => 'Activities',
              3 => 'Lesson Plans',
              4 => 'Monthly Reports',
              _ => 'My Classroom',
            },
          ),
          body: switch (roster.status) {
            TeacherRosterStatus.loading => const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Loading classrooms',
                color: AppColorsDark.primary,
              ),
            ),
            TeacherRosterStatus.denied => Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s16),
                child: Text(
                  'You do not have permission to view this roster.',
                  style: AppTypography.body(color: AppColorsDark.textSecondary),
                ),
              ),
            ),
            TeacherRosterStatus.unassigned => Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s16),
                child: Text(
                  'No classrooms are assigned to your account.',
                  style: AppTypography.body(color: AppColorsDark.textSecondary),
                ),
              ),
            ),
            TeacherRosterStatus.unavailable => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Unable to load your classrooms.',
                    style: AppTypography.body(color: AppColorsDark.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  TextButton(
                    onPressed: () => setState(() {
                      _roster = _watchRoster();
                    }),
                    child: Text(
                      'Retry',
                      style: AppTypography.body(
                        color: AppColorsDark.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            TeacherRosterStatus.ready =>
              widget.workflowTab == null || widget.workflowTab == 1
                  ? _buildRoster(roster)
                  : _buildClassroomMenu(roster),
          },
        );
      },
    );
  }

  Widget? _buildClassroomTool(
    _ClassroomTool tool,
    TeacherIdentity? identity,
    String classroomId,
    List<ChildModel> students,
  ) {
    final studentIds = students.map((student) => student.id).toList()..sort();
    final classroomName = students.isEmpty
        ? classroomId
        : students.first.className;
    void onBack() => setState(() => _selection = null);
    final dailyRepository = _daily(identity);
    final attendanceRepository = _attendance(identity);
    final LiveDailyActivities? dailyScope = dailyRepository == null
        ? null
        : (
            repository: dailyRepository,
            classroomId: classroomId,
            classroomName: classroomName,
            students: students,
          );
    final child = switch (tool) {
      _ClassroomTool.attendance when attendanceRepository != null =>
        TeacherAttendanceMarkingScreen(
          liveRegister: (
            repository: attendanceRepository,
            classroomId: classroomId,
            classroomName: classroomName,
            students: students,
          ),
          onBack: onBack,
        ),
      _ClassroomTool.dailyActivities when dailyScope != null =>
        TeacherAddDailyActivityScreen(
          liveActivities: dailyScope,
          onBack: onBack,
        ),
      _ClassroomTool.observations
          when identity != null && widget.observationsFactory != null =>
        FirebaseTeacherObservationsScreen(
          repository: widget.observationsFactory!(
            identity,
            classroomId,
            students,
          ),
          students: students,
          onBack: onBack,
        ),
      _ClassroomTool.lessonPlans
          when identity != null && widget.lessonPlansFactory != null =>
        TeacherLessonPlansScreen(
          livePlans: widget.lessonPlansFactory!(
            identity,
            classroomId,
            classroomName,
          ),
          liveClassroom: ClassroomModel(
            id: classroomId,
            name: classroomName,
            ageGroup: '',
            roomNumber: '',
            totalCapacity: 0,
            leadTeacherId: identity.uid,
            leadTeacherName: '',
            assistantTeacherName: '',
          ),
          onBack: onBack,
        ),
      _ClassroomTool.classroomOperations
          when identity != null && widget.classroomOperationsFactory != null =>
        FirebaseClassroomOperationsScreen(
          repository: widget.classroomOperationsFactory!(
            identity,
            classroomId,
            classroomName,
          ),
          classId: classroomId,
          classroomName: classroomName,
          students: students,
          onBack: onBack,
          openDailyActivity: dailyScope == null
              ? null
              : (context, id) async {
                  final version = await dailyScope.repository.loadOne(
                    id,
                    classId: classroomId,
                    classroomName: classroomName,
                    studentNames: {
                      for (final student in students) student.id: student.name,
                    },
                  );
                  if (!context.mounted) return;
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => TeacherAddDailyActivityScreen(
                        liveActivities: dailyScope,
                        initialLiveActivity: version,
                      ),
                    ),
                  );
                },
        ),
      _ClassroomTool.monthlyReport
          when identity != null && widget.monthlyReportsFactory != null =>
        TeacherReportsScreen(
          liveReports: widget.monthlyReportsFactory!(
            identity,
            classroomId,
            classroomName,
            students.length,
          ),
          onBack: onBack,
        ),
      _ => null,
    };
    if (child == null) return null;
    // The screen and its dialogs belong to this roster scope.
    return _ClassroomNavigator(
      key: ValueKey((_selection, studentIds.join('/'))),
      child: child,
    );
  }

  Widget _buildHome(TeacherRoster roster) {
    final identity = roster.identity!;
    final classes = [
      for (final entry in roster.classrooms.entries)
        ClassroomModel(
          id: entry.key,
          name: entry.value.firstOrNull?.className ?? entry.key,
          ageGroup: '',
          roomNumber: '',
          totalCapacity: 0,
          leadTeacherId: '',
          leadTeacherName: '',
          assistantTeacherName: '',
        ),
    ];
    final room = classes.firstWhere(
      (room) => room.id == _homeClassId,
      orElse: () => classes.first,
    );
    final students = roster.classrooms[room.id]!;
    void open(_ClassroomTool tool) {
      final available = switch (tool) {
        _ClassroomTool.attendance =>
          widget.attendanceForIdentity != null ||
              widget.attendanceRepository != null,
        _ClassroomTool.dailyActivities =>
          widget.dailyActivitiesForIdentity != null ||
              widget.dailyActivityRepository != null,
        _ClassroomTool.observations => widget.observationsFactory != null,
        _ClassroomTool.lessonPlans => widget.lessonPlansFactory != null,
        _ClassroomTool.classroomOperations =>
          widget.classroomOperationsFactory != null,
        _ClassroomTool.monthlyReport => widget.monthlyReportsFactory != null,
      };
      if (available) {
        _openTool(identity, room.id, tool);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('This classroom tool is unavailable.'.tr())),
        );
      }
    }

    return FirebaseTeacherHome(
      key: ValueKey((
        identity,
        room.id,
        students.map((student) => student.id).join('/'),
      )),
      classroom: room,
      classrooms: classes,
      students: students,
      attendance: _attendance(identity),
      activities: widget.classroomOperationsFactory?.call(
        identity,
        room.id,
        room.name,
      ),
      observations: widget.observationsFactory?.call(
        identity,
        room.id,
        students,
      ),
      onClassroomSelected: (id) => setState(() => _homeClassId = id),
      onAttendance: () => open(_ClassroomTool.attendance),
      onStudents: widget.onShowStudents ?? () {},
      onDailyActivity: () => open(_ClassroomTool.dailyActivities),
      onObservations: () => open(_ClassroomTool.observations),
      onLessons: () => open(_ClassroomTool.lessonPlans),
      onClassroomActivities: () => open(_ClassroomTool.classroomOperations),
      onReport: () => open(_ClassroomTool.monthlyReport),
    );
  }

  Widget _buildClassroomMenu(TeacherRoster roster) {
    final actions = switch (widget.workflowTab) {
      2 => [
        if (widget.classroomOperationsFactory != null)
          (
            _ClassroomTool.classroomOperations,
            'Classroom Plans & Meals',
            Icons.event_note_outlined,
          ),
        if (widget.dailyActivityRepository != null ||
            widget.dailyActivitiesForIdentity != null)
          (
            _ClassroomTool.dailyActivities,
            'Daily Activities',
            Icons.edit_note_rounded,
          ),
      ],
      3 => [
        if (widget.lessonPlansFactory != null)
          (
            _ClassroomTool.lessonPlans,
            'Lesson Plans',
            Icons.calendar_month_outlined,
          ),
      ],
      4 => [
        if (widget.monthlyReportsFactory != null)
          (
            _ClassroomTool.monthlyReport,
            'Monthly Report',
            Icons.analytics_outlined,
          ),
      ],
      _ => <(_ClassroomTool, String, IconData)>[],
    };
    if (actions.isEmpty)
      return Center(child: Text('This classroom tool is unavailable.'.tr()));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final entry in roster.classrooms.entries)
          Card(
            child: Column(
              children: [
                ListTile(
                  title: Text(
                    entry.value.firstOrNull?.className ?? entry.key,
                    style: TeacherTextStyles.cardTitle(),
                  ),
                ),
                for (final (tool, label, icon) in actions)
                  ListTile(
                    leading: Icon(icon),
                    title: Text(label),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _openTool(roster.identity, entry.key, tool),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildAIChatButton() {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFF7C3AED),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IconButton(
        icon: const Icon(
          Icons.chat_bubble_outline_rounded,
          color: Colors.white,
          size: 24,
        ),
        tooltip: 'AI Chat'.tr(),
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'AI Teacher Copilot: Ask anything about your students or curriculum!',
              ),
              duration: Duration(seconds: 2),
            ),
          );
        },
      ),
    );
  }

  PreferredSizeWidget _buildHeader(TeacherIdentity? identity) {
    const teacherName = 'Sachini Ekanayake';
    return AppBar(
      backgroundColor: AppColorsDark.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: AppSpacing.s16,
      shape: const Border(
        bottom: BorderSide(color: AppColorsDark.border, width: 1),
      ),
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColorsDark.primaryContainer,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColorsDark.primary.withValues(alpha: 0.4),
                width: 1,
              ),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.school_rounded,
              size: 18,
              color: AppColorsDark.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  switch (widget.workflowTab) {
                    1 => 'My Students',
                    2 => 'Activities',
                    3 => 'Lesson Plans',
                    4 => 'Monthly Reports',
                    _ => 'My Classroom',
                  },
                  style: AppTypography.section(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColorsDark.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  teacherName,
                  style: AppTypography.caption(
                    fontSize: 11.5,
                    color: AppColorsDark.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        // Bell icon with non-overlapping 99+ badge
        Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              tooltip: 'Notifications'.tr(),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              icon: const Icon(
                Icons.notifications_outlined,
                color: AppColorsDark.textPrimary,
                size: 22,
              ),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Notifications up to date')),
                );
              },
            ),
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                decoration: BoxDecoration(
                  color: AppColorsDark.danger,
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                ),
                constraints: const BoxConstraints(minWidth: 16, minHeight: 14),
                child: const Text(
                  '99+',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: AppSpacing.s8),

        // Theme toggle
        IconButton(
          tooltip: 'Toggle Theme',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          icon: const Icon(
            Icons.dark_mode_outlined,
            color: AppColorsDark.textPrimary,
            size: 20,
          ),
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Theme switched')),
            );
          },
        ),
        const SizedBox(width: AppSpacing.s8),

        // Profile Menu (Logout moved inside)
        PopupMenuButton<String>(
          tooltip: 'Teacher Profile',
          padding: EdgeInsets.zero,
          color: AppColorsDark.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.input),
            side: const BorderSide(color: AppColorsDark.border, width: 1),
          ),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColorsDark.primaryContainer,
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFFFBBF24),
                width: 1.5,
              ),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.person_rounded,
              size: 20,
              color: AppColorsDark.primary,
            ),
          ),
          onSelected: (action) {
            if (action == 'logout') {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Logged out successfully')),
              );
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              enabled: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    teacherName,
                    style: AppTypography.section(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColorsDark.textPrimary,
                    ),
                  ),
                  Text(
                    'Lead Teacher'.tr(),
                    style: AppTypography.caption(
                      color: AppColorsDark.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem(
              value: 'profile',
              child: Row(
                children: [
                  Icon(
                    Icons.person_outline_rounded,
                    size: 18,
                    color: AppColorsDark.textSecondary,
                  ),
                  SizedBox(width: AppSpacing.s8),
                  Text('My Profile'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'settings',
              child: Row(
                children: [
                  Icon(
                    Icons.settings_outlined,
                    size: 18,
                    color: AppColorsDark.textSecondary,
                  ),
                  SizedBox(width: AppSpacing.s8),
                  Text('Settings'),
                ],
              ),
            ),
            const PopupMenuDivider(),
            PopupMenuItem(
              value: 'logout',
              child: Row(
                children: [
                  const Icon(
                    Icons.logout_rounded,
                    size: 18,
                    color: AppColorsDark.danger,
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Text(
                    'Log Out'.tr(),
                    style: TextStyle(color: AppColorsDark.danger),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(width: AppSpacing.s16),
      ],
    );
  }

  Widget _buildRoster(TeacherRoster roster) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: AppTextField(
            hintText: 'Search students by name, ID, or class…',
            initialValue: _query,
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColorsDark.textSecondary,
              size: 20,
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
            children: [
              for (final entry in roster.classrooms.entries) ...[
                _buildClassroom(entry, roster.identity),
                const SizedBox(height: AppSpacing.s16),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildClassroom(
    MapEntry<String, List<ChildModel>> classroom,
    TeacherIdentity? identity,
  ) {
    final students = classroom.value;
    final query = _query.trim().toLowerCase();
    final matches = students.where(
      (student) =>
          student.name.toLowerCase().contains(query) ||
          student.id.toLowerCase().contains(query) ||
          student.className.toLowerCase().contains(query),
    );
    final classroomTitle =
        students.isEmpty ? classroom.key : students.first.className;

    return AppCard(
      key: ValueKey(classroom.key),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Class card Header: title "Sunflower Garden" + "6 students" chip + Labeled buttons
          Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              classroomTitle,
                              style: AppTypography.section(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColorsDark.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s8),
                          StatusChip.info(
                            label: '${students.length} students',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s12),
                // Labeled action buttons: [Attendance] [Observations] with >= 44px tap area and tooltips
                Row(
                  children: [
                    if (widget.attendanceRepository != null ||
                        widget.attendanceForIdentity != null)
                      Expanded(
                        child: Tooltip(
                          message: 'Mark Attendance',
                          child: ElevatedButton.icon(
                            onPressed: () => setState(() {
                              _selection = (
                                identity: identity,
                                classroomId: classroom.key,
                                tool: _ClassroomTool.attendance,
                              );
                            }),
                            icon: const Icon(Icons.fact_check_outlined, size: 18),
                            label: Text('Attendance'.tr()),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColorsDark.primary,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 44),
                              shape: RoundedRectangleBorder(
                                borderRadius: AppRadius.buttonRadius,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if ((widget.attendanceRepository != null ||
                            widget.attendanceForIdentity != null) &&
                        widget.observationsFactory != null)
                      const SizedBox(width: AppSpacing.s8),
                    if (widget.observationsFactory != null)
                      Expanded(
                        child: Tooltip(
                          message: 'Child Observations',
                          child: ElevatedButton.icon(
                            onPressed: () => setState(() {
                              _selection = (
                                identity: identity,
                                classroomId: classroom.key,
                                tool: _ClassroomTool.observations,
                              );
                            }),
                            icon: const Icon(Icons.note_alt_outlined, size: 18),
                            label: Text('Observations'.tr()),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColorsDark.surfaceElevated,
                              foregroundColor: AppColorsDark.textPrimary,
                              side: const BorderSide(
                                color: AppColorsDark.border,
                                width: 1,
                              ),
                              minimumSize: const Size(0, 44),
                              shape: RoundedRectangleBorder(
                                borderRadius: AppRadius.buttonRadius,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (widget.workflowTab == null &&
                        (widget.dailyActivityRepository != null ||
                            widget.dailyActivitiesForIdentity != null)) ...[
                      const SizedBox(width: AppSpacing.s8),
                      IconButton(
                        tooltip: 'Daily Activities'.tr(),
                        icon: const Icon(
                          Icons.edit_note_rounded,
                          color: AppColorsDark.textPrimary,
                        ),
                        style: IconButton.styleFrom(
                          minimumSize: const Size(44, 44),
                          backgroundColor: AppColorsDark.surfaceElevated,
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadius.buttonRadius,
                            side: const BorderSide(color: AppColorsDark.border),
                          ),
                        ),
                        onPressed: () => setState(() {
                          _selection = (
                            identity: identity,
                            classroomId: classroom.key,
                            tool: _ClassroomTool.dailyActivities,
                          );
                        }),
                      ),
                    ],
                    if (widget.workflowTab == null &&
                        widget.lessonPlansFactory != null) ...[
                      const SizedBox(width: AppSpacing.s8),
                      IconButton(
                        tooltip: 'Lesson Plans'.tr(),
                        icon: const Icon(
                          Icons.calendar_month_outlined,
                          color: AppColorsDark.textPrimary,
                        ),
                        style: IconButton.styleFrom(
                          minimumSize: const Size(44, 44),
                          backgroundColor: AppColorsDark.surfaceElevated,
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadius.buttonRadius,
                            side: const BorderSide(color: AppColorsDark.border),
                          ),
                        ),
                        onPressed: () => setState(() {
                          _selection = (
                            identity: identity,
                            classroomId: classroom.key,
                            tool: _ClassroomTool.lessonPlans,
                          );
                        }),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (widget.workflowTab == null &&
              widget.classroomOperationsFactory != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              child: OutlinedButton.icon(
                icon: const Icon(Icons.event_note_outlined, size: 18),
                label: const Text('Classroom Plans & Meals'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColorsDark.primary,
                  side: const BorderSide(color: AppColorsDark.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.buttonRadius,
                  ),
                  minimumSize: const Size(0, 44),
                ),
                onPressed: () => setState(() {
                  _selection = (
                    identity: identity,
                    classroomId: classroom.key,
                    tool: _ClassroomTool.classroomOperations,
                  );
                }),
              ),
            ),
          if (widget.workflowTab == null &&
              widget.monthlyReportsFactory != null) ...[
            const SizedBox(height: AppSpacing.s8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              child: OutlinedButton.icon(
                icon: const Icon(Icons.analytics_outlined, size: 18),
                label: Text('Monthly Report'.tr()),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColorsDark.info,
                  side: const BorderSide(color: AppColorsDark.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.buttonRadius,
                  ),
                  minimumSize: const Size(0, 44),
                ),
                onPressed: () => setState(() {
                  _selection = (
                    identity: identity,
                    classroomId: classroom.key,
                    tool: _ClassroomTool.monthlyReport,
                  );
                }),
              ),
            ),
          ],
          const Divider(color: AppColorsDark.border, height: 1),
          if (matches.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s24),
              child: EmptyState(
                icon: Icons.person_search_outlined,
                title: students.isEmpty
                    ? 'No students enrolled'
                    : 'No students found',
                hint: students.isEmpty
                    ? 'No students enrolled in this classroom.'
                    : 'Try checking your search spelling.',
              ),
            ),
          for (final student in matches)
            Theme(
              data: Theme.of(context).copyWith(
                dividerColor: Colors.transparent,
              ),
              child: Material(
                color: Colors.transparent,
                child: ExpansionTile(
                  key: ValueKey(student.id),
                tilePadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: AppSpacing.s4,
                ),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColorsDark.primaryContainer,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColorsDark.primary.withValues(alpha: 0.35),
                      width: 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    student.avatarEmoji.isNotEmpty ? student.avatarEmoji : '🌱',
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
                title: Text(
                  student.name,
                  style: AppTypography.section(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColorsDark.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  'Age ${student.age > 0 ? student.age : 4}',
                  style: AppTypography.caption(
                    color: AppColorsDark.textSecondary,
                  ),
                ),
                iconColor: AppColorsDark.primary,
                collapsedIconColor: AppColorsDark.textSecondary,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.s16,
                      0,
                      AppSpacing.s16,
                      AppSpacing.s12,
                    ),
                    child: Column(
                      children: [
                        // Clean 2-column layout (Age | Classroom)
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.s12),
                          decoration: BoxDecoration(
                            color: AppColorsDark.surfaceElevated,
                            borderRadius: BorderRadius.circular(AppRadius.input),
                            border: Border.all(
                              color: AppColorsDark.border,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Age'.tr(),
                                      style: AppTypography.caption(
                                        color: AppColorsDark.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${student.age > 0 ? student.age : 4} years',
                                      style: AppTypography.section(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColorsDark.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 32,
                                color: AppColorsDark.border,
                              ),
                              const SizedBox(width: AppSpacing.s12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Classroom'.tr(),
                                      style: AppTypography.caption(
                                        color: AppColorsDark.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      student.className.isNotEmpty
                                          ? student.className
                                          : classroomTitle,
                                      style: AppTypography.section(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColorsDark.textPrimary,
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
                        const SizedBox(height: AppSpacing.s12),
                        // Quick action buttons: Attendance, Observation, Meals
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  _openTool(
                                    identity,
                                    classroom.key,
                                    _ClassroomTool.attendance,
                                  );
                                },
                                icon: const Icon(
                                  Icons.fact_check_outlined,
                                  size: 14,
                                ),
                                label: const Text(
                                  'Attendance',
                                  style: TextStyle(fontSize: 11.5),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColorsDark.primary,
                                  side: const BorderSide(
                                    color: AppColorsDark.primary,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: AppRadius.buttonRadius,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 8,
                                  ),
                                  minimumSize: const Size(0, 38),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.s8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  _openTool(
                                    identity,
                                    classroom.key,
                                    _ClassroomTool.observations,
                                  );
                                },
                                icon: const Icon(
                                  Icons.note_alt_outlined,
                                  size: 14,
                                ),
                                label: const Text(
                                  'Observation',
                                  style: TextStyle(fontSize: 11.5),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColorsDark.info,
                                  side: const BorderSide(
                                    color: AppColorsDark.info,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: AppRadius.buttonRadius,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 8,
                                  ),
                                  minimumSize: const Size(0, 38),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.s8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  _openTool(
                                    identity,
                                    classroom.key,
                                    _ClassroomTool.classroomOperations,
                                  );
                                },
                                icon: const Icon(
                                  Icons.restaurant_outlined,
                                  size: 14,
                                ),
                                label: const Text(
                                  'Meals',
                                  style: TextStyle(fontSize: 11.5),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColorsDark.success,
                                  side: const BorderSide(
                                    color: AppColorsDark.success,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: AppRadius.buttonRadius,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 8,
                                  ),
                                  minimumSize: const Size(0, 38),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClassroomNavigator extends StatefulWidget {
  const _ClassroomNavigator({super.key, required this.child});

  final Widget child;

  @override
  State<_ClassroomNavigator> createState() => _ClassroomNavigatorState();
}

class _ClassroomNavigatorState extends State<_ClassroomNavigator> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return NavigatorPopHandler(
      onPopWithResult: (_) => _navigator.currentState?.maybePop(),
      child: ScaffoldMessenger(
        child: Navigator(
          key: _navigator,
          pages: [MaterialPage<void>(child: widget.child)],
          onDidRemovePage: (_) {},
        ),
      ),
    );
  }
}
