import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import 'teacher_home_dashboard_screen.dart';
import 'teacher_student_list_screen.dart';
import 'teacher_daily_activities_screen.dart';
import 'teacher_lesson_plans_screen.dart';
import 'teacher_reports_screen.dart';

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

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      TeacherHomeDashboardScreen(onNavigateTab: _onTabTapped),
      const TeacherStudentListScreen(showAppBarBackButton: false),
      const TeacherDailyActivitiesScreen(showAppBarBackButton: false),
      const TeacherLessonPlansScreen(showAppBarBackButton: false),
      const TeacherReportsScreen(showAppBarBackButton: false),
    ];

    return Scaffold(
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
