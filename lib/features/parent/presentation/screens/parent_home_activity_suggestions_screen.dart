import 'package:flutter/material.dart';

import '../../../../core/widgets/parent_page_scroll_view.dart';

import '../../data/parent_module_environment.dart';
import '../session/parent_live_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/dashboard_states.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../data/home/firestore_parent_home_activity_gateway.dart';
import '../../data/home/parent_home_activity_controller.dart';
import '../../data/home/parent_home_activity_snapshot.dart';
import '../../data/repositories/firebase_parent_repository.dart';
import '../../data/sources/firebase_parent_auth_session.dart';
import '../session/parent_child_scope.dart';
import '../session/parent_child_selection.dart';
import '../session/parent_child_view_sync.dart';
import '../../../../data/models/ai_insight_model.dart';
import '../../../../data/models/child_model.dart';
import '../../../ai/domain/parent_ai_context.dart';
import '../../../ai/presentation/navigation/parent_ai_pages.dart';
import '../../../../core/theme/smart_nest_palette.dart';
import '../../../../core/widgets/dashboard_footer.dart';
import '../../../../core/widgets/smartnest_dashboard_app_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/data/models/user_role.dart';

import '../../../../core/localization/app_strings.dart';
class ParentHomeActivitySuggestionsScreen extends StatefulWidget {
  final bool showAppBarBackButton;

  /// Optional demo title from the activity generator.
  ///
  /// Showing it does not add, complete, or assign an activity.
  final String? demoIdeaTitle;
  final ParentHomeActivityController? homeActivities;

  const ParentHomeActivitySuggestionsScreen({
    super.key,
    this.showAppBarBackButton = true,
    this.demoIdeaTitle,
    this.homeActivities,
  });

  @override
  State<ParentHomeActivitySuggestionsScreen> createState() =>
      _ParentHomeActivitySuggestionsScreenState();
}

class _ParentHomeActivitySuggestionsScreenState
    extends State<ParentHomeActivitySuggestionsScreen>
    with SingleTickerProviderStateMixin, ParentChildViewSync {
  String _selectedCategory = 'All';
  final Set<String> _completedIds = {
    'ha_1',
  }; // Default 1 completed for immediate visual progress
  final Set<String> _favoriteIds = {'ha_1', 'ha_5'};
  ParentHomeActivityController? _ownedHomeActivities;

  ParentHomeActivityController? get _homeActivities =>
      widget.homeActivities ?? _ownedHomeActivities;

  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  final List<String> _categories = [
    'All',
    'Creativity',
    'Language',
    'Mathematics',
    'Motor Skills',
    'Nature',
    'Music',
    'Social Skills',
  ];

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
    _ownedHomeActivities?.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindHomeActivities();
  }

  @override
  void onParentChildChanged() {
    _bindHomeActivities();
    super.onParentChildChanged();
  }

  void _bindHomeActivities() {
    if (!mounted) return;
    final subject =
        ParentChildScope.readOf(context)?.dashboardSubject ??
        ParentChildSessionBinding.attached?.dashboardSubject;
    final injected = widget.homeActivities;
    if (injected != null) {
      injected.watch(subject);
      return;
    }
    if (!ParentModuleEnvironment.instance.attachFirestore) return;
    final repository =
        ParentChildScope.readOf(context) ?? ParentChildSessionBinding.attached;
    if (repository is! FirebaseParentRepository) return;
    _ownedHomeActivities ??= ParentHomeActivityController(
      gateway: FirestoreParentHomeActivityGateway(),
      authSession: FirebaseParentAuthSession(),
    );
    _ownedHomeActivities!.watch(repository.dashboardSubject);
  }

  bool _isDone(String id) {
    final live = _homeActivities;
    if (live != null) return live.isCompleted(id);
    return _completedIds.contains(id);
  }

  bool _isFav(String id) {
    final live = _homeActivities;
    if (live != null) return live.isFavorite(id);
    return _favoriteIds.contains(id);
  }

  void _onCategorySelected(String category) {
    if (_selectedCategory == category) return;
    setState(() {
      _selectedCategory = category;
    });
    _animController.reset();
    _animController.forward();
  }

  Future<void> _toggleCompleted(String id, String title) async {
    final live = _homeActivities;
    if (live != null) {
      final next = await live.toggleCompleted(id);
      if (!mounted || next == null) {
        _showNotice(live.notice);
        return;
      }
      _showCompletedSnack(title, next.completed);
      return;
    }
    setState(() {
      if (_completedIds.contains(id)) {
        _completedIds.remove(id);
      } else {
        _completedIds.add(id);
      }
    });

    _showCompletedSnack(title, _completedIds.contains(id));
  }

  void _showCompletedSnack(String title, bool isDone) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDone
            ? SmartNestPalette.active.accentFor(const Color(0xFF2E7D32))
            : context.palette.textPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Row(
          children: [
            Icon(
              isDone ? Icons.celebration_rounded : Icons.info_outline_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isDone
                    ? 'Great job! "$title" logged as completed 🎉'
                    : 'Marked "$title" as uncompleted',
                style: AppTextStyles.caption(color: Colors.white)
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showNotice(String? message) {
    if (message == null || message.isEmpty || !mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        key: const Key('parent_home_activity_offline'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: context.palette.isDark
            ? context.palette.skyTint
            : context.palette.textPrimary,
        content: Text(message),
      ),
    );
  }

  Future<void> _toggleFavorite(String id) async {
    final live = _homeActivities;
    if (live != null) {
      final next = await live.toggleFavorite(id);
      if (!mounted || next == null) _showNotice(live.notice);
      return;
    }
    setState(() {
      if (_favoriteIds.contains(id)) {
        _favoriteIds.remove(id);
      } else {
        _favoriteIds.add(id);
      }
    });
  }

  void _openChildSwitcher(BuildContext context) {
    ParentChildSelection.openSwitcher(
      context,
      onChanged: () => setState(() {}),
    );
  }

  void _openActivityDetailsModal(
    BuildContext context,
    HomeActivitySuggestion activity,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final modalIsDone = _isDone(activity.id);
            final modalIsFav = _isFav(activity.id);

            return Container(
              height: MediaQuery.of(context).size.height * 0.88,
              decoration: BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  // Handle bar
                  const SizedBox(height: 12),
                  Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: context.palette.border,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Modal content scrollable
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header illustration & title
                          Row(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: context.palette.lavenderTint,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: AppColors.lavender),
                                ),
                                child: Center(
                                  child: Text(
                                    activity.illustrationEmoji,
                                    style: const TextStyle(fontSize: 30),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      activity.title,
                                      style: AppTextStyles.cardTitle(
                                        fontSize: 18,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        StatusPill(
                                          label: activity.category,
                                          backgroundColor:
                                              context.palette.peachTint,
                                          textColor: SmartNestPalette.active
                                              .accentFor(AppColors.peachDark),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          '• ${activity.duration} • ${activity.difficulty}',
                                          style: AppTextStyles.caption(),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: Icon(
                                  modalIsFav
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  color: modalIsFav
                                      ? SmartNestPalette.active.accentFor(
                                          const Color(0xFFE55353),
                                        )
                                      : context.palette.textMuted,
                                  size: 24,
                                ),
                                onPressed: () async {
                                  await _toggleFavorite(activity.id);
                                  setModalState(() {});
                                },
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),
                          Text(
                            activity.description,
                            style: AppTextStyles.body(
                              color: context.palette.textPrimary,
                            ),
                          ),

                          const SizedBox(height: 16),
                          Divider(height: 1, color: context.palette.border),
                          const SizedBox(height: 16),

                          // Learning Objectives
                          Text(
                            'Learning Outcomes',
                            style: AppTextStyles.cardTitle(fontSize: 15),
                          ),
                          const SizedBox(height: 8),
                          ...activity.learningObjectives.map((obj) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 16,
                                    color: SmartNestPalette.active.accentFor(
                                      AppColors.mintGreenDark,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      obj,
                                      style: AppTextStyles.caption(
                                        color: context.palette.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),

                          const SizedBox(height: 16),

                          // Required Materials
                          Text(
                            'Materials Needed',
                            style: AppTextStyles.cardTitle(fontSize: 15),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: activity.materials.map((mat) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: context.palette.yellowTint,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.softYellow,
                                  ),
                                ),
                                child: Text(
                                  '📦 $mat',
                                  style:
                                      AppTextStyles.caption(
                                        color: SmartNestPalette.active
                                            .accentFor(AppColors.yellowDark),
                                      ).copyWith(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 11.5,
                                      ),
                                ),
                              );
                            }).toList(),
                          ),

                          const SizedBox(height: 18),

                          // Step-by-Step Instructions
                          Text(
                            'Step-by-Step Instructions',
                            style: AppTextStyles.cardTitle(fontSize: 15),
                          ),
                          const SizedBox(height: 10),
                          ...List.generate(activity.instructions.length, (idx) {
                            final step = activity.instructions[idx];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: context.palette.surfaceFor(
                                  const Color(0xFFFAFAFA),
                                ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: context.palette.border,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: context.palette.skyTint,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${idx + 1}',
                                        style: AppTextStyles.badge(
                                          color: SmartNestPalette.active
                                              .accentFor(AppColors.skyBlueDark),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      step,
                                      style: AppTextStyles.caption(
                                        color: context.palette.textPrimary,
                                      ).copyWith(fontSize: 12.5, height: 1.35),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),

                          const SizedBox(height: 14),

                          // Parent Guidance & Safety Card
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: context.palette.mintTint,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.secondaryMintGreen,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.tips_and_updates_rounded,
                                      size: 16,
                                      color: SmartNestPalette.active.accentFor(
                                        AppColors.mintGreenDark,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Parent Guidance',
                                      style: AppTextStyles.cardTitle(
                                        color: SmartNestPalette.active
                                            .accentFor(AppColors.mintGreenDark),
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  activity.parentGuidance,
                                  style: AppTextStyles.caption(
                                    color: context.palette.textPrimary,
                                  ).copyWith(fontSize: 11.5, height: 1.3),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  '🛡️ Safety Precaution: ${activity.safetyNotes}',
                                  style:
                                      AppTextStyles.caption(
                                        color: context.palette.textSecondary,
                                      ).copyWith(
                                        fontSize: 11,
                                        fontStyle: FontStyle.italic,
                                      ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Action Bar
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: context.palette.card,
                      border: Border(
                        top: BorderSide(color: context.palette.border),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              await _toggleCompleted(
                                activity.id,
                                activity.title,
                              );
                              setModalState(() {});
                            },
                            icon: Icon(
                              modalIsDone
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                            label: Text(
                              modalIsDone
                                  ? 'Completed (Tap to undo)'
                                  : 'Mark as Completed',
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: modalIsDone
                                  ? SmartNestPalette.active.accentFor(
                                      const Color(0xFF2E7D32),
                                    )
                                  : AppColors.skyBlueDark,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            color: context.palette.textSecondary,
                          ),
                          onPressed: () => Navigator.pop(modalCtx),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final home = _homeActivities;
    if (home == null) return _buildReady(context, null);
    return AnimatedBuilder(
      animation: home,
      builder: (context, _) {
        final snapshot = home.snapshot;
        if (snapshot.isLoading) {
          return Scaffold(
            backgroundColor: context.palette.background,
            body: AppLoadingIndicator(
              key: Key('parent_home_activity_loading'),
              message: 'Loading home activities',
            ),
          );
        }
        if (snapshot.isPermissionDenied) {
          return Scaffold(
            backgroundColor: context.palette.background,
            body: AppErrorState(
              key: const Key('parent_home_activity_denied'),
              title: 'Home activities unavailable',
              message: snapshot.message,
            ),
          );
        }
        if (snapshot.isFailure) {
          return Scaffold(
            backgroundColor: context.palette.background,
            body: AppErrorState(
              key: const Key('parent_home_activity_failure'),
              title: 'Home activities unavailable',
              message: snapshot.message,
              onRetry: _bindHomeActivities,
            ),
          );
        }
        return _buildReady(context, snapshot);
      },
    );
  }

  Widget _buildReady(BuildContext context, ParentHomeActivitySnapshot? live) {
    final demo = ParentModuleEnvironment.instance.demoCatalog;
    if (live == null && demo == null) {
      return const ParentLiveDisconnected(
        gateKey: 'parent_home_disconnected',
        title: 'Home activities are not connected',
      );
    }
    final child = ParentChildSelection.childOf(context);
    final allActivities = live == null ? demo!.homeActivities : live.activities;
    final featuredActivity = live == null
        ? demo!.getFeaturedAiRecommendation(child.id)
        : live.featured;

    // Filter activities by selected category
    final filteredActivities = _selectedCategory == 'All'
        ? allActivities
        : allActivities.where((a) => a.category == _selectedCategory).toList();

    final completedCount = allActivities
        .where(
          (activity) => live == null
              ? _completedIds.contains(activity.id)
              : activity.isCompleted,
        )
        .length;
    final favoriteCount = live == null
        ? _favoriteIds.length
        : allActivities.where((activity) => activity.isFavorite).length;
    final totalCount = allActivities.length;
    final progressFraction = totalCount > 0 ? completedCount / totalCount : 0.0;

    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: widget.showAppBarBackButton
          ? SmartNestDashboardAppBar(
              role: UserRole.parent,
              title: l10n?.homePlay ?? 'Home Activities',
              showLogout: false,
            )
          : null,
      bottomNavigationBar: widget.showAppBarBackButton
          ? const DashboardFooter()
          : null,
      body: SafeArea(
        child: ParentPageScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Illustrated Header
              _buildIllustratedHeader(context, child),

              if (widget.demoIdeaTitle != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: context.palette.surfaceFor(const Color(0xFFFFF3E6)),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.palette.border),
                  ),
                  child: Text(
                    'Demo idea to try: ${widget.demoIdeaTitle}. Nothing is added to this list until you choose an activity yourself.',
                    style: AppTextStyles.body(fontSize: 14),
                  ),
                ),
              ],

              if (_homeActivities?.notice != null) ...[
                const SizedBox(height: 12),
                Text(
                  _homeActivities!.notice!,
                  key: const Key('parent_home_activity_notice'),
                  style: AppTextStyles.caption(
                    color: SmartNestPalette.active.accentFor(
                      AppColors.peachDark,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 18),

              // 2. Personalized AI Recommendations Section ("Recommended for Amaya")
              if (featuredActivity != null) ...[
                _buildPersonalizedRecommendationCard(
                  context,
                  child,
                  featuredActivity,
                ),
                const SizedBox(height: 18),
              ],

              // 6. Activity Progress & Stats Banner
              _buildActivityProgressBanner(
                completedCount,
                totalCount,
                progressFraction,
                favoriteCount,
              ),

              const SizedBox(height: 18),

              // 3. Category Filter Chips (Creativity, Language, Mathematics, etc.)
              _buildCategoryFilterChips(),

              const SizedBox(height: 16),

              // 4. Recommendation Activity Cards List
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Activity Suggestions'.tr(),
                    style: AppTextStyles.sectionHeading(),
                  ),
                  Text(
                    '${filteredActivities.length} available',
                    style: AppTextStyles.caption().copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              FadeTransition(
                opacity: _fadeAnimation,
                child: filteredActivities.isEmpty
                    ? _buildEmptyCategoryState()
                    : Column(
                        children: filteredActivities.map((act) {
                          return _buildActivityCard(context, act);
                        }).toList(),
                      ),
              ),

              const SizedBox(height: 20),

              // 7. SmartNest AI Concept Card ("Why this activity?")
              _buildAiAssistantConceptCard(child),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 1. ILLUSTRATED SCREEN HEADER
  // ===========================================================================
  Widget _buildIllustratedHeader(BuildContext context, ChildModel child) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: context.palette.surfaceColors(const [
            Color(0xFFEDE7F6), // Soft lavender
            Color(0xFFE8F4FD), // Soft sky blue
            Color(0xFFFFF9F2), // Cream
          ]),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: context.palette.lavender.withValues(alpha: 0.6),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A273449),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Playful learning doodles CustomPainter (books, toys, stars, puzzles)
            Positioned.fill(
              child: CustomPaint(painter: _LearningPlayHeaderDoodlePainter()),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (widget.showAppBarBackButton ||
                          Navigator.canPop(context)) ...[
                        InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: context.palette.card,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: context.palette.border),
                            ),
                            child: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 16,
                              color: context.palette.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Learn & Play at Home',
                              style: AppTextStyles.screenTitle(
                                fontSize: 22,
                                color: context.palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Little activities, big discoveries! 🌟',
                              style: AppTextStyles.caption(
                                color: context.palette.lavender,
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      // Child Avatar with switch trigger
                      Tooltip(
                        message: 'Switch Child Profile',
                        child: InkWell(
                          onTap: () => _openChildSwitcher(context),
                          borderRadius: BorderRadius.circular(30),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: SmartNestPalette.active.accentFor(
                                  AppColors.lavenderDark,
                                ),
                                width: 2,
                              ),
                            ),
                            child: ChildAvatar(
                              emoji: child.avatarEmoji,
                              radius: 20,
                              isPresent: true,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Child info pill
                  InkWell(
                    onTap: () => _openChildSwitcher(context),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: context.palette.card.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: context.palette.border.withValues(alpha: 0.8),
                        ),
                      ),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Icon(
                            Icons.auto_stories_rounded,
                            size: 15,
                            color: SmartNestPalette.active.accentFor(
                              AppColors.lavenderDark,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            child.name,
                            style: AppTextStyles.badge(
                              color: context.palette.textPrimary,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '• ${child.age} yrs • ${child.className}',
                            style: AppTextStyles.caption(
                              color: context.palette.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.swap_horiz_rounded,
                            size: 14,
                            color: SmartNestPalette.active.accentFor(
                              AppColors.lavenderDark,
                            ),
                          ),
                        ],
                      ),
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

  // ===========================================================================
  // 2. PERSONALIZED RECOMMENDATIONS ("Recommended for Amaya")
  // ===========================================================================
  Widget _buildPersonalizedRecommendationCard(
    BuildContext context,
    ChildModel child,
    HomeActivitySuggestion featured,
  ) {
    return CustomCard(
      padding: const EdgeInsets.all(18),
      gradient: LinearGradient(
        colors: context.palette.surfaceColors(const [
          Color(0xFFFFF3E6),
          Color(0xFFEDE7F6),
        ]),
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderColor: SmartNestPalette.active.accentFor(const Color(0xFFFFCC80)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const AiBadge(label: 'SmartNest AI Suggestion'),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: context.palette.card,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Preschool Aligned',
                  style: AppTextStyles.badge(
                    color: SmartNestPalette.active.accentFor(
                      AppColors.peachDark,
                    ),
                  ).copyWith(fontSize: 10),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Recommended for ${child.name}',
            style: AppTextStyles.cardTitle(fontSize: 17),
          ),
          const SizedBox(height: 4),
          Text(
            featured.recommendationReason,
            style: AppTextStyles.caption(color: context.palette.textPrimary)
                .copyWith(height: 1.35, fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          // Featured activity mini card
          InkWell(
            onTap: () => _openActivityDetailsModal(context, featured),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.palette.border),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x06273449),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: context.palette.yellowTint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(
                        featured.illustrationEmoji,
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          featured.title,
                          style: AppTextStyles.cardTitle(fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${featured.duration} • ${featured.category}',
                          style: AppTextStyles.caption(
                            color: context.palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: SmartNestPalette.active.accentFor(
                      AppColors.peachDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('parent-activities-generate'),
              onPressed: () =>
                  openParentActivity(context, ParentAiContext.fromChild(child)),
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: const Text('Generate a home activity'),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 6. ACTIVITY PROGRESS & STATS BANNER
  // ===========================================================================
  Widget _buildActivityProgressBanner(
    int completedCount,
    int totalCount,
    double progressFraction,
    int favoriteCount,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.track_changes_rounded,
                    size: 16,
                    color: SmartNestPalette.active.accentFor(
                      AppColors.mintGreenDark,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Home Play Progress',
                    style: AppTextStyles.cardTitle().copyWith(fontSize: 13.5),
                  ),
                ],
              ),
              Text(
                '$completedCount of $totalCount Completed (${(progressFraction * 100).toInt()}%)',
                style: AppTextStyles.caption().copyWith(
                  fontWeight: FontWeight.w700,
                  color: SmartNestPalette.active.accentFor(
                    AppColors.mintGreenDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progressFraction),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (context, val, _) {
                return LinearProgressIndicator(
                  value: val,
                  minHeight: 8,
                  backgroundColor: context.palette.progressTrack,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.mintGreenDark,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '$favoriteCount Saved Favorites ❤️',
                style: AppTextStyles.caption().copyWith(fontSize: 11),
              ),
              Text(
                'Sessions tracked locally',
                style: AppTextStyles.caption(color: context.palette.textMuted)
                    .copyWith(fontSize: 10.5),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3. HORIZONTALLY SCROLLABLE CATEGORY CHIPS
  // ===========================================================================
  Widget _buildCategoryFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _categories.map((category) {
          final isSelected = _selectedCategory == category;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              key: ValueKey('home_play_category_$category'),
              onTap: () => _onCategorySelected(category),
              borderRadius: BorderRadius.circular(16),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.lavenderDark
                      : context.palette.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.lavenderDark
                        : context.palette.border,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppColors.lavenderDark.withValues(
                              alpha: 0.25,
                            ),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  category,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected
                        ? Colors.white
                        : context.palette.textPrimary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ===========================================================================
  // 4. ACTIVITY RECOMMENDATION CARDS
  // ===========================================================================
  Widget _buildActivityCard(
    BuildContext context,
    HomeActivitySuggestion activity,
  ) {
    final isDone = _isDone(activity.id);
    final isFav = _isFav(activity.id);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: CustomCard(
        padding: const EdgeInsets.all(16),
        borderColor: isDone ? const Color(0xFFA5D6A7) : context.palette.border,
        onTap: () => _openActivityDetailsModal(context, activity),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Illustration Badge
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: context.palette.lavenderTint,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.lavender.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      activity.illustrationEmoji,
                      style: const TextStyle(fontSize: 26),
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
                          Expanded(
                            child: Text(
                              activity.title,
                              style: AppTextStyles.cardTitle(fontSize: 15),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // Heart favorite button
                          InkWell(
                            key: Key('parent_home_favorite_${activity.id}'),
                            onTap: () => _toggleFavorite(activity.id),
                            borderRadius: BorderRadius.circular(20),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                isFav
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                color: isFav
                                    ? SmartNestPalette.active.accentFor(
                                        const Color(0xFFE55353),
                                      )
                                    : context.palette.textMuted,
                                size: 20,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          StatusPill(
                            label: activity.category,
                            backgroundColor: context.palette.peachTint,
                            textColor: SmartNestPalette.active.accentFor(
                              AppColors.peachDark,
                            ),
                          ),
                          StatusPill(
                            label: activity.duration,
                            backgroundColor: context.palette.background,
                            textColor: context.palette.textSecondary,
                            icon: Icons.timer_outlined,
                          ),
                          StatusPill(
                            label: activity.difficulty,
                            backgroundColor: context.palette.skyTint,
                            textColor: SmartNestPalette.active.accentFor(
                              AppColors.skyBlueDark,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),
            Text(
              activity.description,
              style: AppTextStyles.caption(color: context.palette.textPrimary)
                  .copyWith(height: 1.35, fontSize: 12),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 8),

            // Materials snippet
            Row(
              children: [
                Icon(
                  Icons.inventory_2_outlined,
                  size: 13,
                  color: context.palette.textMuted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Materials: ${activity.materials.take(2).join(', ')}...',
                    style: AppTextStyles.caption(
                      color: context.palette.textSecondary,
                    ).copyWith(fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),
            Divider(height: 1, color: context.palette.border),
            const SizedBox(height: 10),

            // Action row
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                InkWell(
                  key: Key('parent_home_complete_${activity.id}'),
                  onTap: () => _toggleCompleted(activity.id, activity.title),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isDone
                          ? SmartNestPalette.active.surfaceFor(
                              const Color(0xFFE8F5E9),
                            )
                          : SmartNestPalette.active.surfaceFor(
                              const Color(0xFFF5F5F5),
                            ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDone
                            ? const Color(0xFFA5D6A7)
                            : context.palette.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isDone
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 15,
                          color: isDone
                              ? SmartNestPalette.active.accentFor(
                                  const Color(0xFF2E7D32),
                                )
                              : context.palette.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isDone ? 'Completed' : 'Mark Completed',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: isDone
                                ? SmartNestPalette.active.accentFor(
                                    const Color(0xFF2E7D32),
                                  )
                                : context.palette.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _openActivityDetailsModal(context, activity),
                  icon: Icon(
                    Icons.menu_book_rounded,
                    size: 14,
                    color: SmartNestPalette.active.accentFor(
                      AppColors.skyBlueDark,
                    ),
                  ),
                  label: Text(
                    'View Steps',
                    style: AppTextStyles.badge(
                      color: SmartNestPalette.active.accentFor(
                        AppColors.skyBlueDark,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCategoryState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.palette.lavenderTint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.search_off_rounded,
              size: 32,
              color: SmartNestPalette.active.accentFor(AppColors.lavenderDark),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'No Activities in "$_selectedCategory"',
            style: AppTextStyles.cardTitle().copyWith(fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            'Try selecting "All" to browse all 12 recommended preschool activities.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption(),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 7. SMARTNEST AI RECOMMENDATION CONCEPT CARD ("Why this activity?")
  // ===========================================================================
  Widget _buildAiAssistantConceptCard(ChildModel child) {
    return CustomCard(
      padding: const EdgeInsets.all(18),
      gradient: LinearGradient(
        colors: context.palette.surfaceColors(const [
          Color(0xFFEDE7F6),
          Color(0xFFE8F4FD),
        ]),
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: context.palette.card,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 18,
                  color: SmartNestPalette.active.accentFor(
                    AppColors.lavenderDark,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How Recommendations Work',
                      style: AppTextStyles.cardTitle(fontSize: 15),
                    ),
                    Text(
                      'AI-inspired classroom skill continuity',
                      style: AppTextStyles.caption().copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Activities adapt to ${child.name}’s age (${child.age} yrs) and mirror daily nursery themes—such as story predicting, color discovery, and nature walks. Suggestions are designed for easy household setups without specialized kits.',
            style: AppTextStyles.caption(color: context.palette.textPrimary)
                .copyWith(height: 1.4, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: context.palette.card.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: context.palette.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Demonstration simulated suggestions based on curriculum mock records.',
                    style: AppTextStyles.caption(
                      color: context.palette.textSecondary,
                    ).copyWith(fontSize: 10.5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// HEADER DOODLE CUSTOM PAINTER (Crayons, Books, Toys, Stars)
// =============================================================================
class _LearningPlayHeaderDoodlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = const Color(0xFFAB47BC).withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final fillPaint = Paint()
      ..color = const Color(0xFFFFD54F).withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;

    // Mini cute open book doodle at top right
    final bookPath = Path();
    bookPath.moveTo(size.width - 65, 18);
    bookPath.quadraticBezierTo(size.width - 50, 24, size.width - 35, 18);
    bookPath.lineTo(size.width - 35, 34);
    bookPath.quadraticBezierTo(size.width - 50, 40, size.width - 65, 34);
    bookPath.close();
    canvas.drawPath(bookPath, fillPaint);
    canvas.drawPath(bookPath, strokePaint);

    // Decorative star
    canvas.drawCircle(
      Offset(size.width - 90, 30),
      3.5,
      Paint()..color = const Color(0xFFFFB74D).withValues(alpha: 0.35),
    );

    // Mini puzzle loop doodle at bottom right
    final puzzlePath = Path();
    puzzlePath.addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width - 45, size.height - 24, 18, 14),
        const Radius.circular(4),
      ),
    );
    canvas.drawPath(
      puzzlePath,
      strokePaint..color = const Color(0xFF42A5F5).withValues(alpha: 0.2),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
