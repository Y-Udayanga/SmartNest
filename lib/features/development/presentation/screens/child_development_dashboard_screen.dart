import 'package:flutter/material.dart';

import '../../../../core/widgets/parent_page_scroll_view.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dashboard_states.dart';
import '../../data/models/development_models.dart';
import '../../data/repositories/development_repository.dart';
import '../widgets/development_header.dart';
import '../widgets/development_child_selector.dart';
import '../widgets/learning_overview_cards.dart';
import '../widgets/development_category_grid.dart';
import '../widgets/recent_observations_section.dart';
import '../widgets/learning_highlights_carousel.dart';
import '../widgets/growth_passport_preview_card.dart';
import '../widgets/smartnest_ai_insight_card.dart';
import '../widgets/development_quick_navigation.dart';
import 'development_category_detail_screen.dart';
import 'development_observation_history_screen.dart';
import 'development_progress_charts_screen.dart';
import 'development_growth_passport_screen.dart';
import 'development_monthly_report_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';
import '../../../../core/widgets/dashboard_footer.dart';
import '../../../../core/widgets/smartnest_dashboard_app_bar.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../parent/presentation/session/parent_child_scope.dart';

/// Child Development Dashboard Screen ("My Learning Journey")
///
/// Comprehensive early-childhood development dashboard providing an overview of
/// a child's observed learning experiences, interests, participation, and recent milestones.
/// Establishes the module's visual foundation and interactive navigation.
class ChildDevelopmentDashboardScreen extends StatefulWidget {
  final bool showAppBarBackButton;
  final DevelopmentRepository? repository;

  const ChildDevelopmentDashboardScreen({
    super.key,
    this.showAppBarBackButton = false,
    this.repository,
  });

  @override
  State<ChildDevelopmentDashboardScreen> createState() =>
      _ChildDevelopmentDashboardScreenState();
}

class _ChildDevelopmentDashboardScreenState
    extends State<ChildDevelopmentDashboardScreen>
    with SingleTickerProviderStateMixin {
  DevelopmentRepository get _repo =>
      widget.repository ?? DevelopmentRepository.instance;

  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(
          CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
        );

    _repo.addListener(_onRepoChanged);
    _animController.forward();
    _syncAttachedChildren();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAttachedChildren();
  }

  void _syncAttachedChildren() {
    final attached = ParentChildSessionBinding.attached?.authorizedChildren;
    if (_repo.children.isEmpty && attached != null && attached.isNotEmpty) {
      _repo.setLiveState(children: attached, observations: const []);
      if (_repo.isLiveMode && attached.first.id.isNotEmpty) {
        _repo.loadLiveChildData(attached.first.id);
      }
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    _repo.removeListener(_onRepoChanged);
    super.dispose();
  }

  void _onRepoChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onChildChanged(String newChildId) {
    if (_repo.selectedChildId == newChildId) return;
    _repo.selectChild(newChildId);
    _animController.reset();
    _animController.forward();
  }

  void _openChildSwitcher() {
    DevelopmentChildSelectorSheet.show(
      context,
      children: _repo.children,
      selectedChildId: _repo.selectedChildId,
      onChildSelected: _onChildChanged,
    );
  }

  void _navigateToCategoryDetails(DevelopmentCategoryType category) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            DevelopmentCategoryDetailScreen(initialCategory: category),
      ),
    );
  }

  void _navigateToObservationHistory([
    DevelopmentCategoryType? filterCategory,
  ]) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DevelopmentObservationHistoryScreen(
          initialCategory: filterCategory,
        ),
      ),
    );
  }

  void _navigateToProgressCharts() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const DevelopmentProgressChartsScreen(),
      ),
    );
  }

  void _navigateToGrowthPassport() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const DevelopmentGrowthPassportScreen(),
      ),
    );
  }

  void _navigateToMonthlyReport() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DevelopmentMonthlyReportScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_repo.hasPermissionError) {
      return Scaffold(
        backgroundColor: context.palette.background,
        body: Center(
          key: const Key('development_permission_denied'),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: AppErrorState(
              title: 'Access Restricted',
              message: _repo.errorMessage ?? 'You do not have permission to view development records for this student.',
            ),
          ),
        ),
      );
    }

    if (_repo.isLoading) {
      return Scaffold(
        backgroundColor: context.palette.background,
        body: Center(
          key: Key('development_loading_indicator'),
          child: AppLoadingIndicator(message: 'Loading learning journey...'),
        ),
      );
    }

    if (_repo.errorMessage != null) {
      return Scaffold(
        backgroundColor: context.palette.background,
        appBar: widget.showAppBarBackButton
            ? SmartNestDashboardAppBar(
                role: UserRole.parent,
                title: 'Child Development',
                showLogout: false,
              )
            : null,
        bottomNavigationBar: widget.showAppBarBackButton
            ? const DashboardFooter()
            : null,
        body: Center(
          key: const Key('development_error_state'),
          child: AppErrorState(
            message: _repo.errorMessage!,
            onRetry: () => _repo.selectedChildId.isEmpty
                ? _repo.loadLiveChildren()
                : _repo.loadLiveChildData(_repo.selectedChildId),
          ),
        ),
      );
    }
    if (_repo.children.isEmpty) {
      return Scaffold(
        backgroundColor: context.palette.background,
        appBar: widget.showAppBarBackButton
            ? SmartNestDashboardAppBar(
                role: UserRole.parent,
                title: 'Child Development',
                showLogout: false,
              )
            : null,
        bottomNavigationBar: widget.showAppBarBackButton
            ? const DashboardFooter()
            : null,
        body: AppEmptyState(
          key: const Key('development_no_children'),
          title: 'No learning records yet',
          message:
              'Learning records appear when a child is linked to your account.',
          icon: Icons.school_outlined,
          actionLabel: 'Refresh',
          onAction: _repo.loadLiveChildren,
        ),
      );
    }
    final currentChild = _repo.currentChild;
    final stats = _repo.getSummaryStats(currentChild.id);
    final categorySummaries = _repo.getCategorySummaries(currentChild.id);
    final recentObservations = _repo.getRecentObservations(
      currentChild.id,
      limit: 3,
    );
    final highlights = _repo.getHighlights(currentChild.id);
    final latestPassportEntry = _repo.getLatestPassportEntry(currentChild.id);
    final aiInsight = _repo.getAiInsight(currentChild.id);

    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: widget.showAppBarBackButton
          ? SmartNestDashboardAppBar(
              role: UserRole.parent,
              title: 'Child Development',
              showLogout: false,
            )
          : null,
      bottomNavigationBar: widget.showAppBarBackButton
          ? const DashboardFooter()
          : null,
      body: RefreshIndicator(
        color: AppColors.skyBlueDark,
        onRefresh: () async {
          if (_repo.isLiveMode) {
            await _repo.loadLiveChildData(_repo.selectedChildId);
          } else {
            setState(() {});
          }
        },
        child: ParentPageScrollView(
          padding: EdgeInsets.zero,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header (Visual Foundation, Child Info & Playful Gradient)
              DevelopmentHeader(
                child: currentChild,
                onSelectChild: _openChildSwitcher,
                isEducatorView: _repo.isEducatorView,
                onToggleRoleView: () => _repo.toggleViewRole(),
              ),

              // Animated Dashboard Body with smooth child-switch transitions
              AnimatedBuilder(
                animation: _animController,
                builder: (context, child) {
                  return FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: child,
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 9. Quick Navigation (One-tap access to all 5 module sub-screens)
                      DevelopmentQuickNavigation(
                        onCategoryDetails: () => _navigateToCategoryDetails(
                          DevelopmentCategoryType.communicationAndLanguage,
                        ),
                        onObservationHistory: () =>
                            _navigateToObservationHistory(),
                        onProgressCharts: _navigateToProgressCharts,
                        onGrowthPassport: _navigateToGrowthPassport,
                        onMonthlyReport: _navigateToMonthlyReport,
                      ),
                      const SizedBox(height: 22),

                      // 3. Learning Overview (4 Summary Cards, no score)
                      LearningOverviewCards(
                        stats: stats,
                        onObservationsTap: () =>
                            _navigateToObservationHistory(),
                        onActivitiesTap: () => _navigateToProgressCharts(),
                        onMilestonesTap: () => _navigateToGrowthPassport(),
                        onCategoriesTap: () => _navigateToCategoryDetails(
                          DevelopmentCategoryType.communicationAndLanguage,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // 8. SmartNest AI Learning Insight Card
                      if (!_repo.isLiveMode ||
                          _repo.hasAiInsight(currentChild.id))
                        SmartNestAiInsightCard(
                          insight: aiInsight,
                          onTryActivity: () => _navigateToCategoryDetails(
                            aiInsight.relevantCategory,
                          ),
                        ),
                      const SizedBox(height: 24),

                      // 6. Learning Highlights Carousel
                      LearningHighlightsCarousel(
                        highlights: highlights,
                        onHighlightTap: (item) => _navigateToGrowthPassport(),
                      ),
                      const SizedBox(height: 24),

                      // 7. Growth Passport Preview Card
                      GrowthPassportPreviewCard(
                        latestEntry: latestPassportEntry,
                        onViewPassport: _navigateToGrowthPassport,
                      ),
                      const SizedBox(height: 24),

                      // 4. Development Category Grid (8 interactive cards)
                      DevelopmentCategoryGrid(
                        categories: categorySummaries,
                        onCategorySelected: _navigateToCategoryDetails,
                      ),
                      const SizedBox(height: 24),

                      // 5. Recent Observations (Parent-visible with "View All" CTA)
                      RecentObservationsSection(
                        observations: recentObservations,
                        onViewAllTap: () => _navigateToObservationHistory(),
                        onObservationTap: (obs) {
                          _navigateToCategoryDetails(
                            DevelopmentCategoryType.fromString(obs.domain),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
