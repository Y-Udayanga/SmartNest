import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'parent_home_dashboard_screen.dart';
import 'child_daily_activity_screen.dart';
import 'parent_events_calendar_screen.dart';
import 'parent_child_summary_screen.dart';
import 'parent_profile_screen.dart';

class ParentMainScaffold extends StatefulWidget {
  final int initialIndex;

  const ParentMainScaffold({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<ParentMainScaffold> createState() => _ParentMainScaffoldState();
}

class _ParentMainScaffoldState extends State<ParentMainScaffold> {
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
      ParentHomeDashboardScreen(onNavigateTab: _onTabTapped),
      const ChildDailyActivityScreen(showAppBarBackButton: false),
      const ParentEventsCalendarScreen(showAppBarBackButton: false),
      const ParentChildSummaryScreen(showAppBarBackButton: false),
      const ParentProfileScreen(),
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
            selectedLabelStyle: AppTextStyles.navLabel(
              color: AppColors.skyBlueDark,
              fontWeight: FontWeight.w700,
            ),
            unselectedLabelStyle: AppTextStyles.navLabel(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.palette_outlined),
                activeIcon: Icon(Icons.palette_rounded),
                label: 'Activities',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.calendar_month_outlined),
                activeIcon: Icon(Icons.calendar_month_rounded),
                label: 'Calendar',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.assessment_outlined),
                activeIcon: Icon(Icons.assessment_rounded),
                label: 'Summary',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline_rounded),
                activeIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
