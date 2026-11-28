import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_dark_tokens.dart';
import '../../../../core/theme/smart_nest_palette.dart';
import '../../../../core/localization/app_strings.dart';
import '../../data/firebase_classroom_operations.dart';
import '../../data/firebase_daily_activity_repository.dart';
import '../../data/firebase_teacher_attendance_repository.dart';
import '../../data/firebase_teacher_lesson_plans.dart';
import '../../data/firebase_teacher_monthly_reports.dart';
import '../../data/firebase_teacher_observations.dart';
import '../../data/firebase_teacher_repository.dart';
import '../../data/firestore_teacher_attendance_store.dart';
import '../../data/firestore_teacher_roster_source.dart';
import '../../data/firestore_daily_activity_gateway.dart';
import '../../data/teacher_live_mode.dart';
import 'firebase_teacher_roster_screen.dart';
import 'teacher_home_dashboard_screen.dart';
import 'teacher_student_list_screen.dart';
import 'teacher_daily_activities_screen.dart';
import 'teacher_lesson_plans_screen.dart';
import 'teacher_reports_screen.dart';

class TeacherMainScaffold extends StatefulWidget {
  final int initialIndex;
  final FirebaseTeacherRepository? rosterRepository;
  final FirebaseTeacherAttendanceRepository? attendanceRepository;
  final FirebaseDailyActivityRepository? dailyActivityRepository;
  final TeacherObservationsFactory? observationsFactory;
  final TeacherLessonPlansFactory? lessonPlansFactory;
  final ClassroomOperationsFactory? classroomOperationsFactory;
  final TeacherMonthlyReportsFactory? monthlyReportsFactory;

  const TeacherMainScaffold({
    super.key,
    this.initialIndex = 0,
    this.rosterRepository,
    this.attendanceRepository,
    this.dailyActivityRepository,
    this.observationsFactory,
    this.lessonPlansFactory,
    this.classroomOperationsFactory,
    this.monthlyReportsFactory,
  });

  @override
  State<TeacherMainScaffold> createState() => _TeacherMainScaffoldState();
}

class _TeacherMainScaffoldState extends State<TeacherMainScaffold> {
  late int _currentIndex;
  FirebaseTeacherRepository? _defaultRosterRepository;
  FirebaseTeacherAttendanceRepository Function(TeacherIdentity)? _attendanceForIdentity;
  FirebaseDailyActivityRepository Function(TeacherIdentity)? _dailyActivitiesForIdentity;
  TeacherObservationsFactory? _defaultObservationsFactory;
  TeacherLessonPlansFactory? _defaultLessonPlansFactory;
  ClassroomOperationsFactory? _defaultClassroomOperationsFactory;
  TeacherMonthlyReportsFactory? _defaultMonthlyReportsFactory;
  late final bool _firebaseMode;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 4);
    final auth = Firebase.apps.isEmpty ? null : FirebaseAuth.instance;
    _firebaseMode = useLiveTeacherData();
    if (_firebaseMode && auth != null) {
      final firestore = FirebaseFirestore.instance;
      _defaultMonthlyReportsFactory =
          (identity, classroomId, classroomName, rosterSize) =>
              FirebaseTeacherMonthlyReports(
                auth,
                firestore,
                identity,
                classroomId,
                classroomName,
                rosterSize,
              );
      _defaultObservationsFactory = (identity, classroomId, students) =>
          FirebaseTeacherObservations(
            firestore,
            identity,
            classroomId,
            students,
          );
      _defaultRosterRepository = FirebaseTeacherRepository(
        FirestoreTeacherRosterSource(auth, firestore),
      );
      _attendanceForIdentity = (identity) => FirebaseTeacherAttendanceRepository(
        FirestoreTeacherAttendanceStore(auth, firestore, expectedUid: identity.uid),
      );
      const origin = String.fromEnvironment(
        'SMARTNEST_TEACHER_CALLABLE_ORIGIN',
      );
      final projectId = auth.app.options.projectId;
      final base = origin.isEmpty
          ? 'https://us-central1-$projectId.cloudfunctions.net'
          : origin;
      final lessonCallable = Uri.parse('$base/mutateTeacherLessonPlan');
      final classroomCallable = Uri.parse('$base/mutateTeacherClassroom');
      _defaultClassroomOperationsFactory =
          (identity, classroomId, classroomName) => FirebaseClassroomOperations(
            auth,
            firestore,
            classroomCallable,
            identity,
            classroomId,
            classroomName,
          );
      _defaultLessonPlansFactory = (identity, classroomId, classroomName) =>
          FirebaseTeacherLessonPlans(
            auth,
            firestore,
            lessonCallable,
            identity,
            classroomId,
            classroomName,
          );
      _dailyActivitiesForIdentity = (identity) => FirebaseDailyActivityRepository(
        FirestoreDailyActivityGateway(
          auth,
          firestore,
          callable: Uri.parse('$base/mutateTeacherDailyActivity'),
          expectedUid: identity.uid,
        ),
      );
    }
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final rosterRepository =
        widget.rosterRepository ?? _defaultRosterRepository;
    if (rosterRepository != null) {
      return FirebaseTeacherRosterScreen(
        repository: rosterRepository,
        attendanceRepository: widget.attendanceRepository,
        dailyActivityRepository: widget.dailyActivityRepository,
        attendanceForIdentity: widget.attendanceRepository == null ? _attendanceForIdentity : null,
        dailyActivitiesForIdentity: widget.dailyActivityRepository == null ? _dailyActivitiesForIdentity : null,
        workflowTab: _currentIndex,
        onShowStudents: () => _onTabTapped(1),
        navigationBar: _navigationBar(context),
        observationsFactory:
            widget.observationsFactory ?? _defaultObservationsFactory,
        lessonPlansFactory:
            widget.lessonPlansFactory ?? _defaultLessonPlansFactory,
        classroomOperationsFactory:
            widget.classroomOperationsFactory ??
            _defaultClassroomOperationsFactory,
        monthlyReportsFactory:
            widget.monthlyReportsFactory ?? _defaultMonthlyReportsFactory,
      );
    }
    if (_firebaseMode) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Classroom')),
        body: const Center(child: Text('Unable to connect to Firebase.')),
      );
    }

    final List<Widget> screens = [
      TeacherHomeDashboardScreen(onNavigateTab: _onTabTapped),
      const TeacherStudentListScreen(showAppBarBackButton: false),
      const TeacherDailyActivitiesScreen(showAppBarBackButton: false),
      const TeacherLessonPlansScreen(showAppBarBackButton: false),
      const TeacherReportsScreen(showAppBarBackButton: false),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: screens),
      bottomNavigationBar: _navigationBar(context),
    );
  }

  Widget _navigationBar(BuildContext context) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: palette.card,
        border: Border(
          top: BorderSide(color: palette.border, width: 1.0),
        ),
        boxShadow: [
          BoxShadow(
            color: palette.isDark
                ? const Color(0x33000000)
                : const Color(0x0C273449),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s4,
            vertical: AppSpacing.s4,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(context, 0, Icons.home_rounded, Icons.home_outlined, 'Home'),
              _buildNavItem(context, 1, Icons.groups_rounded, Icons.groups_outlined, 'Students'),
              _buildNavItem(context, 2, Icons.palette_rounded, Icons.palette_outlined, 'Activities'),
              _buildNavItem(context, 3, Icons.menu_book_rounded, Icons.menu_book_outlined, 'Plans'),
              _buildNavItem(context, 4, Icons.analytics_rounded, Icons.analytics_outlined, 'Reports'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context,
    int index,
    IconData activeIcon,
    IconData inactiveIcon,
    String label,
  ) {
    final palette = context.palette;
    final isSelected = _currentIndex == index;
    final activeBg = palette.isDark
        ? const Color(0xFF1B2F5C)
        : palette.skyTint;
    final activeFg = palette.isDark
        ? const Color(0xFF4C8DFF)
        : palette.sky;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.chip),
      onTap: () => _onTabTapped(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? activeIcon : inactiveIcon,
              color: isSelected ? activeFg : palette.textSecondary,
              size: 22,
            ),
            const SizedBox(height: 2),
            Text(
              label.tr(context),
              style: AppTypography.caption(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? (palette.isDark ? palette.textPrimary : palette.sky)
                    : palette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
