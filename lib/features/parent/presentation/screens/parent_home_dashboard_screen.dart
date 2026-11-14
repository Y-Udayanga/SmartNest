import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dashboard_states.dart';
import '../../../../core/widgets/section_header.dart';
import '../../data/parent_module_environment.dart';
import '../session/parent_live_gate.dart';
import '../../../auth/data/repositories/mock_auth_repository.dart';
import '../../data/dashboard/parent_dashboard_controller.dart';
import '../../data/models/parent_dashboard_snapshot.dart';
import '../session/parent_child_scope.dart';
import '../session/parent_child_selection.dart';
import '../session/parent_child_view_sync.dart';
import '../widgets/welcome_header.dart';
import '../widgets/today_snapshot_card.dart';
import '../widgets/today_overview_section.dart';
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
import 'parent_child_summary_screen.dart';
import 'parent_profile_screen.dart';
import '../../../ai/data/models/ai_feature_type.dart';
import '../../../ai/presentation/navigation/ai_feature_pages.dart';
import '../../../ai/presentation/screens/ai_assistant_home_screen.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../communication/presentation/screens/conversation_inbox_screen.dart';
import '../../../communication/presentation/screens/chat_detail_screen.dart';

class ParentHomeDashboardScreen extends StatefulWidget {
  final Function(int)? onNavigateTab;
  final ParentDashboardController? dashboard;

  const ParentHomeDashboardScreen({
    super.key,
    this.onNavigateTab,
    this.dashboard,
  });

  @override
  State<ParentHomeDashboardScreen> createState() =>
      _ParentHomeDashboardScreenState();
}

class _ParentHomeDashboardScreenState extends State<ParentHomeDashboardScreen>
    with ParentChildViewSync {
  int _unreadNotifications = 2;

  @override
  void initState() {
    super.initState();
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

  void _refreshDashboard() {
    setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindDashboard();
  }

  @override
  void onParentChildChanged() {
    _bindDashboard();
    super.onParentChildChanged();
  }

  void _bindDashboard() {
    final dashboard = widget.dashboard;
    if (dashboard == null || !mounted) return;
    dashboard.watch(ParentChildScope.readOf(context)?.dashboardSubject);
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = widget.dashboard;
    if (dashboard == null) return _buildReady(context, null);
    return AnimatedBuilder(
      animation: dashboard,
      builder: (context, _) => _buildLive(context, dashboard.snapshot),
    );
  }

  Widget _buildLive(BuildContext context, ParentDashboardSnapshot snapshot) {
    if (snapshot.isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundCream,
        body: AppLoadingIndicator(
          key: Key('parent_dashboard_loading'),
          message: 'Loading today’s records',
        ),
      );
    }
    if (snapshot.isPermissionDenied) {
      return Scaffold(
        backgroundColor: AppColors.backgroundCream,
        body: AppErrorState(
          key: const Key('parent_dashboard_denied'),
          title: 'Dashboard unavailable',
          message: snapshot.message,
        ),
      );
    }
    if (snapshot.isFailure) {
      return Scaffold(
        backgroundColor: AppColors.backgroundCream,
        body: AppErrorState(
          key: const Key('parent_dashboard_failure'),
          title: 'Dashboard unavailable',
          message: snapshot.message,
          onRetry: () => widget.dashboard?.watch(
            ParentChildScope.readOf(context)?.dashboardSubject,
            force: true,
          ),
        ),
      );
    }
    return _buildReady(context, snapshot);
  }

  Widget _buildReady(BuildContext context, ParentDashboardSnapshot? live) {
    final demo = ParentModuleEnvironment.instance.demoCatalog;
    if (live == null && demo == null) {
      return const ParentLiveDisconnected(
        gateKey: 'parent_dashboard_disconnected',
        title: 'Dashboard is not connected',
      );
    }
    final currentChild = ParentChildSelection.childOf(context);
    final activities = live != null
        ? live.activities
        : ParentChildSelection.isDemoCatalogChild(currentChild.id)
        ? demo!.dailyActivities
        : demo!.dailyActivities
              .where((activity) => activity.childId == currentChild.id)
              .toList();
    final topInsight = live == null ? demo!.aiInsights.first : null;
    final events = live != null ? live.events : demo!.upcomingEvents;

    // 4 Overview Cards for Section C
    final todayOverviewCards = [
      OverviewCardData(
        title: 'Attendance',
        summary: live == null
            ? 'Present • In at 8:15 AM (36.6°C)'
            : live.attendanceSummary,
        actionLabel: 'Log',
        icon: Icons.how_to_reg_rounded,
        iconColor: AppColors.mintGreenDark,
        iconBgColor: AppColors.mintGreenLight,
        cardBorderColor: AppColors.secondaryMintGreen,
        onAction: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ChildAttendanceHistoryScreen(
                showAppBarBackButton: true,
              ),
            ),
          );
        },
      ),
      OverviewCardData(
        title: "Today's Meals",
        summary: live == null
            ? 'Lunch 100% finished • 710ml water'
            : 'Published meals open from the menu',
        actionLabel: 'Menu',
        icon: Icons.restaurant_rounded,
        iconColor: AppColors.yellowDark,
        iconBgColor: AppColors.yellowLight,
        cardBorderColor: AppColors.softYellow,
        onAction: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const MealsNutritionOverviewScreen(
                showAppBarBackButton: true,
              ),
            ),
          );
        },
      ),
      OverviewCardData(
        title: 'Activities',
        summary: live == null
            ? '5 sessions • Next: Afternoon Rest'
            : live.activitySummary,
        actionLabel: 'Timeline',
        icon: Icons.palette_rounded,
        iconColor: AppColors.skyBlueDark,
        iconBgColor: AppColors.skyBlueLight,
        cardBorderColor: AppColors.primarySkyBlue,
        onAction: () {
          if (widget.onNavigateTab != null) {
            widget.onNavigateTab!(1);
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    const ChildDailyActivityScreen(showAppBarBackButton: true),
              ),
            );
          }
        },
      ),
      OverviewCardData(
        title: 'Preschool Events',
        summary: live == null
            ? 'Spring Garden Day • In 2 days'
            : live.eventSummary,
        actionLabel: 'Calendar',
        icon: Icons.event_note_rounded,
        iconColor: AppColors.lavenderDark,
        iconBgColor: AppColors.lavenderLight,
        cardBorderColor: AppColors.lavender,
        onAction: () {
          if (widget.onNavigateTab != null) {
            widget.onNavigateTab!(2);
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ParentEventsCalendarScreen(
                  showAppBarBackButton: true,
                ),
              ),
            );
          }
        },
      ),
    ];

    // 7 Quick Action Items for Section E
    final quickAccessItems = [
      QuickAccessItem(
        title: 'Teacher Chat',
        badgeText: 'Messages',
        badgeColor: AppColors.skyBlueDark,
        badgeTextColor: Colors.white,
        icon: Icons.forum_outlined,
        iconColor: AppColors.skyBlueDark,
        iconBgColor: AppColors.skyBlueLight,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  const ConversationInboxScreen(initialRole: UserRole.parent),
            ),
          );
        },
      ),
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
            widget.onNavigateTab!(1);
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    const ChildDailyActivityScreen(showAppBarBackButton: true),
              ),
            );
          }
        },
      ),
      QuickAccessItem(
        title: 'Attendance',
        badgeText: live == null
            ? '${demo!.attendanceRatePercentage.toStringAsFixed(0)}%'
            : 'Record',
        badgeColor: AppColors.mintGreenDark,
        badgeTextColor: Colors.white,
        icon: Icons.how_to_reg_outlined,
        iconColor: AppColors.mintGreenDark,
        iconBgColor: AppColors.mintGreenLight,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ChildAttendanceHistoryScreen(
                showAppBarBackButton: true,
              ),
            ),
          );
        },
      ),
      QuickAccessItem(
        title: 'Meals & Diet',
        badgeText: live == null ? '4 Meals' : 'Menu',
        badgeColor: AppColors.yellowDark,
        badgeTextColor: Colors.white,
        icon: Icons.restaurant_menu_outlined,
        iconColor: AppColors.yellowDark,
        iconBgColor: AppColors.yellowLight,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const MealsNutritionOverviewScreen(
                showAppBarBackButton: true,
              ),
            ),
          );
        },
      ),
      QuickAccessItem(
        title: 'Home Play',
        badgeText: live == null ? 'AI 3' : 'Live',
        badgeColor: AppColors.lavenderDark,
        badgeTextColor: Colors.white,
        icon: Icons.auto_awesome_outlined,
        iconColor: AppColors.lavenderDark,
        iconBgColor: AppColors.lavenderLight,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ParentHomeActivitySuggestionsScreen(
                showAppBarBackButton: true,
              ),
            ),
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
            widget.onNavigateTab!(2);
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ParentEventsCalendarScreen(
                  showAppBarBackButton: true,
                ),
              ),
            );
          }
        },
      ),
      QuickAccessItem(
        title: 'Fees & Invoices',
        badgeText: live == null ? '1 Due' : 'Fees',
        badgeColor: AppColors.peachDark,
        badgeTextColor: Colors.white,
        icon: Icons.receipt_long_outlined,
        iconColor: AppColors.peachDark,
        iconBgColor: AppColors.peachLight,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  const ParentFeesPaymentScreen(showAppBarBackButton: true),
            ),
          );
        },
      ),
      QuickAccessItem(
        title: 'Child Summary',
        badgeText: 'Report',
        badgeColor: AppColors.skyBlueDark,
        badgeTextColor: Colors.white,
        icon: Icons.assessment_outlined,
        iconColor: AppColors.skyBlueDark,
        iconBgColor: AppColors.skyBlueLight,
        onTap: () {
          if (widget.onNavigateTab != null) {
            widget.onNavigateTab!(3);
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    const ParentChildSummaryScreen(showAppBarBackButton: true),
              ),
            );
          }
        },
      ),
      QuickAccessItem(
        title: 'AI Buddy',
        badgeText: 'Demo',
        badgeColor: AppColors.lavenderDark,
        badgeTextColor: Colors.white,
        icon: Icons.auto_awesome_outlined,
        iconColor: AppColors.lavenderDark,
        iconBgColor: AppColors.lavenderLight,
        onTap: () => openAIHome(context),
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.skyBlueDark,
          onRefresh: () async {
            final dashboard = widget.dashboard;
            if (dashboard != null) {
              dashboard.watch(
                ParentChildScope.readOf(context)?.dashboardSubject,
                force: true,
              );
              return;
            }
            await Future.delayed(const Duration(milliseconds: 600));
            _refreshDashboard();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // A. Welcome Header with animated preschool illustration background
                WelcomeHeader(
                  childName: currentChild.name,
                  guardianName:
                      MockAuthRepository.instance.currentUser?.fullName,
                  avatarEmoji:
                      MockAuthRepository.instance.currentUser?.avatarEmoji,
                  unreadCount: _unreadNotifications,
                  onNotificationTap: _showNotificationsSheet,
                  onProfileTap: () {
                    if (widget.onNavigateTab != null) {
                      widget.onNavigateTab!(4);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ParentProfileScreen(),
                        ),
                      );
                    }
                  },
                ),

                const SizedBox(height: 18),

                // B. Child Profile Card with interactive switcher
                TodaySnapshotCard(
                  child: currentChild,
                  onChildChanged: _refreshDashboard,
                  useLiveSummaries: live != null,
                  liveAttendance: live?.todayAttendance,
                ),

                const SizedBox(height: 24),

                // C. Today's Overview (Attendance, Meals, Activities, Events)
                SectionHeader(
                  title: 'Today’s Overview',
                  subtitle:
                      'Real-time summary of ${currentChild.name}’s preschool day',
                  icon: Icons.dashboard_customize_rounded,
                  iconColor: AppColors.skyBlueDark,
                ),
                const SizedBox(height: 10),
                TodayOverviewSection(cards: todayOverviewCards),

                const SizedBox(height: 24),

                // E. Quick Actions Grid (7 direct parent actions)
                SectionHeader(
                  title: 'Quick Actions',
                  subtitle: 'Shortcuts to all parent modules and records',
                  icon: Icons.grid_view_rounded,
                ),
                const SizedBox(height: 10),
                QuickAccessGrid(items: quickAccessItems),

                const SizedBox(height: 24),

                // Dedicated Parent AI Section (Coach, Activity Generator, Story Generator, Recommendations)
                _buildParentAiSection(context, currentChild.name),

                const SizedBox(height: 24),

                if (live == null && topInsight != null) ...[
                  SectionHeader(
                    title: 'SmartNest AI Insight',
                    subtitle: 'Simulated developmental observation & home tip',
                    icon: Icons.auto_awesome_rounded,
                    iconColor: AppColors.lavenderDark,
                  ),
                  const SizedBox(height: 8),
                  AiInsightCard(
                    insight: topInsight,
                    onFavoriteToggle: () {
                      setState(() {
                        demo?.toggleInsightFavorite(topInsight.id);
                      });
                    },
                    onViewAll: _showAllInsightsDialog,
                  ),
                  const SizedBox(height: 24),
                ],

                // F. Teacher Updates
                SectionHeader(
                  title: 'Teacher Update',
                  subtitle:
                      'Daily communication from ${currentChild.className}',
                  icon: Icons.chat_bubble_outline_rounded,
                  iconColor: AppColors.peachDark,
                ),
                const SizedBox(height: 8),
                TeacherNoteCard(
                  teacherName: currentChild.teacherName,
                  className: currentChild.className,
                  note: live != null
                      ? (live.teacherNote ??
                            'No teacher note has been published today.')
                      : ParentChildSelection.isDemoCatalogChild(currentChild.id)
                      ? demo!.todayTeacherNote
                      : 'Teacher updates will appear here when the nursery publishes them.',
                ),

                const SizedBox(height: 24),

                // D. Today's Activity Preview Timeline
                SectionHeader(
                  title: 'Today’s Activity Timeline',
                  subtitle: live != null
                      ? (activities.isEmpty
                            ? 'No published activities today'
                            : '${activities.length} published sessions today')
                      : '${activities.length} planned preschool sessions today',
                  actionText: 'View All Activities',
                  icon: Icons.timeline_rounded,
                  onActionTap: () {
                    if (widget.onNavigateTab != null) {
                      widget.onNavigateTab!(1);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ChildDailyActivityScreen(
                            showAppBarBackButton: true,
                          ),
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(height: 8),
                if (live != null && activities.isEmpty)
                  const Text(
                    'No published activities today.',
                    key: Key('parent_dashboard_activities_empty'),
                  ),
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
                          builder: (_) => const ParentEventsCalendarScreen(
                            showAppBarBackButton: true,
                          ),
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
                if (live != null) ...[
                  const SizedBox(height: 24),
                  const SectionHeader(
                    title: 'Announcements',
                    subtitle: 'Published notices for this classroom',
                    icon: Icons.campaign_outlined,
                  ),
                  const SizedBox(height: 8),
                  if (live.announcements.isEmpty)
                    const Text(
                      'No published announcements.',
                      key: Key('parent_dashboard_announcements_empty'),
                    )
                  else
                    for (final item in live.announcements)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          item.title,
                          key: Key('parent_announcement_${item.id}'),
                        ),
                      ),
                ],

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildParentAiSection(BuildContext context, String childName) {
    final aiTools = [
      _AiEntryItem(
        title: 'AI Parent Coach',
        description: 'Personalized guidance, developmental milestones & tips',
        badge: 'Coach',
        icon: Icons.psychology_alt_rounded,
        iconColor: AppColors.lavenderDark,
        bgColor: AppColors.lavenderLight,
        borderColor: AppColors.lavender,
        onTap: () => openAIFeaturePage(context, AIFeatureType.parentCoaching),
      ),
      _AiEntryItem(
        title: 'Activity Generator',
        description: 'Tailored sensory, outdoor & home preschool activities',
        badge: 'Activities',
        icon: Icons.extension_rounded,
        iconColor: AppColors.skyBlueDark,
        bgColor: AppColors.skyBlueLight,
        borderColor: AppColors.primarySkyBlue,
        onTap: () =>
            openAIFeaturePage(context, AIFeatureType.activityGeneration),
      ),
      _AiEntryItem(
        title: 'Story Generator',
        description: 'Magical bedtime stories starring $childName',
        badge: 'Stories',
        icon: Icons.auto_stories_rounded,
        iconColor: AppColors.peachDark,
        bgColor: AppColors.peachLight,
        borderColor: AppColors.accentPeach,
        onTap: () => openAIFeaturePage(context, AIFeatureType.storyGeneration),
      ),
      _AiEntryItem(
        title: 'AI Recommendations',
        description: 'Smart insights, curated routines & tailored suggestions',
        badge: 'Explore',
        icon: Icons.lightbulb_rounded,
        iconColor: AppColors.mintGreenDark,
        bgColor: AppColors.mintGreenLight,
        borderColor: AppColors.secondaryMintGreen,
        onTap: () => openAIHome(context),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'SmartNest AI Assistant',
          subtitle: 'Empowering $childName’s development with generative AI',
          icon: Icons.auto_awesome_rounded,
          iconColor: AppColors.lavenderDark,
          actionText: 'Explore AI',
          onActionTap: () => openAIHome(context),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final isSmall = constraints.maxWidth < 360;
            return GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              itemCount: aiTools.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: isSmall ? 1.05 : 1.25,
              ),
              itemBuilder: (context, index) {
                final tool = aiTools[index];
                return InkWell(
                  onTap: tool.onTap,
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: tool.borderColor.withValues(alpha: 0.4),
                        width: 1.2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x08273449),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: tool.bgColor,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                tool.icon,
                                size: 18,
                                color: tool.iconColor,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: tool.bgColor.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                tool.badge,
                                style: AppTextStyles.dashboardLabel(
                                  color: tool.iconColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tool.title,
                              style: AppTextStyles.cardTitle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tool.description,
                              style: AppTextStyles.caption(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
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
                Text(
                  'Preschool Notifications',
                  style: AppTextStyles.cardTitle().copyWith(fontSize: 18),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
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
              icon: Icons.forum_rounded,
              iconColor: AppColors.skyBlueDark,
              iconBg: AppColors.skyBlueLight,
              title: 'New Message from Ms. Nethmi',
              message: 'Amaya is enjoying story time with puppet characters...',
              time: '10:30 AM',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ChatDetailScreen(
                      conversationId: 'conv_amaya_nethmi',
                      forcedViewerRole: UserRole.parent,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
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
              message: 'Ms. Nethmi added 4 new pictures to "Creative Painting Workshop".',
              time: '3 hours ago',
            ),
            const SizedBox(height: 12),
            _buildNotificationItem(
              icon: Icons.restaurant_rounded,
              iconColor: AppColors.yellowDark,
              iconBg: AppColors.yellowLight,
              title: 'Lunch Completed',
              message: 'Amaya enjoyed steamed organic lunch & fruit wedges (100% finished).',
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
    VoidCallback? onTap,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String message,
    required String time,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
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
                      Text(
                        title,
                        style: AppTextStyles.dashboardLabel(fontSize: 13),
                      ),
                      Text(time, style: AppTextStyles.caption(fontSize: 11)),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    message,
                    style: AppTextStyles.caption(color: AppColors.primaryText),
                  ),
                ],
              ),
            ),
          ],
        ),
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
            Text(
              'All AI Learning Insights (Simulated)',
              style: AppTextStyles.cardTitle().copyWith(fontSize: 18),
            ),
            const SizedBox(height: 4),
            Text(
              'Simulated observations from SmartNest nursery assistant',
              style: AppTextStyles.caption(),
            ),
            const SizedBox(height: 16),
            ...(ParentModuleEnvironment.instance.demoCatalog?.aiInsights ??
                    const [])
                .map((insight) {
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
                              Text(
                                insight.iconEmoji,
                                style: const TextStyle(fontSize: 20),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  insight.title,
                                  style: AppTextStyles.cardTitle(fontSize: 15),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            insight.observation,
                            style: AppTextStyles.body(fontSize: 13),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '💡 Home tip: ${insight.recommendation}',
                            style: AppTextStyles.caption(
                              color: AppColors.lavenderDark,
                            ),
                          ),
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

class _AiEntryItem {
  final String title;
  final String description;
  final String badge;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final Color borderColor;
  final VoidCallback onTap;

  const _AiEntryItem({
    required this.title,
    required this.description,
    required this.badge,
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.borderColor,
    required this.onTap,
  });
}
