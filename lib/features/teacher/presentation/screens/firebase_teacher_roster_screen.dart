import '../../../ai/presentation/screens/ai_chatbot_screen.dart';

import 'package:flutter/material.dart';

import '../../../../core/widgets/smartnest_dashboard_app_bar.dart';
import '../../../auth/data/models/user_role.dart';

import '../../../../core/theme/teacher_text_styles.dart';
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
              ),
            ),
            TeacherRosterStatus.denied => const Center(
              child: Text('You do not have permission to view this roster.'),
            ),
            TeacherRosterStatus.unassigned => const Center(
              child: Text('No classrooms are assigned to your account.'),
            ),
            TeacherRosterStatus.unavailable => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unable to load your classrooms.'),
                  TextButton(
                    onPressed: () => setState(() {
                      _roster = _watchRoster();
                    }),
                    child: const Text('Retry'),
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
          const SnackBar(content: Text('This classroom tool is unavailable.')),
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
      return const Center(child: Text('This classroom tool is unavailable.'));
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

  Widget _buildRoster(TeacherRoster roster) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextFormField(
            initialValue: _query,
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              labelText: 'Search students',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              for (final entry in roster.classrooms.entries)
                _buildClassroom(entry, roster.identity),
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
    return Card(
      key: ValueKey(classroom.key),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            title: Text(
              students.isEmpty ? classroom.key : students.first.className,
              style: TeacherTextStyles.cardTitle(),
            ),
            subtitle: Text('${students.length} Students Enrolled'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.attendanceRepository != null ||
                    widget.attendanceForIdentity != null)
                  IconButton(
                    tooltip: 'Mark Attendance',
                    icon: const Icon(Icons.fact_check_outlined),
                    onPressed: () => setState(() {
                      _selection = (
                        identity: identity,
                        classroomId: classroom.key,
                        tool: _ClassroomTool.attendance,
                      );
                    }),
                  ),
                if (widget.workflowTab == null &&
                    (widget.dailyActivityRepository != null ||
                        widget.dailyActivitiesForIdentity != null))
                  IconButton(
                    tooltip: 'Daily Activities',
                    icon: const Icon(Icons.edit_note_rounded),
                    onPressed: () => setState(() {
                      _selection = (
                        identity: identity,
                        classroomId: classroom.key,
                        tool: _ClassroomTool.dailyActivities,
                      );
                    }),
                  ),
                if (widget.observationsFactory != null)
                  IconButton(
                    tooltip: 'Child Observations',
                    icon: const Icon(Icons.note_alt_outlined),
                    onPressed: () => setState(() {
                      _selection = (
                        identity: identity,
                        classroomId: classroom.key,
                        tool: _ClassroomTool.observations,
                      );
                    }),
                  ),
                if (widget.workflowTab == null &&
                    widget.lessonPlansFactory != null)
                  IconButton(
                    tooltip: 'Lesson Plans',
                    icon: const Icon(Icons.calendar_month_outlined),
                    onPressed: () => setState(() {
                      _selection = (
                        identity: identity,
                        classroomId: classroom.key,
                        tool: _ClassroomTool.lessonPlans,
                      );
                    }),
                  ),
              ],
            ),
          ),
          if (widget.workflowTab == null &&
              widget.classroomOperationsFactory != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.event_note_outlined),
                label: const Text('Classroom Plans & Meals'),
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
              widget.monthlyReportsFactory != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.analytics_outlined),
                label: const Text('Monthly Report'),
                onPressed: () => setState(() {
                  _selection = (
                    identity: identity,
                    classroomId: classroom.key,
                    tool: _ClassroomTool.monthlyReport,
                  );
                }),
              ),
            ),
          if (matches.isEmpty)
            ListTile(
              title: Text(
                students.isEmpty ? 'No students enrolled' : 'No students found',
              ),
            ),
          for (final student in matches)
            ExpansionTile(
              key: ValueKey(student.id),
              leading: CircleAvatar(child: Text(student.avatarEmoji)),
              title: Text(student.name, style: TeacherTextStyles.cardTitle()),
              subtitle: Text(student.studentDisplayId),
              children: [
                if (student.age > 0)
                  ListTile(
                    title: const Text('Age'),
                    subtitle: Text('${student.age}'),
                  ),
                ListTile(
                  title: const Text('Classroom'),
                  subtitle: Text(student.className),
                ),
              ],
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
