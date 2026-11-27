import 'package:flutter/material.dart';

import '../../../../core/widgets/parent_page_scroll_view.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dashboard_states.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/parent_module_environment.dart';
import '../session/parent_live_gate.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../notification/presentation/screens/notification_inbox_screen.dart';
import '../../data/dashboard/parent_dashboard_controller.dart';
import '../../data/models/parent_dashboard_snapshot.dart';
import '../session/parent_child_scope.dart';
import '../session/parent_child_selection.dart';
import '../session/parent_child_view_sync.dart';
import '../widgets/welcome_header.dart';
import '../widgets/today_snapshot_card.dart';
import '../widgets/today_overview_section.dart';
import '../widgets/quick_access_grid.dart';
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
import '../../../ai/domain/ai_account_session.dart';
import '../../../ai/domain/parent_ai_context.dart';
import '../../../ai/presentation/controllers/ai_controller.dart';
import '../../../ai/presentation/screens/ai_assistant_home_screen.dart';
import '../../../ai/presentation/widgets/parent_ai_assistant_section.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../communication/presentation/screens/conversation_inbox_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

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
  final int _unreadNotifications = 0;

  @override
  void initState() {
    super.initState();
    AuthRepositoryProvider.instance.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    AuthRepositoryProvider.instance.removeListener(_onAuthChanged);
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
      return Scaffold(
        backgroundColor: context.palette.background,
        body: AppLoadingIndicator(
          key: Key('parent_dashboard_loading'),
          message: 'Loading today’s records',
        ),
      );
    }
    if (snapshot.isPermissionDenied) {
      return Scaffold(
        backgroundColor: context.palette.background,
        body: AppErrorState(
          key: const Key('parent_dashboard_denied'),
          title: 'Dashboard unavailable',
          message: snapshot.message,
        ),
      );
    }
    if (snapshot.isFailure) {
      return Scaffold(
        backgroundColor: context.palette.background,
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
    final l10n = AppLocalizations.of(context);
    final currentChild = ParentChildSelection.childOf(context);
    final activities = live != null
        ? live.activities
        : ParentChildSelection.isDemoCatalogChild(currentChild.id)
        ? demo!.dailyActivities
        : demo!.dailyActivities
              .where((activity) => activity.childId == currentChild.id)
              .toList();
    final events = live != null ? live.events : demo!.upcomingEvents;

    // 4 Overview Cards for Section C
    final todayOverviewCards = [
      OverviewCardData(
        title: l10n?.attendanceTitle ?? 'Attendance',
        summary: live == null
            ? 'Present • In at 8:15 AM (36.6°C)'
            : live.attendanceSummary,
        actionLabel: l10n?.log ?? 'Log',
        icon: Icons.how_to_reg_rounded,
        iconColor: AppColors.mintGreenDark,
        iconBgColor: context.palette.mintTint,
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
        title: l10n?.mealsTitle ?? "Today's Meals",
        summary: live == null
            ? 'Lunch 100% finished • 710ml water'
            : 'Published meals open from the menu',
        actionLabel: l10n?.menu ?? 'Menu',
        icon: Icons.restaurant_rounded,
        iconColor: AppColors.yellowDark,
        iconBgColor: context.palette.yellowTint,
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
        title: l10n?.activitiesTitle ?? 'Activities',
        summary: live == null
            ? '5 sessions • Next: Afternoon Rest'
            : live.activitySummary,
        actionLabel: l10n?.timeline ?? 'Timeline',
        icon: Icons.palette_rounded,
        iconColor: AppColors.skyBlueDark,
        iconBgColor: context.palette.skyTint,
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
        title: l10n?.eventsTitle ?? 'Preschool Events',
        summary: live == null
            ? 'Spring Garden Day • In 2 days'
            : live.eventSummary,
        actionLabel: l10n?.calendar ?? 'Calendar',
        icon: Icons.event_note_rounded,
        iconColor: AppColors.lavenderDark,
        iconBgColor: context.palette.lavenderTint,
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

    // Quick Action Items for Section E
    final quickAccessItems = [
      QuickAccessItem(
        title: l10n?.teacherChat ?? 'Teacher Chat',
        badgeText: l10n?.messages ?? 'Messages',
        badgeColor: AppColors.skyBlueDark,
        badgeTextColor: Colors.white,
        icon: Icons.forum_outlined,
        iconColor: AppColors.skyBlueDark,
        iconBgColor: context.palette.skyTint,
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
        title: l10n?.activitiesTitle ?? 'Daily Activities',
        badgeText: '${activities.length}',
        badgeColor: AppColors.skyBlueDark,
        badgeTextColor: Colors.white,
        icon: Icons.palette_outlined,
        iconColor: AppColors.skyBlueDark,
        iconBgColor: context.palette.skyTint,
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
        title: l10n?.attendanceTitle ?? 'Attendance',
        badgeText: live == null
            ? '${demo!.attendanceRatePercentage.toStringAsFixed(0)}%'
            : 'Record',
        badgeColor: AppColors.mintGreenDark,
        badgeTextColor: Colors.white,
        icon: Icons.how_to_reg_outlined,
        iconColor: AppColors.mintGreenDark,
        iconBgColor: context.palette.mintTint,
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
        title: l10n?.mealsAndDiet ?? 'Meals & Diet',
        badgeText: live == null ? '4 Meals' : 'Menu',
        badgeColor: AppColors.yellowDark,
        badgeTextColor: Colors.white,
        icon: Icons.restaurant_menu_outlined,
        iconColor: AppColors.yellowDark,
        iconBgColor: context.palette.yellowTint,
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
        title: l10n?.homePlay ?? 'Home Play',
        badgeText: live == null ? 'AI 3' : 'Live',
        badgeColor: AppColors.lavenderDark,
        badgeTextColor: Colors.white,
        icon: Icons.auto_awesome_outlined,
        iconColor: AppColors.lavenderDark,
        iconBgColor: context.palette.lavenderTint,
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
        title: l10n?.eventsTitle ?? 'Events & Trips',
        badgeText: '${events.length}',
        badgeColor: AppColors.lavenderDark,
        badgeTextColor: Colors.white,
        icon: Icons.event_note_outlined,
        iconColor: AppColors.lavenderDark,
        iconBgColor: context.palette.lavenderTint,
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
        title: l10n?.feesTitle ?? 'Fees & Invoices',
        badgeText: live == null ? '1 Due' : 'Fees',
        badgeColor: AppColors.peachDark,
        badgeTextColor: Colors.white,
        icon: Icons.receipt_long_outlined,
        iconColor: AppColors.peachDark,
        iconBgColor: context.palette.peachTint,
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
        title: l10n?.childOverview ?? 'Child Summary',
        badgeText: 'Report',
        badgeColor: AppColors.skyBlueDark,
        badgeTextColor: Colors.white,
        icon: Icons.assessment_outlined,
        iconColor: AppColors.skyBlueDark,
        iconBgColor: context.palette.skyTint,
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
        badgeText: 'AI',
        badgeColor: AppColors.lavenderDark,
        badgeTextColor: Colors.white,
        icon: Icons.auto_awesome_outlined,
        iconColor: AppColors.lavenderDark,
        iconBgColor: context.palette.lavenderTint,
        onTap: () => openAIHome(context),
      ),
    ];

    return Scaffold(
      backgroundColor: context.palette.background,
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
          child: ParentPageScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // A. Welcome Header with animated preschool illustration background
                WelcomeHeader(
                  childName: currentChild.name,
                  guardianName:
                      AuthRepositoryProvider.instance.currentUser?.fullName,
                  avatarEmoji:
                      AuthRepositoryProvider.instance.currentUser?.avatarEmoji,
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
                  title: l10n?.todayStatus ?? 'Today’s Overview',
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
                  title: l10n?.quickActions ?? 'Quick Actions',
                  subtitle: 'Shortcuts to all parent modules and records',
                  icon: Icons.grid_view_rounded,
                ),
                const SizedBox(height: 10),
                QuickAccessGrid(items: quickAccessItems),

                const SizedBox(height: 24),

                ParentAiAssistantSection(
                  learning: ParentAiContext.fromChild(currentChild),
                  liveGeneration:
                      AIController.instance.liveGatewayBound &&
                      !AiAccountSession.instance.isDemonstration,
                ),

                const SizedBox(height: 24),

                // F. Teacher Updates
                SectionHeader(
                  title: l10n?.teacherNotes ?? 'Teacher Update',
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
                  title: l10n?.activitiesTitle ?? 'Today’s Activity Timeline',
                  subtitle: live != null
                      ? (activities.isEmpty
                            ? 'No published activities today'
                            : '${activities.length} published sessions today')
                      : '${activities.length} planned preschool sessions today',
                  actionText: l10n?.viewAll ?? 'View All Activities',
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
                  SectionHeader(
                    title: l10n?.announcementsTitle ?? 'Announcements',
                    subtitle: l10n?.announcementsSubtitle ??
                        'Published notices for this classroom',
                    icon: Icons.campaign_outlined,
                  ),
                  const SizedBox(height: 8),
                  if (live.announcements.isEmpty)
                    Text(
                      l10n?.noAnnouncements ?? 'No published announcements.',
                      key: const Key('parent_dashboard_announcements_empty'),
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

  void _showNotificationsSheet() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const NotificationInboxScreen()),
    );
  }
}
