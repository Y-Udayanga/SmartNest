import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../data/mock/mock_parent_data.dart';
import '../widgets/today_snapshot_card.dart';
import '../widgets/quick_access_grid.dart';
import '../widgets/ai_insight_card.dart';
import '../widgets/live_activity_timeline.dart';
import '../widgets/teacher_note_card.dart';
import '../widgets/upcoming_events_preview.dart';
import 'child_daily_activity_screen.dart';
import 'child_attendance_history_screen.dart';
import 'meals_nutrition_overview_screen.dart';
import 'parent_home_activity_suggestions_screen.dart';
import 'parent_events_calendar_screen.dart';
import 'parent_fees_payment_screen.dart';

class ParentHomeDashboardScreen extends StatefulWidget {
  final Function(int)? onNavigateTab;

  const ParentHomeDashboardScreen({
    super.key,
    this.onNavigateTab,
  });

  @override
  State<ParentHomeDashboardScreen> createState() => _ParentHomeDashboardScreenState();
}

class _ParentHomeDashboardScreenState extends State<ParentHomeDashboardScreen> {
  final repo = MockParentRepository.instance;
  int _unreadNotifications = 2;

  void _refreshDashboard() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final currentChild = repo.currentChild;
    final activities = repo.dailyActivities;
    final topInsight = repo.aiInsights.first;
    final events = repo.upcomingEvents;

    final quickAccessItems = [
      QuickAccessItem(
        title: 'Daily Activities',
        badgeText: '${activities.length}',
        badgeColor: AppColors.skyBlueDark,
        badgeTextColor: Colors.white,
        icon: Icons.palette_outlined,
        iconColor: AppColors.skyBlueDark,
        iconBgColor: AppColors.skyBlueLight,
        onTap: () {
          if (widget.onNavigateTab != null) {
            widget.onNavigateTab!(1); // Go to Activities tab in bottom nav
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChildDailyActivityScreen(showAppBarBackButton: true)),
            );
          }
        },
      ),
      QuickAccessItem(
        title: 'Attendance',
        badgeText: '${repo.attendanceRatePercentage.toStringAsFixed(0)}%',
        badgeColor: AppColors.mintGreenDark,
        badgeTextColor: Colors.white,
        icon: Icons.how_to_reg_outlined,
        iconColor: AppColors.mintGreenDark,
        iconBgColor: AppColors.mintGreenLight,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ChildAttendanceHistoryScreen(showAppBarBackButton: true)),
          );
        },
      ),
      QuickAccessItem(
        title: 'Meals & Diet',
        badgeText: '4 Meals',
        badgeColor: AppColors.yellowDark,
        badgeTextColor: Colors.white,
        icon: Icons.restaurant_menu_outlined,
        iconColor: AppColors.yellowDark,
        iconBgColor: AppColors.yellowLight,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MealsNutritionOverviewScreen(showAppBarBackButton: true)),
          );
        },
      ),
      QuickAccessItem(
        title: 'Events & Trips',
        badgeText: '${events.length}',
        badgeColor: AppColors.lavenderDark,
        badgeTextColor: Colors.white,
        icon: Icons.event_note_outlined,
        iconColor: AppColors.lavenderDark,
        iconBgColor: AppColors.lavenderLight,
        onTap: () {
          if (widget.onNavigateTab != null) {
            widget.onNavigateTab!(2); // Go to Calendar tab in bottom nav
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ParentEventsCalendarScreen(showAppBarBackButton: true)),
            );
          }
        },
      ),
      QuickAccessItem(
        title: 'Fees & Invoices',
        badgeText: '1 Due',
        badgeColor: AppColors.peachDark,
        badgeTextColor: Colors.white,
        icon: Icons.receipt_long_outlined,
        iconColor: AppColors.peachDark,
        iconBgColor: AppColors.peachLight,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ParentFeesPaymentScreen(showAppBarBackButton: true)),
          );
        },
      ),
      QuickAccessItem(
        title: 'Home Play',
        badgeText: 'AI 3',
        badgeColor: AppColors.lavenderDark,
        badgeTextColor: Colors.white,
        icon: Icons.auto_awesome_outlined,
        iconColor: AppColors.lavenderDark,
        iconBgColor: AppColors.lavenderLight,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ParentHomeActivitySuggestionsScreen(showAppBarBackButton: true)),
          );
        },
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.skyBlueDark,
          onRefresh: () async {
            await Future.delayed(const Duration(milliseconds: 600));
            _refreshDashboard();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top App Bar / Welcoming Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Good Morning ☀️',
                                style: AppTextStyles.caption(
                                  color: AppColors.textSecondary,
                                ).copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primarySkyBlue.withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'SmartNest',
                                  style: AppTextStyles.badge(
                                    color: AppColors.skyBlueDark,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Mr. & Mrs. Perera',
                            style: AppTextStyles.screenTitle().copyWith(fontSize: 24),
                          ),
                        ],
                      ),
                    ),
                    // Notification Bell with badge
                    InkWell(
                      onTap: _showNotificationsSheet,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.cardBorder),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0A273449),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Icon(
                              Icons.notifications_none_rounded,
                              size: 24,
                              color: AppColors.primaryText,
                            ),
                            if (_unreadNotifications > 0)
                              Positioned(
                                top: -2,
                                right: -2,
                                child: Container(
                                  width: 9,
                                  height: 9,
                                  decoration: const BoxDecoration(
                                    color: AppColors.error,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Hero Today's Snapshot Card
                TodaySnapshotCard(
                  child: currentChild,
                  onChildChanged: _refreshDashboard,
                ),

                const SizedBox(height: 24),

                // Quick Access Shortcuts Grid
                SectionHeader(
                  title: 'Quick Access',
                  subtitle: 'Explore daily preschool logs & services',
                  icon: Icons.grid_view_rounded,
                ),
                const SizedBox(height: 10),
                QuickAccessGrid(items: quickAccessItems),

                const SizedBox(height: 24),

                // AI Simulated Insight Card
                SectionHeader(
                  title: 'Smart Learning Insights',
                  subtitle: 'Simulated AI observations tailored for ${currentChild.name}',
                  icon: Icons.auto_awesome_rounded,
                  iconColor: AppColors.lavenderDark,
                ),
                const SizedBox(height: 8),
                AiInsightCard(
                  insight: topInsight,
                  onFavoriteToggle: () {
                    setState(() {
                      repo.toggleInsightFavorite(topInsight.id);
                    });
                  },
                  onViewAll: _showAllInsightsDialog,
                ),

                const SizedBox(height: 24),

                // Teacher Note for Today
                SectionHeader(
                  title: 'Note from ${currentChild.teacherName}',
                  subtitle: 'Daily communication from Little Explorers room',
                  icon: Icons.chat_bubble_outline_rounded,
                  iconColor: AppColors.peachDark,
                ),
                const SizedBox(height: 8),
                TeacherNoteCard(
                  teacherName: currentChild.teacherName,
                  className: currentChild.className,
                  note: repo.todayTeacherNote,
                ),

                const SizedBox(height: 24),

                // Live Classroom Activities
                SectionHeader(
                  title: 'Today’s Activities',
                  subtitle: '${activities.length} sessions logged today',
                  actionText: 'View All',
                  icon: Icons.timeline_rounded,
                  onActionTap: () {
                    if (widget.onNavigateTab != null) {
                      widget.onNavigateTab!(1);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ChildDailyActivityScreen(showAppBarBackButton: true),
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(height: 8),
                LiveActivityTimeline(
                  activities: activities,
                  onViewAll: () {
                    if (widget.onNavigateTab != null) {
                      widget.onNavigateTab!(1);
                    }
                  },
                ),

                const SizedBox(height: 24),

                // Upcoming Preschool Events Preview
                SectionHeader(
                  title: 'Preschool Events',
                  subtitle: 'Mark your family calendar',
                  actionText: 'Calendar',
                  icon: Icons.event_available_rounded,
                  onActionTap: () {
                    if (widget.onNavigateTab != null) {
                      widget.onNavigateTab!(2);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ParentEventsCalendarScreen(showAppBarBackButton: true),
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(height: 8),
                UpcomingEventsPreview(
                  events: events,
                  onViewCalendar: () {
                    if (widget.onNavigateTab != null) {
                      widget.onNavigateTab!(2);
                    }
                  },
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showNotificationsSheet() {
    setState(() {
      _unreadNotifications = 0;
    });

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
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
                Text('Preschool Notifications', style: AppTextStyles.cardTitle().copyWith(fontSize: 18)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.mintGreenLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('Live Feed', style: AppTextStyles.badge(color: AppColors.mintGreenDark)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildNotificationItem(
              icon: Icons.how_to_reg_rounded,
              iconColor: AppColors.mintGreenDark,
              iconBg: AppColors.mintGreenLight,
              title: 'Morning Check-in Recorded',
              message: 'Amaya was checked in at 08:15 AM by Mrs. Perera. Temp: 36.6°C.',
              time: '2 hours ago',
            ),
            const SizedBox(height: 12),
            _buildNotificationItem(
              icon: Icons.photo_library_outlined,
              iconColor: AppColors.skyBlueDark,
              iconBg: AppColors.skyBlueLight,
              title: 'Activity Photos Uploaded',
              message: 'Ms. Nethmi added 4 new pictures to "Sensory Finger Painting".',
              time: '3 hours ago',
            ),
            const SizedBox(height: 12),
            _buildNotificationItem(
              icon: Icons.restaurant_rounded,
              iconColor: AppColors.yellowDark,
              iconBg: AppColors.yellowLight,
              title: 'Lunch Completed',
              message: 'Amaya enjoyed steamed jasmine rice & pumpkin dhal (100% finished).',
              time: '12:30 PM',
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Mark All as Read'),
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
        color: AppColors.backgroundCream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(title, style: AppTextStyles.dashboardLabel(fontSize: 13)),
                    Text(time, style: AppTextStyles.caption(fontSize: 11)),
                  ],
                ),
                const SizedBox(height: 3),
                Text(message, style: AppTextStyles.caption(color: AppColors.primaryText)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAllInsightsDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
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
            Text('All AI Learning Insights (Simulated)', style: AppTextStyles.cardTitle().copyWith(fontSize: 18)),
            const SizedBox(height: 4),
            Text('Simulated observations from SmartNest nursery assistant', style: AppTextStyles.caption()),
            const SizedBox(height: 16),
            ...repo.aiInsights.map((insight) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundCream,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(insight.iconEmoji, style: const TextStyle(fontSize: 20)),
                          const SizedBox(width: 8),
                          Expanded(child: Text(insight.title, style: AppTextStyles.cardTitle(fontSize: 15))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(insight.observation, style: AppTextStyles.body(fontSize: 13)),
                      const SizedBox(height: 6),
                      Text('💡 Home tip: ${insight.recommendation}', style: AppTextStyles.caption(color: AppColors.lavenderDark)),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
