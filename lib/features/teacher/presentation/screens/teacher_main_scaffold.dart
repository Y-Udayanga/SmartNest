import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../core/widgets/smartnest_dashboard_app_bar.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/data/repositories/mock_auth_repository.dart';
import '../widgets/teacher_notification_sheet.dart';
import 'teacher_attendance_marking_screen.dart';
import 'teacher_daily_activities_screen.dart';
import 'teacher_home_dashboard_screen.dart';
import 'teacher_lesson_plans_screen.dart';
import 'teacher_reports_screen.dart';
import 'teacher_student_list_screen.dart';

class TeacherMainScaffold extends StatefulWidget {
  final int initialIndex;

  const TeacherMainScaffold({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<TeacherMainScaffold> createState() => _TeacherMainScaffoldState();
}

class _TeacherMainScaffoldState extends State<TeacherMainScaffold> {
  late int _currentIndex;
  final MockTeacherRepository _repo = MockTeacherRepository.instance;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _repo.addListener(_onTeacherDataChanged);
    MockAuthRepository.instance.addListener(_onTeacherDataChanged);
  }

  @override
  void dispose() {
    _repo.removeListener(_onTeacherDataChanged);
    MockAuthRepository.instance.removeListener(_onTeacherDataChanged);
    super.dispose();
  }

  void _onTeacherDataChanged() {
    if (mounted) setState(() {});
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  String _getTabTitle(int index) {
    switch (index) {
      case 0:
        return 'Teacher Portal';
      case 1:
        return 'My Classroom';
      case 2:
        return 'Classroom Activities & Schedule';
      case 3:
        return 'Lesson Plan Management';
      case 4:
        return 'Monthly Classroom Report';
      default:
        return 'Teacher Portal';
    }
  }

  String _getTabSubtitle(int index) {
    final authUser = MockAuthRepository.instance.currentUser;
    final isTeacherAuth = authUser != null && authUser.role == UserRole.teacher;
    final teacherName = isTeacherAuth ? authUser.fullName : _repo.teacher.name;

    switch (index) {
      case 0:
        return '${_repo.currentClassroom.name} • $teacherName';
      case 1:
        return '${_repo.currentClassroom.name} • ${_repo.totalStudentsCount} Students';
      case 2:
        return '${_repo.currentClassroom.name} Activities';
      case 3:
        return 'Curriculum & Plans';
      case 4:
        return 'Performance & Observations';
      default:
        return teacherName;
    }
  }

  List<Widget>? _buildTabActions(BuildContext context, int index) {
    if (index == 1) {
      return [
        IconButton(
          tooltip: 'Mark Attendance',
          icon: const Icon(Icons.checklist_rtl_rounded, color: AppColors.skyBlueDark),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const TeacherAttendanceMarkingScreen(),
              ),
            );
          },
        ),
      ];
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      TeacherHomeDashboardScreen(onNavigateTab: _onTabTapped),
      const TeacherStudentListScreen(showAppBarBackButton: false, showAppBar: false),
      const TeacherDailyActivitiesScreen(showAppBarBackButton: false, showAppBar: false),
      const TeacherLessonPlansScreen(showAppBarBackButton: false, showAppBar: false),
      const TeacherReportsScreen(showAppBarBackButton: false, showAppBar: false),
    ];

    return Scaffold(
      appBar: SmartNestDashboardAppBar(
        role: UserRole.teacher,
        title: _getTabTitle(_currentIndex),
        subtitle: _getTabSubtitle(_currentIndex),
        showNotification: true,
        unreadNotifications: _repo.unreadNotificationCount,
        onNotificationTap: () => TeacherNotificationSheet.show(context),
        actions: _buildTabActions(context, _currentIndex),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          boxShadow: [
            BoxShadow(
              color: const Color(0x12273449),
              blurRadius: 18,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: _onTabTapped,
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            selectedItemColor: AppColors.skyBlueDark,
            unselectedItemColor: AppColors.textMuted,
            selectedLabelStyle: TeacherTextStyles.caption(
              color: AppColors.skyBlueDark,
              fontWeight: FontWeight.w700,
              fontSize: 11.5,
            ),
            unselectedLabelStyle: TeacherTextStyles.caption(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
              fontSize: 11.5,
            ),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.groups_outlined),
                activeIcon: Icon(Icons.groups_rounded),
                label: 'Students',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.palette_outlined),
                activeIcon: Icon(Icons.palette_rounded),
                label: 'Activities',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.menu_book_outlined),
                activeIcon: Icon(Icons.menu_book_rounded),
                label: 'Plans',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.analytics_outlined),
                activeIcon: Icon(Icons.analytics_rounded),
                label: 'Reports',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
