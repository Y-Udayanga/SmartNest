import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/models/child_model.dart';
import '../../data/firebase_teacher_attendance_repository.dart';
import '../../data/firebase_teacher_repository.dart';
import 'teacher_attendance_marking_screen.dart';

class FirebaseTeacherRosterScreen extends StatefulWidget {
  const FirebaseTeacherRosterScreen({
    super.key,
    required this.repository,
    this.attendanceRepository,
  });

  final FirebaseTeacherRepository repository;
  final FirebaseTeacherAttendanceRepository? attendanceRepository;

  @override
  State<FirebaseTeacherRosterScreen> createState() =>
      _FirebaseTeacherRosterScreenState();
}

class _FirebaseTeacherRosterScreenState
    extends State<FirebaseTeacherRosterScreen> {
  late Stream<TeacherRoster> _roster;
  String _query = '';
  ({TeacherIdentity? identity, String classroomId})? _selectedRegister;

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
        final selection = _selectedRegister;
        final attendance = widget.attendanceRepository;
        if (attendance != null &&
            selection != null &&
            roster.status == TeacherRosterStatus.ready &&
            roster.identity == selection.identity) {
          final students = roster.classrooms[selection.classroomId];
          if (students != null) {
            return _buildAttendance(
              attendance,
              selection.classroomId,
              students,
            );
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

  Widget _buildAttendance(
    FirebaseTeacherAttendanceRepository repository,
    String classroomId,
    List<ChildModel> students,
  ) {
    final studentIds = students.map((student) => student.id).toList()..sort();
    // The register and its dialogs belong to this roster scope.
    return _AttendanceNavigator(
      key: ValueKey((_selectedRegister, studentIds.join('/'))),
      register: (
        repository: repository,
        classroomId: classroomId,
        classroomName: students.isEmpty
            ? classroomId
            : students.first.className,
        students: students,
      ),
      onBack: () => setState(() => _selectedRegister = null),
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
            trailing: widget.attendanceRepository == null
                ? null
                : IconButton(
                    tooltip: 'Mark Attendance',
                    icon: const Icon(Icons.fact_check_outlined),
                    onPressed: () => setState(() {
                      _selectedRegister = (
                        identity: identity,
                        classroomId: classroom.key,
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

class _AttendanceNavigator extends StatefulWidget {
  const _AttendanceNavigator({
    super.key,
    required this.register,
    required this.onBack,
  });

  final LiveAttendanceRegister register;
  final VoidCallback onBack;

  @override
  State<_AttendanceNavigator> createState() => _AttendanceNavigatorState();
}

class _AttendanceNavigatorState extends State<_AttendanceNavigator> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return NavigatorPopHandler(
      onPopWithResult: (_) => _navigator.currentState?.maybePop(),
      child: ScaffoldMessenger(
        child: Navigator(
          key: _navigator,
          pages: [
            MaterialPage<void>(
              child: TeacherAttendanceMarkingScreen(
                liveRegister: widget.register,
                onBack: widget.onBack,
              ),
            ),
          ],
          onDidRemovePage: (_) {},
        ),
      ),
    );
  }
}
