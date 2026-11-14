import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/smartnest_dashboard_app_bar.dart';
import '../../../../data/mock/mock_parent_data.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/data/repositories/mock_auth_repository.dart';
import 'child_daily_activity_screen.dart';
import 'parent_child_summary_screen.dart';
import 'parent_events_calendar_screen.dart';
import 'parent_home_dashboard_screen.dart';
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
  final MockParentRepository _repo = MockParentRepository.instance;
  int _unreadNotifications = 2;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    MockAuthRepository.instance.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    MockAuthRepository.instance.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    if (mounted) setState(() {});
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  String _resolveParentName() {
    final authUser = MockAuthRepository.instance.currentUser;
    if (authUser != null && authUser.role == UserRole.parent) {
      return authUser.fullName;
    }
    return 'Kasuni Perera';
  }

  String _getTabTitle(int index) {
    switch (index) {
      case 0:
        return 'Parent Portal';
      case 1:
        return 'Daily Activities';
      case 2:
        return 'Events & Calendar';
      case 3:
        return 'Child Summary';
      case 4:
        return 'Parent Profile';
      default:
        return 'Parent Portal';
    }
  }

  String _getTabSubtitle(int index) {
    final childName = _repo.currentChild.name;
    final parentName = _resolveParentName();

    switch (index) {
      case 0:
        return '$childName • $parentName';
      case 1:
        return '$childName’s Daily Timeline';
      case 2:
        return 'Preschool Schedule & Events';
      case 3:
        return '$childName’s Learning & Growth';
      case 4:
        return parentName;
      default:
        return childName;
    }
  }

  void _showNotificationsSheet(BuildContext context) {
    setState(() {
      _unreadNotifications = 0;
    });

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (modalCtx) => Container(
        decoration: const BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Preschool Notifications',
                  style: AppTextStyles.cardTitle().copyWith(fontSize: 18),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.mintGreenLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Live Feed',
                    style: AppTextStyles.badge(color: AppColors.mintGreenDark),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildNotificationItem(
              icon: Icons.how_to_reg_rounded,
              iconColor: AppColors.mintGreenDark,
              iconBg: AppColors.mintGreenLight,
              title: 'Morning Check-in Recorded',
              message: '${_repo.currentChild.name} was checked in at 08:15 AM. Temp: 36.6°C.',
              time: '2 hours ago',
            ),
            const SizedBox(height: 12),
            _buildNotificationItem(
              icon: Icons.photo_library_outlined,
              iconColor: AppColors.skyBlueDark,
              iconBg: AppColors.skyBlueLight,
              title: 'Activity Photos Uploaded',
              message: 'Ms. Nethmi added 4 new pictures to "Creative Painting Workshop".',
              time: '3 hours ago',
            ),
            const SizedBox(height: 12),
            _buildNotificationItem(
              icon: Icons.restaurant_rounded,
              iconColor: AppColors.yellowDark,
              iconBg: AppColors.yellowLight,
              title: 'Lunch & Nutrition Update',
              message: 'Finished 100% of lunch: Lentil soup & steamed veggies.',
              time: '4 hours ago',
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.skyBlueDark,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                onPressed: () => Navigator.pop(modalCtx),
                child: Text('Close Feed', style: AppTextStyles.button(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationItem({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String message,
    required String time,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: AppTextStyles.dashboardLabel(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      time,
                      style: AppTextStyles.caption(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: AppTextStyles.caption(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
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
      appBar: SmartNestDashboardAppBar(
        role: UserRole.parent,
        title: _getTabTitle(_currentIndex),
        subtitle: _getTabSubtitle(_currentIndex),
        showNotification: true,
        unreadNotifications: _unreadNotifications,
        onNotificationTap: () => _showNotificationsSheet(context),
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
