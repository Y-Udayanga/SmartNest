import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/parent_module_environment.dart';
import '../session/parent_live_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/dashboard_states.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../data/repositories/firebase_parent_repository.dart';
import '../../data/sources/firebase_parent_auth_session.dart';
import '../../data/summary/firestore_parent_summary_gateway.dart';
import '../../data/summary/parent_summary_codec.dart';
import '../../data/summary/parent_summary_controller.dart';
import '../../data/summary/parent_summary_snapshot.dart';
import '../session/parent_child_scope.dart';
import '../session/parent_child_selection.dart';
import '../session/parent_child_view_sync.dart';
import '../../../../data/models/child_model.dart';
import '../../../../data/models/child_summary_model.dart';
import '../../../../data/models/ai_insight_model.dart';
import '../../../ai/domain/parent_ai_context.dart';
import '../../../ai/presentation/navigation/parent_ai_pages.dart';
import '../../../../data/models/activity_model.dart';
import '../../../../data/models/meal_model.dart';
import 'child_daily_activity_screen.dart';
import 'child_attendance_history_screen.dart';
import 'meals_nutrition_overview_screen.dart';
import 'parent_home_activity_suggestions_screen.dart';
import 'parent_events_calendar_screen.dart';
import 'parent_fees_payment_screen.dart';
import '../../../development/presentation/screens/child_development_dashboard_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';
import '../../../../core/widgets/dashboard_footer.dart';
import '../../../../core/widgets/smartnest_dashboard_app_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/data/models/user_role.dart';

/// Parent Child Summary Screen ("My Child's Journey")
///
/// Comprehensive overview screen bringing together daily participation, attendance,
/// learning activities, meals, and teacher development observations.
class ParentChildSummaryScreen extends StatefulWidget {
  final bool showAppBarBackButton;
  final Function(int)? onNavigateTab;
  final ParentSummaryController? summary;

  const ParentChildSummaryScreen({
    super.key,
    this.showAppBarBackButton = false,
    this.onNavigateTab,
    this.summary,
  });

  @override
  State<ParentChildSummaryScreen> createState() =>
      _ParentChildSummaryScreenState();
}

class _ParentChildSummaryScreenState extends State<ParentChildSummaryScreen>
    with SingleTickerProviderStateMixin, ParentChildViewSync {
  String _selectedPeriod =
      'This Month'; // 'This Week', 'This Month', 'Previous Month'
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  final List<String> _reportingPeriods = [
    'This Week',
    'This Month',
    'Previous Month',
  ];
  ParentSummaryController? _ownedSummary;

  ParentSummaryController? get _summary => widget.summary ?? _ownedSummary;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOut,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _ownedSummary?.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindSummary();
  }

  @override
  void onParentChildChanged() {
    _bindSummary();
    super.onParentChildChanged();
  }

  void _bindSummary() {
    if (!mounted) return;
    final subject =
        ParentChildScope.readOf(context)?.dashboardSubject ??
        ParentChildSessionBinding.attached?.dashboardSubject;
    final injected = widget.summary;
    if (injected != null) {
      injected.watch(subject);
      return;
    }
    if (!ParentModuleEnvironment.instance.attachFirestore) return;
    final repository =
        ParentChildScope.readOf(context) ?? ParentChildSessionBinding.attached;
    if (repository is! FirebaseParentRepository) return;
    _ownedSummary ??= ParentSummaryController(
      gateway: FirestoreParentSummaryGateway(),
      authSession: FirebaseParentAuthSession(),
    );
    _ownedSummary!.watch(repository.dashboardSubject);
  }

  void _onPeriodChanged(String newPeriod) {
    if (_selectedPeriod == newPeriod) return;
    setState(() {
      _selectedPeriod = newPeriod;
    });
    _animController.reset();
    _animController.forward();
  }

  void _openChildSwitcher(BuildContext context) {
    ParentChildSelection.openSwitcher(
      context,
      onChanged: () => setState(() {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    if (summary == null) return _buildReady(context, null);
    return AnimatedBuilder(
      animation: summary,
      builder: (context, _) {
        final snapshot = summary.snapshot;
        if (snapshot.isLoading) {
          return  Scaffold(
            backgroundColor: context.palette.background,
            body: AppLoadingIndicator(
              key: Key('parent_summary_loading'),
              message: 'Loading child summary',
            ),
          );
        }
        if (snapshot.isPermissionDenied) {
          return Scaffold(
            backgroundColor: context.palette.background,
            body: AppErrorState(
              key: const Key('parent_summary_denied'),
              title: 'Child summary unavailable',
              message: snapshot.message,
            ),
          );
        }
        if (snapshot.isFailure) {
          return Scaffold(
            backgroundColor: context.palette.background,
            body: AppErrorState(
              key: const Key('parent_summary_failure'),
              title: 'Child summary unavailable',
              message: snapshot.message,
              onRetry: _bindSummary,
            ),
          );
        }
        return _buildReady(context, snapshot);
      },
    );
  }

  Widget _buildReady(BuildContext context, ParentSummarySnapshot? live) {
    final demo = ParentModuleEnvironment.instance.demoCatalog;
    if (live == null && demo == null) {
      return const ParentLiveDisconnected(
        gateKey: 'parent_summary_disconnected',
        title: 'Child summary is not connected',
      );
    }
    final child = ParentChildSelection.childOf(context);
    final stats = live == null
        ? demo!.getChildSummaryStats(child.id, _selectedPeriod)
        : PeriodSummaryStats(
            period: _selectedPeriod,
            daysAttended: 0,
            totalPossibleDays: 0,
            activitiesCount: 0,
            mealsRecorded: 0,
            homeActivitiesCount: 0,
            upcomingEventsCount: 0,
            attendanceRate: 0,
          );
    final milestones = live == null
        ? demo!.getDevelopmentMilestones(child.id)
        : parentSummaryMilestones(live.notes, period: _selectedPeriod);
    final teacherFeedback = live == null
        ? demo!.getTeacherJourneyFeedback(child.id, _selectedPeriod)
        : parentSummaryFeedback(live.reports, period: _selectedPeriod);
    final aiInsight = live == null
        ? demo!.getChildAiLearningInsight(child.id)
        : null;
    final recommendedHome = live == null
        ? demo!.getSummaryRecommendedActivities(child.id)
        : const <HomeActivitySuggestion>[];
    final dietaryProfile = live == null
        ? demo!.getDietaryProfile(child.id)
        : const DietaryProfile(
            allergies: [],
            dietaryRestrictions: [],
            foodPreferences: [],
          );
    final dailyHighlight = live == null
        ? demo!.getDailyHighlight(DateTime.now(), child.id)
        : DailyHighlightModel(
            id: '',
            childId: child.id,
            date: DateTime.now(),
            bestMoment:
                'Published activities are on the daily activity screen.',
            newSkillPracticed: 'Not recorded on this summary.',
            teacherObservation: 'Open the activity screen for published notes.',
          );

    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: widget.showAppBarBackButton
          ? SmartNestDashboardAppBar(
              role: UserRole.parent,
              title: l10n?.childOverview ?? 'Child Summary',
              showLogout: false,
            )
          : null,
      bottomNavigationBar: widget.showAppBarBackButton
          ? const DashboardFooter()
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Illustrated Header
              _buildIllustratedHeader(context, child),

              const SizedBox(height: 18),

              // 2. Child Profile Overview Card
              _buildChildProfileOverviewCard(context, child),

              const SizedBox(height: 20),

              // 3. Reporting Period Selector
              _buildReportingPeriodSelector(),

              const SizedBox(height: 18),

              // Animated Section for period-dependent data
              FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 4. Period Summary Statistics Grid
                    _buildPeriodSummaryGrid(stats, recorded: live == null),

                    const SizedBox(height: 22),

                    // 5. Learning & Development Overview
                    _buildLearningAndDevelopmentSection(
                      milestones,
                      publishedOnly: live != null,
                    ),

                    const SizedBox(height: 22),

                    // 6. Attendance Summary & Navigation
                    _buildAttendanceSummarySection(
                      context,
                      stats,
                      child.id,
                      recorded: live == null,
                    ),

                    const SizedBox(height: 22),

                    // 7. Activity Highlights Section & Navigation
                    _buildActivityHighlightsSection(
                      context,
                      child,
                      dailyHighlight,
                    ),

                    const SizedBox(height: 22),

                    // 8. Meals & Wellbeing Summary & Navigation
                    _buildMealsWellbeingSection(
                      context,
                      child,
                      dietaryProfile,
                      recorded: live == null,
                    ),

                    const SizedBox(height: 22),

                    // 9. Teacher Feedback Section
                    _buildTeacherFeedbackSection(teacherFeedback),

                    const SizedBox(height: 22),

                    // 10. SmartNest AI Development Insights
                    if (live == null && aiInsight != null)
                      _buildSmartNestAiInsightsSection(context, aiInsight, child),

                    const SizedBox(height: 22),

                    // 11. Parent Recommendations
                    _buildParentRecommendationsSection(
                      context,
                      child,
                      recommendedHome,
                    ),

                    const SizedBox(height: 24),

                    // 12. Quick Hub Cross-Screen Navigation Grid
                    _buildCrossScreenNavigationHub(context),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 1. HEADER WITH FRIENDLY ILLUSTRATIONS & CHILD SELECTOR
  // ===========================================================================
  Widget _buildIllustratedHeader(BuildContext context, ChildModel child) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: context.palette.surfaceColors(const [
            Color(0xFFE8F4FD),
            Color(0xFFF3E5F5),
            Color(0xFFFFF9E6),
          ]),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.palette.border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.palette.isDark ? 0.2 : 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: CustomPaint(
          painter: _ChildJourneyDoodlePainter(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Navigation Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (widget.showAppBarBackButton)
                      Container(
                        decoration: BoxDecoration(
                          color: context.palette.card.withValues(alpha: 0.9),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: IconButton(
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 18,
                          ),
                          color: context.palette.textPrimary,
                          onPressed: () => Navigator.pop(context),
                        ),
                      )
                    else
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: context.palette.card.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('🌟', style: TextStyle(fontSize: 14)),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  "Child's Journey",
                                  style: AppTextStyles.badge(
                                    color: context.palette.sky,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(width: 8),

                    // Child Switcher Chip
                    InkWell(
                      onTap: () => _openChildSwitcher(context),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: context.palette.card,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: context.palette.sky.withValues(alpha: 0.3),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              child.avatarEmoji,
                              style: const TextStyle(fontSize: 16),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              child.name.split(' ').first,
                              style: AppTextStyles.cardTitle(
                                fontSize: 13,
                                color: context.palette.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: context.palette.sky,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Main Title & Subtitle
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "My Child's Journey",
                            style: AppTextStyles.screenTitle(
                              fontSize: 23,
                              color: context.palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Celebrating every milestone & joyful discovery! 🌟🌱',
                            style: AppTextStyles.caption(
                              color: context.palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: context.palette.card.withValues(alpha: 0.8),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: context.palette.sky.withValues(alpha: 0.25),
                        ),
                      ),
                      child: const Center(
                        child: Text('🚀', style: TextStyle(fontSize: 26)),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Selected Period Pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: context.palette.card.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.palette.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.date_range_rounded,
                        size: 16,
                        color: context.palette.sky,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Report Period: ',
                        style: AppTextStyles.caption(
                          color: context.palette.textSecondary,
                        ),
                      ),
                      Text(
                        _selectedPeriod,
                        style: AppTextStyles.badge(
                          color: context.palette.sky,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 2. CHILD PROFILE OVERVIEW CARD
  // ===========================================================================
  Widget _buildChildProfileOverviewCard(
    BuildContext context,
    ChildModel child,
  ) {
    return CustomCard(
      padding: const EdgeInsets.all(18),
      gradient: LinearGradient(
        colors: context.palette.surfaceColors(const [
          Color(0xFFFFFFFF),
          Color(0xFFFAFDFF),
        ]),
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              Hero(
                tag: 'child_summary_avatar_${child.id}',
                child: ChildAvatar(
                  emoji: child.avatarEmoji,
                  radius: 34,
                  isPresent: true,
                ),
              ),
              const SizedBox(width: 14),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            child.name,
                            style: AppTextStyles.screenTitle(fontSize: 20),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: context.palette.mintTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Active',
                            style: AppTextStyles.badge(
                              color: context.palette.mint,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${child.className} • ${child.age} Years Old',
                      style: AppTextStyles.caption(
                        color: context.palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.school_outlined,
                          size: 15,
                          color: context.palette.sky,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Teacher: ${child.teacherName}',
                            style: AppTextStyles.badge(
                              color: context.palette.sky,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

           Divider(height: 24, color: context.palette.border),

          // Metadata Grid: Enrollment, Blood Group, Emergency Contact
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: context.palette.surfaceFor(context.palette.card),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.palette.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildMetaItem(
                    'Enrolled',
                    child.enrollmentDate.length > 10
                        ? child.enrollmentDate.substring(0, 10)
                        : child.enrollmentDate,
                    Icons.calendar_today_outlined,
                    context.palette.sky,
                  ),
                ),
                Container(width: 1, height: 32, color: context.palette.border),
                Expanded(
                  child: _buildMetaItem(
                    'Blood Group',
                    child.bloodGroup.trim().isEmpty ? 'Not set' : child.bloodGroup,
                    Icons.favorite_outline_rounded,
                    context.palette.peach,
                  ),
                ),
                Container(width: 1, height: 32, color: context.palette.border),
                Expanded(
                  child: _buildMetaItem(
                    'Nursery',
                    'SmartNest',
                    Icons.location_on_outlined,
                    context.palette.mint,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Interests Tags
          Text(
            'Child Interests & Curiosities',
            style: AppTextStyles.caption(color: context.palette.textSecondary)
                .copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: child.interests.map((interest) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: context.palette.skyTint.withValues(
                    alpha: context.palette.isDark ? 0.35 : 0.7,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: context.palette.sky.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 13,
                      color: context.palette.sky,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      interest,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11.5,
                        color: context.palette.sky,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 12),

          // Favorite Activities Tags
          Text(
            'Favorite Classroom Activities',
            style: AppTextStyles.caption(color: context.palette.textSecondary)
                .copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: child.favoriteActivities.map((fav) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: context.palette.peachTint.withValues(
                    alpha: context.palette.isDark ? 0.35 : 0.7,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: context.palette.peach.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.star_rounded,
                      size: 13,
                      color: context.palette.peach,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      fav,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11.5,
                        color: context.palette.peach,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(icon, size: 12, color: color),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.caption(color: context.palette.textSecondary)
                      .copyWith(fontSize: 10),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: context.palette.textPrimary,
              ),
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3. REPORTING PERIOD SELECTOR (CHIPS)
  // ===========================================================================
  Widget _buildReportingPeriodSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Reporting Timeline',
                style: AppTextStyles.sectionHeading(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              'Select Period',
              style: AppTextStyles.caption(color: context.palette.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: _reportingPeriods.map((period) {
            final isSelected = _selectedPeriod == period;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: ChoiceChip(
                  label: Center(
                    child: Text(
                      period,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? Colors.white
                            : context.palette.textPrimary,
                      ),
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: AppColors.skyBlueDark,
                  backgroundColor: context.palette.card,
                  showCheckmark: false,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isSelected
                          ? AppColors.skyBlueDark
                          : context.palette.border,
                      width: 1.2,
                    ),
                  ),
                  onSelected: (val) {
                    if (val) _onPeriodChanged(period);
                  },
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ===========================================================================
  // 4. PERIOD SUMMARY STATS GRID
  // ===========================================================================
  Widget _buildPeriodSummaryGrid(
    PeriodSummaryStats stats, {
    required bool recorded,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '$_selectedPeriod Overview',
                style: AppTextStyles.sectionHeading(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: context.palette.lavenderTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                recorded ? 'Live Mock Data' : 'Published records',
                style: AppTextStyles.badge(color: AppColors.lavenderDark),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.18,
          children: [
            _buildStatCard(
              title: 'Days Attended',
              value: recorded
                  ? '${stats.daysAttended} / ${stats.totalPossibleDays}'
                  : 'Not recorded',
              subtitle: recorded
                  ? '${stats.attendanceRatePercentage} Attendance'
                  : 'See attendance history',
              icon: Icons.calendar_month_rounded,
              themeColor: context.palette.mint,
              bgColor: context.palette.mintTint,
            ),
            _buildStatCard(
              title: 'Class Activities',
              value: recorded ? '${stats.activitiesCount}' : 'Not recorded',
              subtitle: recorded
                  ? 'Participated & Logged'
                  : 'See the daily activity screen',
              icon: Icons.palette_outlined,
              themeColor: context.palette.sky,
              bgColor: context.palette.skyTint,
            ),
            _buildStatCard(
              title: 'Meals Recorded',
              value: recorded ? '${stats.mealsRecorded}' : 'Not recorded',
              subtitle: recorded
                  ? 'Snacks & Balanced Lunch'
                  : 'See the meal screen',
              icon: Icons.restaurant_rounded,
              themeColor: context.palette.peach,
              bgColor: context.palette.peachTint,
            ),
            _buildStatCard(
              title: 'Home Activities',
              value: recorded ? '${stats.homeActivitiesCount}' : 'Not recorded',
              subtitle: recorded ? 'Completed Together' : 'See home activities',
              icon: Icons.family_restroom_rounded,
              themeColor: context.palette.lavender,
              bgColor: context.palette.lavenderTint,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color themeColor,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.palette.isDark ? 0.15 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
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
                  color: bgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: themeColor),
              ),
              Icon(
                Icons.trending_up_rounded,
                size: 16,
                color: themeColor.withValues(alpha: 0.8),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: value.length > 5 ? 15 : 22,
                    fontWeight: FontWeight.w800,
                    color: themeColor,
                  ),
                  maxLines: 1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: context.palette.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                subtitle,
                style: AppTextStyles.caption(color: context.palette.textSecondary)
                    .copyWith(fontSize: 10.5),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 5. LEARNING & DEVELOPMENT OVERVIEW
  // ===========================================================================
  Widget _buildLearningAndDevelopmentSection(
    List<DevelopmentMilestone> milestones, {
    bool publishedOnly = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Learning & Development',
                style: AppTextStyles.sectionHeading(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: context.palette.mintTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Educator Notes',
                style: AppTextStyles.badge(color: context.palette.mint),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Descriptive classroom observations supporting child-centered progress',
          style: AppTextStyles.caption(color: context.palette.textSecondary),
        ),
        const SizedBox(height: 12),

        if (milestones.isEmpty)
          CustomCard(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Center(
              child: Column(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: context.palette.mintTint,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.auto_stories_outlined,
                        size: 24,
                        color: context.palette.mint,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No published observations for this period.',
                    key: const Key('parent_summary_no_notes'),
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.palette.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Educator observations will appear here once published by teachers.',
                    style: AppTextStyles.caption(color: context.palette.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          CustomCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: milestones.map((m) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: m.themeColor.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(m.icon, size: 16, color: m.themeColor),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              m.domain,
                              style: AppTextStyles.cardTitle(fontSize: 14),
                            ),
                          ),
                          _buildMilestoneLevelBadge(m.levelLabel),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        m.description,
                        style: AppTextStyles.caption(
                          color: context.palette.textSecondary,
                        ).copyWith(fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: m.progressRatio,
                          backgroundColor: context.palette.background,
                          valueColor: AlwaysStoppedAnimation<Color>(m.themeColor),
                          minHeight: 7,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),

        const SizedBox(height: 8),
        // Non-clinical observation notice
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.palette.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: context.palette.sky,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Teacher observations reflect early classroom engagement and joyful play milestones. SmartNest does not produce medical, diagnostic, or clinical developmental assessments.',
                  style: AppTextStyles.caption(color: context.palette.textSecondary)
                      .copyWith(fontSize: 11, fontStyle: FontStyle.italic),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          key: const Key('btn_open_learning_journey'),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ChildDevelopmentDashboardScreen(
                  showAppBarBackButton: true,
                ),
              ),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: context.palette.surfaceColors(const [
                  Color(0xFFEAF5FF),
                  Color(0xFFF3EBFF),
                ]),
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: context.palette.sky.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                const Text('🌟', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Open Child Development Dashboard',
                        style: AppTextStyles.cardTitle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: context.palette.sky,
                        ),
                      ),
                      Text(
                        'View 8 categories, Growth Passport, milestones & highlights',
                        style: AppTextStyles.caption(
                          fontSize: 11,
                          color: context.palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: context.palette.sky,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMilestoneLevelBadge(String level) {
    Color bg;
    Color text;
    IconData icon;

    switch (level) {
      case 'Showing Confidence':
        bg = context.palette.isDark ? context.palette.mintTint : const Color(0xFFE8F5E9);
        text = context.palette.mint;
        icon = Icons.check_circle_rounded;
        break;
      case 'Practicing':
        bg = context.palette.isDark ? context.palette.peachTint : const Color(0xFFFFF3E0);
        text = context.palette.peach;
        icon = Icons.refresh_rounded;
        break;
      case 'Exploring':
      default:
        bg = context.palette.isDark ? context.palette.skyTint : const Color(0xFFE1F5FE);
        text = context.palette.sky;
        icon = Icons.search_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: text),
          const SizedBox(width: 4),
          Text(
            level,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: text,
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 6. ATTENDANCE SUMMARY SECTION WITH DIRECT NAVIGATION
  // ===========================================================================
  Widget _buildAttendanceSummarySection(
    BuildContext context,
    PeriodSummaryStats stats,
    String childId, {
    bool recorded = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Attendance Summary',
                style: AppTextStyles.sectionHeading(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ChildAttendanceHistoryScreen(
                      showAppBarBackButton: true,
                    ),
                  ),
                );
              },
              icon: const Text(
                'View Full History',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.skyBlueDark,
                ),
              ),
              label: const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 11,
                color: AppColors.skyBlueDark,
              ),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        CustomCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Row(
                children: [
                  // Circular Progress Indicator
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 74,
                        height: 74,
                        child: CircularProgressIndicator(
                          value: recorded
                              ? (stats.attendanceRate / 100.0).clamp(0.0, 1.0)
                              : 0,
                          strokeWidth: 8,
                          backgroundColor: context.palette.background,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            context.palette.mint,
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            recorded ? stats.attendanceRatePercentage : '—',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: context.palette.mint,
                            ),
                          ),
                          Text(
                            'Rate',
                            style: AppTextStyles.caption(color: context.palette.textSecondary).copyWith(
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(width: 18),
                  // Breakdown
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          recorded
                              ? '${stats.daysAttended} Days Present'
                              : 'Attendance is not calculated here',
                          style: AppTextStyles.cardTitle(fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          recorded
                              ? 'Out of ${stats.totalPossibleDays} scheduled nursery days during $_selectedPeriod.'
                              : 'Open attendance history for the recorded days.',
                          style: AppTextStyles.caption(
                            color: context.palette.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: context.palette.mintTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_outline_rounded,
                                size: 13,
                                color: context.palette.mint,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Consistent Nursery Presence',
                                style: AppTextStyles.badge(
                                  color: context.palette.mint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
               Divider(height: 24, color: context.palette.border),
              // Action Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ChildAttendanceHistoryScreen(
                          showAppBarBackButton: true,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.calendar_month_outlined, size: 16),
                  label: const Text('View Detailed Attendance Calendar'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.palette.sky,
                    side: BorderSide(color: context.palette.border),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // 7. ACTIVITY HIGHLIGHTS SECTION WITH DIRECT NAVIGATION
  // ===========================================================================
  Widget _buildActivityHighlightsSection(
    BuildContext context,
    ChildModel child,
    DailyHighlightModel dailyHighlight,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Activity Highlights',
                style: AppTextStyles.sectionHeading(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ChildDailyActivityScreen(
                      showAppBarBackButton: true,
                    ),
                  ),
                );
              },
              icon: Text(
                'View All Activities',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: context.palette.sky,
                ),
              ),
              label: Icon(
                Icons.arrow_forward_ios_rounded,
                size: 11,
                color: context.palette.sky,
              ),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        CustomCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Best Moment Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.palette.peachTint.withValues(
                    alpha: context.palette.isDark ? 0.3 : 0.6,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: context.palette.peach.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: context.palette.card,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          dailyHighlight.illustrationEmoji,
                          style: const TextStyle(fontSize: 22),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              StatusPill(
                                label: 'Classroom Spotlight',
                                backgroundColor: context.palette.peachTint,
                                textColor: context.palette.peach,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            dailyHighlight.bestMoment,
                            style: AppTextStyles.cardTitle(fontSize: 14),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Skill practiced: ${dailyHighlight.newSkillPracticed}',
                            style: AppTextStyles.caption(
                              color: context.palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Teacher Observation Quote
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.palette.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.palette.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.format_quote_rounded,
                      size: 20,
                      color: context.palette.sky,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        dailyHighlight.teacherObservation,
                        style: AppTextStyles.caption(
                          color: context.palette.textPrimary,
                        ).copyWith(fontSize: 12.5, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Action button to activities screen
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ChildDailyActivityScreen(
                          showAppBarBackButton: true,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.timeline_rounded, size: 16),
                  label: const Text('Explore Daily Activity Timeline'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.palette.sky,
                    side: BorderSide(color: context.palette.border),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // 8. MEALS & WELLBEING SUMMARY SECTION
  // ===========================================================================
  Widget _buildMealsWellbeingSection(
    BuildContext context,
    ChildModel child,
    DietaryProfile profile, {
    bool recorded = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Meals & Wellbeing',
                style: AppTextStyles.sectionHeading(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MealsNutritionOverviewScreen(
                      showAppBarBackButton: true,
                    ),
                  ),
                );
              },
              icon: Text(
                'View Nutrition',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: context.palette.sky,
                ),
              ),
              label: Icon(
                Icons.arrow_forward_ios_rounded,
                size: 11,
                color: context.palette.sky,
              ),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        CustomCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: context.palette.peachTint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Center(
                      child: Text('🥗', style: TextStyle(fontSize: 22)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Balanced Nutrition & Hydration',
                          style: AppTextStyles.cardTitle(fontSize: 14),
                        ),
                        Text(
                          'Morning Snack, Hot Lunch & Fruit Tea',
                          style: AppTextStyles.caption(
                            color: context.palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: context.palette.mintTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Ate Most',
                      style: AppTextStyles.badge(
                        color: context.palette.mint,
                      ),
                    ),
                  ),
                ],
              ),

               Divider(height: 20, color: context.palette.border),

              // Dietary Considerations
              Text(
                'Parent Dietary Preferences',
                style: AppTextStyles.caption(color: context.palette.textSecondary)
                    .copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: profile.dietaryRestrictions.map((res) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: context.palette.card,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: context.palette.border),
                    ),
                    child: Text(
                      res,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: context.palette.textPrimary,
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 12),

              // Teacher Meal Note
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.palette.mintTint.withValues(
                    alpha: context.palette.isDark ? 0.35 : 0.6,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: context.palette.mint.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.thumb_up_alt_outlined,
                      size: 16,
                      color: context.palette.mint,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        recorded
                            ? 'Amaya eats happily with peers, enjoys sliced seasonal mangoes, and drinks water independently from her classroom bottle.'
                            : 'Published meal notes are on the nutrition screen.',
                        style: AppTextStyles.caption(
                          color: context.palette.textPrimary,
                        ).copyWith(fontSize: 12, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Button to Nutrition screen
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MealsNutritionOverviewScreen(
                          showAppBarBackButton: true,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.restaurant_menu_rounded, size: 16),
                  label: const Text('View Nursery Meal Menu & Intake Log'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.palette.peach,
                    side: BorderSide(color: context.palette.border),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // 9. TEACHER FEEDBACK & ENCOURAGING REFLECTION
  // ===========================================================================
  Widget _buildTeacherFeedbackSection(TeacherJourneyFeedback feedback) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Teacher Reflections',
                style: AppTextStyles.sectionHeading(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: context.palette.lavenderTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                feedback.reportingDate,
                style: AppTextStyles.badge(color: context.palette.lavender),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        CustomCard(
          padding: const EdgeInsets.all(18),
          gradient: LinearGradient(
            colors: context.palette.surfaceColors(const [
              Color(0xFFFFFFFF),
              Color(0xFFFBF8FF),
            ]),
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Teacher Header
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: context.palette.lavenderTint,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: context.palette.lavender.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Center(
                      child: Text('👩‍🏫', style: TextStyle(fontSize: 24)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          feedback.teacherName,
                          style: AppTextStyles.cardTitle(fontSize: 15),
                        ),
                        Text(
                          feedback.teacherRole,
                          style: AppTextStyles.caption(
                            color: context.palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.verified_rounded,
                    size: 18,
                    color: context.palette.lavender,
                  ),
                ],
              ),

               Divider(height: 20, color: context.palette.border),

              // Positive Observation
              _buildFeedbackItem(
                title: 'Positive Observations',
                content: feedback.positiveObservation,
                icon: Icons.sentiment_very_satisfied_rounded,
                iconColor: context.palette.mint,
                bgColor: context.palette.mintTint,
              ),

              const SizedBox(height: 12),

              // Skills to Practice
              _buildFeedbackItem(
                title: 'Continuing to Practice',
                content: feedback.skillsToPractice,
                icon: Icons.track_changes_rounded,
                iconColor: context.palette.peach,
                bgColor: context.palette.peachTint,
              ),

              const SizedBox(height: 12),

              // Suggested Parent Involvement
              _buildFeedbackItem(
                title: 'Suggested Parent Involvement at Home',
                content: feedback.parentGuidance,
                icon: Icons.lightbulb_outline_rounded,
                iconColor: context.palette.sky,
                bgColor: context.palette.skyTint,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeedbackItem({
    required String title,
    required String content,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.palette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: context.palette.textPrimary,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  content,
                  style: AppTextStyles.caption(
                    color: context.palette.textSecondary,
                  ).copyWith(fontSize: 12.5, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 10. SMARTNEST AI DEVELOPMENT INSIGHTS SECTION
  // ===========================================================================
  Widget _buildSmartNestAiInsightsSection(
    BuildContext context,
    AiLearningInsightSummary insight,
    ChildModel child,
  ) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: context.palette.surfaceColors(const [
            Color(0xFFF3E8FF),
            Color(0xFFE0E7FF),
            Color(0xFFFDF4FF),
          ]),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: context.palette.lavender.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.palette.isDark ? 0.15 : 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: context.palette.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: context.palette.lavender.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Text('✨', style: TextStyle(fontSize: 18)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SmartNest Learning Insights',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: context.palette.lavender,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Classroom to Home Learning Bridge',
                        style: AppTextStyles.caption(
                          color: context.palette.lavender,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: context.palette.card,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Demonstration',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: context.palette.lavender,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Observed Interest
            _buildAiInsightCardRow(
              'Observed Interest:',
              insight.observedInterest,
              Icons.visibility_outlined,
            ),
            const SizedBox(height: 8),

            // Classroom Activity
            _buildAiInsightCardRow(
              'Classroom Anchor:',
              insight.supportingClassroomActivity,
              Icons.school_outlined,
            ),
            const SizedBox(height: 8),

            // Recommended Home Activity
            _buildAiInsightCardRow(
              'Home Play Suggestion:',
              insight.recommendedHomeActivity,
              Icons.home_outlined,
            ),

            const SizedBox(height: 12),

            // Explanation / Rationale
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.palette.card.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: context.palette.lavender.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.psychology_outlined,
                        size: 16,
                        color: context.palette.lavender,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Why this connection matters:',
                        style: AppTextStyles.cardTitle(fontSize: 12)
                            .copyWith(color: context.palette.lavender),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    insight.rationale,
                    style: AppTextStyles.caption(color: context.palette.textPrimary)
                        .copyWith(fontSize: 12, height: 1.4),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Continuity skill: ${insight.continuitySkill}',
                    style: AppTextStyles.caption(color: context.palette.lavender)
                        .copyWith(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Transparent Disclaimer Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: context.palette.card.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: context.palette.lavender,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'SmartNest Learning Insights are generated demonstrations based on mock nursery records. They do not evaluate clinical development or medical delay.',
                      style: AppTextStyles.caption(
                        color: context.palette.textSecondary,
                      ).copyWith(fontSize: 10.5, fontStyle: FontStyle.italic),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('parent-summary-coach'),
                      onPressed: () => openParentCoach(
                        context,
                        ParentAiContext.fromChild(
                          child,
                        ),
                      ),
                      icon: const Icon(Icons.family_restroom_rounded, size: 18),
                      label: const Text('Ask the parent coach'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAiInsightCardRow(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: context.palette.card.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 15, color: context.palette.lavender),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: context.palette.lavender,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value,
              style:  TextStyle(
                fontFamily: 'Nunito',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.palette.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 11. PARENT RECOMMENDATIONS SECTION
  // ===========================================================================
  Widget _buildParentRecommendationsSection(
    BuildContext context,
    ChildModel child,
    List<HomeActivitySuggestion> recommendations,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Recommended Home Activities',
                style: AppTextStyles.sectionHeading(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ParentHomeActivitySuggestionsScreen(
                      showAppBarBackButton: true,
                    ),
                  ),
                );
              },
              icon: Text(
                'View All',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: context.palette.sky,
                ),
              ),
              label: Icon(
                Icons.arrow_forward_ios_rounded,
                size: 11,
                color: context.palette.sky,
              ),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Engaging activities tailored to ${child.name.split(' ').first}\'s preschool interests',
          style: AppTextStyles.caption(color: context.palette.textSecondary),
        ),
        const SizedBox(height: 12),

        Column(
          children: recommendations.map((activity) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.palette.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: context.palette.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.palette.border),
                    ),
                    child: Center(
                      child: Text(
                        activity.illustrationEmoji,
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            StatusPill(
                              label: activity.category,
                              backgroundColor: context.palette.skyTint,
                              textColor: context.palette.sky,
                            ),
                            const Spacer(),
                            Row(
                              children: [
                                 Icon(
                                  Icons.timer_outlined,
                                  size: 13,
                                  color: context.palette.textSecondary,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  activity.duration,
                                  style: AppTextStyles.caption(
                                    color: context.palette.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          activity.title,
                          style: AppTextStyles.cardTitle(fontSize: 14),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          activity.description,
                          style: AppTextStyles.caption(
                            color: context.palette.textSecondary,
                          ).copyWith(fontSize: 12),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const ParentHomeActivitySuggestionsScreen(
                                        showAppBarBackButton: true,
                                      ),
                                ),
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 4,
                                horizontal: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'View Activity Guide',
                                    style: AppTextStyles.badge(
                                      color: context.palette.sky,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 14,
                                    color: context.palette.sky,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ===========================================================================
  // 12. CROSS-SCREEN NAVIGATION HUB (ALL 7 OTHER SCREENS)
  // ===========================================================================
  Widget _buildCrossScreenNavigationHub(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Explore Parent Module', style: AppTextStyles.sectionHeading()),
        const SizedBox(height: 4),
        Text(
          'Quick shortcuts to detailed preschool records & schedules',
          style: AppTextStyles.caption(color: context.palette.textSecondary),
        ),
        const SizedBox(height: 12),

        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 2.2,
          children: [
            _buildNavHubTile(
              context: context,
              title: 'Daily Activities',
              subtitle: 'Timeline & Photos',
              icon: Icons.timeline_rounded,
              color: context.palette.sky,
              bgColor: context.palette.skyTint,
              onTap: () {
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
            _buildNavHubTile(
              context: context,
              title: 'Attendance',
              subtitle: 'Calendar & Status',
              icon: Icons.calendar_month_rounded,
              color: context.palette.mint,
              bgColor: context.palette.mintTint,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ChildAttendanceHistoryScreen(
                    showAppBarBackButton: true,
                  ),
                ),
              ),
            ),
            _buildNavHubTile(
              context: context,
              title: 'Meals & Nutrition',
              subtitle: 'Food & Hydration',
              icon: Icons.restaurant_rounded,
              color: context.palette.peach,
              bgColor: context.palette.peachTint,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MealsNutritionOverviewScreen(
                    showAppBarBackButton: true,
                  ),
                ),
              ),
            ),
            _buildNavHubTile(
              context: context,
              title: 'Home Activities',
              subtitle: 'Play Suggestions',
              icon: Icons.auto_awesome_rounded,
              color: context.palette.lavender,
              bgColor: context.palette.lavenderTint,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ParentHomeActivitySuggestionsScreen(
                    showAppBarBackButton: true,
                  ),
                ),
              ),
            ),
            _buildNavHubTile(
              context: context,
              title: 'Events & Trips',
              subtitle: 'Nursery Calendar',
              icon: Icons.event_available_rounded,
              color: context.palette.peach,
              bgColor: context.palette.peachTint,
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
            _buildNavHubTile(
              context: context,
              title: 'Fees & Invoices',
              subtitle: 'Receipts & LKR Fees',
              icon: Icons.receipt_long_rounded,
              color: context.palette.mint,
              bgColor: context.palette.mintTint,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      const ParentFeesPaymentScreen(showAppBarBackButton: true),
                ),
              ),
            ),
            _buildNavHubTile(
              context: context,
              title: 'Learning Journey',
              subtitle: 'Categories & Passport',
              icon: Icons.auto_stories_rounded,
              color: context.palette.sky,
              bgColor: context.palette.skyTint,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ChildDevelopmentDashboardScreen(
                    showAppBarBackButton: true,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNavHubTile({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: context.palette.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.palette.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.palette.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitle,
                    style: AppTextStyles.caption(color: context.palette.textSecondary)
                        .copyWith(fontSize: 10),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: context.palette.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// HEADER DOODLE PAINTER (STARS, SPROUTS, BOOKS, CLOUDS)
// =============================================================================
class _ChildJourneyDoodlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final starPaint = Paint()
      ..color = const Color(0xFFFBBF24).withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;

    final leafPaint = Paint()
      ..color = const Color(0xFF34D399).withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;

    final bubblePaint = Paint()
      ..color = const Color(0xFF60A5FA).withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Draw Stars
    _drawStar(canvas, const Offset(30, 25), 6, starPaint);
    _drawStar(canvas, Offset(size.width - 40, 22), 8, starPaint);
    _drawStar(canvas, Offset(size.width * 0.55, 18), 5, starPaint);
    _drawStar(canvas, Offset(size.width - 70, size.height - 25), 6, starPaint);

    // Draw little bubbles/rings
    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.4),
      10,
      bubblePaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.15, size.height * 0.75),
      8,
      bubblePaint,
    );

    // Draw small leaves/sprouts
    _drawSprout(canvas, Offset(size.width * 0.75, size.height - 20), leafPaint);
    _drawSprout(canvas, Offset(45, size.height - 22), leafPaint);
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    const int points = 5;
    final double innerRadius = radius / 2.2;
    for (int i = 0; i < points * 2; i++) {
      final double r = i.isEven ? radius : innerRadius;
      final double angle = i * math.pi / points - math.pi / 2;
      final double x = center.dx + r * math.cos(angle);
      final double y = center.dy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawSprout(Canvas canvas, Offset pos, Paint paint) {
    final path = Path();
    path.moveTo(pos.dx, pos.dy);
    path.quadraticBezierTo(pos.dx + 4, pos.dy - 10, pos.dx + 10, pos.dy - 8);
    path.quadraticBezierTo(pos.dx + 4, pos.dy - 2, pos.dx, pos.dy);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
