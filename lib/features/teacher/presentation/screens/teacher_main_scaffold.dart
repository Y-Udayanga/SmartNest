import '../../../ai/presentation/screens/ai_chatbot_screen.dart';
import '../../../../core/widgets/dashboard_footer.dart';
import '../../../../l10n/app_localizations.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/smartnest_dashboard_app_bar.dart';
import '../../../auth/data/models/user_role.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dark_tokens.dart';
import '../../../../core/theme/teacher_text_styles.dart';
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
import '../../../../core/theme/smart_nest_palette.dart';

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
  FirebaseTeacherAttendanceRepository Function(TeacherIdentity)?
  _attendanceForIdentity;
  FirebaseDailyActivityRepository Function(TeacherIdentity)?
  _dailyActivitiesForIdentity;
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
      _attendanceForIdentity = (identity) =>
          FirebaseTeacherAttendanceRepository(
            FirestoreTeacherAttendanceStore(
              auth,
              firestore,
              expectedUid: identity.uid,
            ),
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
      _dailyActivitiesForIdentity = (identity) =>
          FirebaseDailyActivityRepository(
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
        attendanceForIdentity: widget.attendanceRepository == null
            ? _attendanceForIdentity
            : null,
        dailyActivitiesForIdentity: widget.dailyActivityRepository == null
            ? _dailyActivitiesForIdentity
            : null,
        workflowTab: _currentIndex,
        onShowStudents: () => _onTabTapped(1),
        navigationBar: DashboardFooter(navigation: _navigationBar()),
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
        floatingActionButton: const AIChatbotButton(),
        appBar: const SmartNestDashboardAppBar(
          role: UserRole.teacher,
          title: 'Teacher Portal',
        ),
        bottomNavigationBar: DashboardFooter(navigation: _navigationBar()),
        body: const Center(child: Text('Unable to connect to Firebase.')),
      );
    }

    final List<Widget> screens = [
      TeacherHomeDashboardScreen(onNavigateTab: _onTabTapped),
      const TeacherStudentListScreen(
        showAppBarBackButton: false,
        showAppBar: false,
      ),
      const TeacherDailyActivitiesScreen(
        showAppBarBackButton: false,
        showAppBar: false,
      ),
      const TeacherLessonPlansScreen(
        showAppBarBackButton: false,
        showAppBar: false,
      ),
      const TeacherReportsScreen(
        showAppBarBackButton: false,
        showAppBar: false,
      ),
    ];

    final l10n = AppLocalizations.of(context);
    final titles = [
      l10n?.teacherDashboardTitle ?? 'Teacher Portal',
      l10n?.classroomOverview ?? 'My Classroom',
      l10n?.navActivities ?? 'Activities',
      l10n?.lessonPlansTitle ?? 'Lesson Planner',
      l10n?.monthlySummary ?? 'Monthly Classroom Report',
    ];

    return Scaffold(
      floatingActionButton: const AIChatbotButton(),
      appBar: SmartNestDashboardAppBar(
        role: UserRole.teacher,
        title: titles[_currentIndex],
        subtitle: const [
          'Teaching Dashboard',
          'Student Profiles & Records',
          'Classroom Activities & Schedule',
          'Lesson Plan Management',
          'Reports & Analytics',
        ][_currentIndex],
      ),
      body: IndexedStack(index: _currentIndex, children: screens),
      bottomNavigationBar: DashboardFooter(navigation: _navigationBar(l10n)),
    );
  }

  Widget _navigationBar([AppLocalizations? l10n]) {
    l10n ??= AppLocalizations.of(context);
    return Container(
        decoration: BoxDecoration(
          color: context.palette.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          boxShadow: [
            BoxShadow(
              color: Color(0x1A000000),
              blurRadius: 12,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: _onTabTapped,
            type: BottomNavigationBarType.fixed,
            backgroundColor: context.palette.card,
            selectedItemColor: AppColors.skyBlueDark,
            unselectedItemColor: context.palette.textMuted,
            selectedLabelStyle: TeacherTextStyles.caption(
              color: AppColors.skyBlueDark,
              fontWeight: FontWeight.w700,
              fontSize: 11.5,
            ),
            unselectedLabelStyle: TeacherTextStyles.caption(
              color: context.palette.textMuted,
              fontWeight: FontWeight.w500,
              fontSize: 11.5,
            ),
            items: [
              BottomNavigationBarItem(
                icon: const Icon(Icons.home_outlined),
                activeIcon: const Icon(Icons.home_rounded),
                label: l10n?.navHome ?? 'Home',
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.groups_outlined),
                activeIcon: const Icon(Icons.groups_rounded),
                label: l10n?.students ?? 'Students',
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.palette_outlined),
                activeIcon: const Icon(Icons.palette_rounded),
                label: l10n?.navActivities ?? 'Activities',
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.menu_book_outlined),
                activeIcon: const Icon(Icons.menu_book_rounded),
                label: l10n?.lessonPlansTitle ?? 'Plans',
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.analytics_outlined),
                activeIcon: const Icon(Icons.analytics_rounded),
                label: l10n?.reports ?? 'Reports',
              ),
            ],
          ),
        ),
      );
  }
}
