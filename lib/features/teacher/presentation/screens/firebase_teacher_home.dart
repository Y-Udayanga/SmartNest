import '../widgets/teacher_ai_assistant_section.dart';

import 'package:flutter/material.dart';

import '../../../auth/data/repositories/auth_repository.dart';

import '../../../../core/widgets/section_header.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../../data/models/child_model.dart';
import '../../../../data/models/classroom_activity_model.dart';
import '../../../../data/models/classroom_model.dart';
import '../../data/firebase_classroom_operations.dart';
import '../../data/firebase_teacher_attendance_repository.dart';
import '../../data/firebase_teacher_observations.dart';
import '../widgets/classroom_overview_card.dart';
import '../widgets/dashboard_summary_cards.dart';
import '../widgets/quick_actions_grid.dart';
import '../widgets/teacher_welcome_header.dart';

class FirebaseTeacherHome extends StatefulWidget {
  const FirebaseTeacherHome({
    super.key,
    required this.classroom,
    required this.classrooms,
    required this.students,
    required this.attendance,
    required this.activities,
    required this.observations,
    required this.onClassroomSelected,
    required this.onAttendance,
    required this.onStudents,
    required this.onDailyActivity,
    required this.onObservations,
    required this.onLessons,
    required this.onClassroomActivities,
    required this.onReport,
  });

  final ClassroomModel classroom;
  final List<ClassroomModel> classrooms;
  final List<ChildModel> students;
  final FirebaseTeacherAttendanceRepository? attendance;
  final ClassroomOperations? activities;
  final TeacherObservations? observations;
  final ValueChanged<String> onClassroomSelected;
  final VoidCallback onAttendance;
  final VoidCallback onStudents;
  final VoidCallback onDailyActivity;
  final VoidCallback onObservations;
  final VoidCallback onLessons;
  final VoidCallback onClassroomActivities;
  final VoidCallback onReport;

  @override
  State<FirebaseTeacherHome> createState() => _FirebaseTeacherHomeState();
}

class _FirebaseTeacherHomeState extends State<FirebaseTeacherHome> {
  late final _attendance = widget.attendance?.watch(
    widget.classroom.id,
    attendanceToday(DateTime.now()),
  );
  late final _plans = widget.activities?.watchPlans();
  late final _observations = widget.observations?.watch();

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<Map<String, AttendanceRecord>>(
        stream: _attendance,
        builder: (context, register) => StreamBuilder<List<ClassroomPlan>>(
          stream: _plans,
          builder: (context, plans) => StreamBuilder<List<TeacherObservation>>(
            stream: _observations,
            builder: (context, observations) {
              final marks = register.data;
              final statuses = marks == null
                  ? null
                  : [
                      for (final student in widget.students)
                        marks[student.id]?.status ?? AttendanceStatus.unmarked,
                    ];
              int? count(AttendanceStatus status) =>
                  statuses?.where((value) => value == status).length;
              final present = count(AttendanceStatus.present);
              final late = count(AttendanceStatus.lateArrival);
              final attended = present == null ? null : present + late!;
              final size = widget.students.length;
              return ListView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
                children: [
                  TeacherWelcomeHeader(
                    teacherName:
                        AuthRepositoryProvider.instance.currentUser?.fullName ??
                        'Teacher',
                    unreadCount: 0,
                    onNotificationTap: null,
                    onProfileTap: null,
                  ),
                  const SizedBox(height: 18),
                  ClassroomOverviewCard(
                    classroom: widget.classroom,
                    availableClassrooms: widget.classrooms,
                    onClassroomSelected: widget.onClassroomSelected,
                    onAttendanceTap: widget.onAttendance,
                    liveCounts: (
                      students: size,
                      present: present,
                      absent: count(AttendanceStatus.absent),
                      late: late,
                      unmarked: count(AttendanceStatus.unmarked),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SectionHeader(
                    title: 'Classroom Highlights',
                    actionText: 'Details',
                    onActionTap: widget.onReport,
                  ),
                  if ([
                    register,
                    plans,
                    observations,
                  ].any((snapshot) => snapshot.hasError))
                    const Text('Some classroom totals could not be loaded.'),
                  if ([register, plans, observations].any(
                    (snapshot) =>
                        snapshot.connectionState == ConnectionState.waiting,
                  ))
                    const LinearProgressIndicator(
                      semanticsLabel: 'Loading classroom totals',
                    ),
                  DashboardSummaryCards(
                    totalStudents: size,
                    attendancePercentage: attended == null || size == 0
                        ? null
                        : 100 * attended / size,
                    presentCount: attended,
                    plannedActivities: plans.data
                        ?.where(
                          (entry) =>
                              entry.plan.status ==
                              PlannedActivityStatus.upcoming,
                        )
                        .length,
                    pendingObservations: observations.data
                        ?.where((entry) => entry.model.isDraft)
                        .length,
                    observationSubtitle: 'Private drafts',
                    onStudentsTap: widget.onStudents,
                    onAttendanceTap: widget.onAttendance,
                    onActivitiesTap: widget.onClassroomActivities,
                    onObservationsTap: widget.onObservations,
                  ),
                  const SizedBox(height: 18),
                  TeacherAiAssistantSection(
                    classroom: widget.classroom,
                    liveGeneration: true,
                    demoInsight: '',
                    onDemoApply: () {},
                    onDemoRotated: (_) {},
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader(title: 'Quick Actions'),
                  QuickActionsGrid(
                    onMarkAttendance: widget.onAttendance,
                    onViewStudents: widget.onStudents,
                    onAddDailyActivity: widget.onDailyActivity,
                    onAddObservation: widget.onObservations,
                    onManageLessonPlans: widget.onLessons,
                    onClassroomActivities: widget.onClassroomActivities,
                    onViewMonthlyReport: widget.onReport,
                    showMessages: false,
                  ),
                ],
              );
            },
          ),
        ),
      );
}
