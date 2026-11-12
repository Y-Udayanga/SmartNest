import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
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
  });

  final FirebaseTeacherRepository repository;
  final FirebaseTeacherAttendanceRepository? attendanceRepository;
  final FirebaseDailyActivityRepository? dailyActivityRepository;
  final TeacherObservationsFactory? observationsFactory;
  final TeacherLessonPlansFactory? lessonPlansFactory;
  final ClassroomOperationsFactory? classroomOperationsFactory;
  final TeacherMonthlyReportsFactory? monthlyReportsFactory;

  @override
  State<FirebaseTeacherRosterScreen> createState() =>
      _FirebaseTeacherRosterScreenState();
}

class _FirebaseTeacherRosterScreenState
    extends State<FirebaseTeacherRosterScreen> {
  late Stream<TeacherRoster> _roster;
  String _query = '';
  ({TeacherIdentity? identity, String classroomId, _ClassroomTool tool})?
  _selection;

  @override
  void initState() {
    super.initState();
    _roster = widget.repository.watchRoster();
  }

  @override
  void didUpdateWidget(FirebaseTeacherRosterScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      _roster = widget.repository.watchRoster();
    }
  }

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
        return Scaffold(
          backgroundColor: AppColors.backgroundCream,
          appBar: AppBar(
            title: Text(
              'My Classroom',
              style: TeacherTextStyles.sectionHeading(),
            ),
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
                      _roster = widget.repository.watchRoster();
                    }),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
            TeacherRosterStatus.ready => _buildRoster(roster),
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
    final dailyRepository = widget.dailyActivityRepository;
    final LiveDailyActivities? dailyScope = dailyRepository == null
        ? null
        : (
            repository: dailyRepository,
            classroomId: classroomId,
            classroomName: classroomName,
            students: students,
          );
    final child = switch (tool) {
      _ClassroomTool.attendance when widget.attendanceRepository != null =>
        TeacherAttendanceMarkingScreen(
          liveRegister: (
            repository: widget.attendanceRepository!,
            classroomId: classroomId,
            classroomName: classroomName,
            students: students,
          ),
          onBack: onBack,
        ),
      _ClassroomTool.dailyActivities
          when widget.dailyActivityRepository != null =>
        TeacherAddDailyActivityScreen(
          liveActivities: (
            repository: widget.dailyActivityRepository!,
            classroomId: classroomId,
            classroomName: classroomName,
            students: students,
          ),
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
                if (widget.attendanceRepository != null)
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
                if (widget.dailyActivityRepository != null)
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
                if (widget.lessonPlansFactory != null)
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
          if (widget.classroomOperationsFactory != null)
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
          if (widget.monthlyReportsFactory != null)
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
            ListTile(
              key: ValueKey(student.id),
              leading: CircleAvatar(child: Text(student.avatarEmoji)),
              title: Text(student.name, style: TeacherTextStyles.cardTitle()),
              subtitle: Text(student.studentDisplayId),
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
