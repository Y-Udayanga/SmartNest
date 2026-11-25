import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/dashboard_states.dart';
import '../../../../data/models/child_observation_model.dart';
import '../../data/models/development_models.dart';
import '../../data/repositories/development_repository.dart';
import 'development_observation_history_screen.dart';
import 'development_progress_charts_screen.dart';
import '../../../parent/presentation/screens/parent_home_activity_suggestions_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Reusable dynamic screen allowing parents and educators to explore
/// a child's documented learning experiences across any of the 8 early-learning categories.
class DevelopmentCategoryDetailScreen extends StatefulWidget {
  final DevelopmentCategoryType initialCategory;

  const DevelopmentCategoryDetailScreen({
    super.key,
    this.initialCategory = DevelopmentCategoryType.communicationAndLanguage,
  });

  @override
  State<DevelopmentCategoryDetailScreen> createState() =>
      _DevelopmentCategoryDetailScreenState();
}

class _DevelopmentCategoryDetailScreenState
    extends State<DevelopmentCategoryDetailScreen>
    with SingleTickerProviderStateMixin {
  final _repo = DevelopmentRepository.instance;

  late DevelopmentCategoryType _selectedCategory;
  DateFilterOption _selectedDateFilter = DateFilterOption.allRecords;
  bool _isIndicatorsGuideExpanded = false;

  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    _repo.addListener(_onRepoChanged);

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));

    _animController.forward();
  }

  @override
  void dispose() {
    _repo.removeListener(_onRepoChanged);
    _animController.dispose();
    super.dispose();
  }

  void _onRepoChanged() {
    if (mounted) setState(() {});
  }

  void _onCategorySelected(DevelopmentCategoryType category) {
    if (_selectedCategory == category) return;
    setState(() {
      _selectedCategory = category;
    });
    _animController.reset();
    _animController.forward();
  }

  void _onDateFilterSelected(DateFilterOption filter) {
    if (_selectedDateFilter == filter) return;
    setState(() {
      _selectedDateFilter = filter;
    });
    _animController.reset();
    _animController.forward();
  }

  @override
  Widget build(BuildContext context) {
    final child = _repo.currentChild;
    final filteredObs = _repo.getCategoryFilteredObservations(
      child.id,
      _selectedCategory,
      dateFilter: _selectedDateFilter,
    );
    final stats = _repo.getCategoryOverviewStats(
      child.id,
      _selectedCategory,
      dateFilter: _selectedDateFilter,
    );
    final classroomActivities = _repo.getCategoryClassroomActivities(_selectedCategory);
    final homeSuggestions = _repo.getCategoryHomeSuggestions(_selectedCategory);
    final teacherFeedback = _repo.getTeacherFeedback(child.id, _selectedCategory);

    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          _selectedCategory.displayName,
          style: AppTextStyles.sectionHeading(
            fontSize: 18,
            color: context.palette.textPrimary,
          ),
        ),
        backgroundColor: context.palette.card,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          key: const Key('category_detail_back_button'),
          icon:  Icon(
            Icons.arrow_back_ios_new_rounded,
            color: context.palette.textPrimary,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // Role visibility indicator / toggle (for testing parent vs educator view)
          GestureDetector(
            key: const Key('category_role_toggle_button'),
            onTap: () => _repo.toggleViewRole(),
            child: Container(
              margin: const EdgeInsets.only(right: 14),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _repo.isEducatorView
                    ? context.palette.peachTint
                    : context.palette.skyTint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _repo.isEducatorView
                      ? AppColors.peachDark.withValues(alpha: 0.3)
                      : AppColors.skyBlueDark.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _repo.isEducatorView
                        ? Icons.school_rounded
                        : Icons.family_restroom_rounded,
                    size: 14,
                    color: _repo.isEducatorView
                        ? AppColors.peachDark
                        : AppColors.skyBlueDark,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _repo.isEducatorView ? 'Educator View' : 'Parent View',
                    style: AppTextStyles.caption(
                      color: _repo.isEducatorView
                          ? AppColors.peachDark
                          : AppColors.skyBlueDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Horizontal Category Tabs (Dynamic Switcher for all 8 categories)
          _buildCategoryTabBar(),

          // Main scrollable content
          Expanded(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  children: [
                    // 1. Category Header & Child Context Card
                    _buildCategoryHeaderCard(child),
                    const SizedBox(height: 16),

                    // 2. Date Filter Bar (This Week, This Month, Previous Month, All Records)
                    _buildDateFilterBar(),
                    const SizedBox(height: 16),

                    // 3. Category Activity Overview Cards (Dynamic Statistics)
                    _buildCategoryActivityOverview(stats),
                    const SizedBox(height: 16),

                    // 4. Qualitative Learning Indicators Guide (Collapsible Explanations)
                    _buildQualitativeIndicatorsGuide(),
                    const SizedBox(height: 16),

                    // 5. Teacher Feedback & Pedagogical Reflection
                    _buildTeacherFeedbackSection(teacherFeedback),
                    const SizedBox(height: 16),

                    // 6. Observed Learning Experiences (Filtered Observations)
                    _buildObservedExperiencesSection(filteredObs, child.name),
                    const SizedBox(height: 20),

                    // 7. Recent Classroom Activity Examples
                    _buildClassroomActivitiesSection(classroomActivities),
                    const SizedBox(height: 20),

                    // 8. Home Learning Ideas (2-3 Suggestions + CTA)
                    _buildHomeLearningSection(homeSuggestions),
                    const SizedBox(height: 24),

                    // 9. Connected Quick Navigation Bar
                    _buildQuickNavigationSection(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- 1. HORIZONTAL CATEGORY TABS ---
  Widget _buildCategoryTabBar() {
    return Container(
      color: context.palette.card,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SizedBox(
        height: 42,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: DevelopmentCategoryType.values.length,
          separatorBuilder: (context, index) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final cat = DevelopmentCategoryType.values[index];
            final isSelected = cat == _selectedCategory;

            return ChoiceChip(
              key: Key('category_tab_${cat.name}'),
              selected: isSelected,
              showCheckmark: false,
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(cat.emoji, style: const TextStyle(fontSize: 13)),
                  const SizedBox(width: 6),
                  Text(
                    cat.displayName,
                    style: AppTextStyles.caption(
                      color: isSelected ? Colors.white : context.palette.textPrimary,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
              selectedColor: cat.accentColor,
              backgroundColor: isSelected ? cat.accentColor : context.palette.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: isSelected ? cat.accentColor : context.palette.border,
                ),
              ),
              onSelected: (selected) {
                if (selected) {
                  _onCategorySelected(cat);
                }
              },
            );
          },
        ),
      ),
    );
  }

  // --- 2. CATEGORY HEADER & CHILD CONTEXT ---
  Widget _buildCategoryHeaderCard(dynamic child) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _selectedCategory.accentColor.withValues(alpha: 0.25),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: _selectedCategory.accentColor.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Large Category Emoji Avatar
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: SmartNestPalette.active.surfaceFor(_selectedCategory.pastelColor),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _selectedCategory.accentColor.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    _selectedCategory.emoji,
                    style: const TextStyle(fontSize: 28),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Category Title and Selected Child Pill
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedCategory.displayName,
                      style: AppTextStyles.sectionHeading(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: context.palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Child Context Pill
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: context.palette.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: context.palette.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ChildAvatar(
                            emoji: child.avatarEmoji,
                            radius: 18,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '${child.name} • ${child.formattedAge} • ${child.className.isNotEmpty ? child.className : 'Grade Nursery'}',
                              style: AppTextStyles.caption(
                                color: context.palette.textSecondary,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                              ),
                              overflow: TextOverflow.ellipsis,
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
          const SizedBox(height: 14),
          // Simple, Parent-Friendly Category Description (Non-diagnostic)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SmartNestPalette.active.surfaceFor(_selectedCategory.pastelColor),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _selectedCategory.accentColor.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: _selectedCategory.accentColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _selectedCategory.parentFriendlyDescription,
                    style: AppTextStyles.body(
                      color: context.palette.textPrimary,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- 3. DATE FILTER BAR ---
  Widget _buildDateFilterBar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
             Icon(Icons.date_range_rounded, size: 16, color: context.palette.textPrimary),
            const SizedBox(width: 6),
            Text(
              'Observation Period',
              style: AppTextStyles.cardTitle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: DateFilterOption.values.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final filter = DateFilterOption.values[index];
              final isSelected = filter == _selectedDateFilter;

              return ChoiceChip(
                key: Key('date_filter_${filter.name}'),
                selected: isSelected,
                showCheckmark: false,
                label: Text(
                  filter.label,
                  style: AppTextStyles.caption(
                    color: isSelected ? Colors.white : context.palette.textPrimary,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
                selectedColor: _selectedCategory.accentColor,
                backgroundColor: context.palette.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: isSelected
                        ? _selectedCategory.accentColor
                        : context.palette.border,
                  ),
                ),
                onSelected: (selected) {
                  if (selected) {
                    _onDateFilterSelected(filter);
                  }
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // --- 4. CATEGORY ACTIVITY OVERVIEW (4 STATS) ---
  Widget _buildCategoryActivityOverview(Map<String, dynamic> stats) {
    final int obsCount = stats['observationCount'] as int? ?? 0;
    final int actCount = stats['activityCount'] as int? ?? 0;
    final DateTime? latestDate = stats['latestDate'] as DateTime?;
    final LearningObservationIndicator latestIndicator =
        stats['latestIndicator'] as LearningObservationIndicator? ??
            LearningObservationIndicator.notObserved;

    final formattedDate = latestDate != null
        ? DateFormat('MMM d, yyyy').format(latestDate)
        : 'None in period';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06273449),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Activity Overview'.tr(),
                style: AppTextStyles.cardTitle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: SmartNestPalette.active.surfaceFor(_selectedCategory.pastelColor),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _selectedDateFilter.label,
                  style: AppTextStyles.caption(
                    color: _selectedCategory.accentColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildOverviewStatCard(
                  key: const Key('stat_recorded_observations'),
                  icon: Icons.visibility_rounded,
                  label: 'Observations',
                  value: '$obsCount',
                  badgeColor: AppColors.skyBlueDark,
                  bgColor: context.palette.skyTint,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildOverviewStatCard(
                  key: const Key('stat_classroom_activities'),
                  icon: Icons.school_rounded,
                  label: 'Activities',
                  value: '$actCount',
                  badgeColor: AppColors.mintGreenDark,
                  bgColor: context.palette.mintTint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildOverviewStatCard(
                  key: const Key('stat_latest_date'),
                  icon: Icons.calendar_today_rounded,
                  label: 'Latest Observation',
                  value: formattedDate,
                  badgeColor: AppColors.yellowDark,
                  bgColor: context.palette.yellowTint,
                  isDenseText: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: SmartNestPalette.active.surfaceFor(latestIndicator.backgroundColor),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: latestIndicator.color.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(latestIndicator.emoji, style: const TextStyle(fontSize: 14)),
                          const SizedBox(width: 6),
                          Text(
                            'Latest Indicator',
                            style: AppTextStyles.caption(
                              color: context.palette.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        latestIndicator.label,
                        style: AppTextStyles.cardTitle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: latestIndicator.color,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewStatCard({
    required Key key,
    required IconData icon,
    required String label,
    required String value,
    required Color badgeColor,
    required Color bgColor,
    bool isDenseText = false,
  }) {
    return Container(
      key: key,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: badgeColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: badgeColor),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: AppTextStyles.caption(
                    color: context.palette.textMuted,
                    fontSize: 11,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: isDenseText
                ? AppTextStyles.caption(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: context.palette.textPrimary,
                  )
                : AppTextStyles.cardTitle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: context.palette.textPrimary,
                  ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // --- 5. QUALITATIVE LEARNING INDICATORS GUIDE ---
  Widget _buildQualitativeIndicatorsGuide() {
    return Material(
      color: context.palette.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side:  BorderSide(color: context.palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: const Key('qualitative_indicators_guide_tile'),
          initiallyExpanded: _isIndicatorsGuideExpanded,
          onExpansionChanged: (val) {
            setState(() => _isIndicatorsGuideExpanded = val);
          },
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: context.palette.mintTint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.psychology_alt_outlined,
              color: AppColors.mintGreenDark,
              size: 20,
            ),
          ),
          title: Text(
            'Qualitative Learning Indicators',
            style: AppTextStyles.cardTitle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            'How educators describe learning moments',
            style: AppTextStyles.caption(
              color: context.palette.textSecondary,
              fontSize: 11,
            ),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
             Divider(height: 1, color: context.palette.border),
            const SizedBox(height: 12),
            _buildIndicatorGuideRow(
              indicator: LearningObservationIndicator.exploring,
              meaning: 'Curiously beginning to engage with this experience and trying out new ideas.',
            ),
            const SizedBox(height: 10),
            _buildIndicatorGuideRow(
              indicator: LearningObservationIndicator.practicing,
              meaning: 'Actively participating and building familiarity through repeated everyday moments.',
            ),
            const SizedBox(height: 10),
            _buildIndicatorGuideRow(
              indicator: LearningObservationIndicator.showingConfidence,
              meaning: 'Comfortably and independently demonstrating this skill in familiar classroom settings.',
            ),
            const SizedBox(height: 10),
            _buildIndicatorGuideRow(
              indicator: LearningObservationIndicator.notObserved,
              meaning: 'Not yet specifically noted during recent classroom sessions.',
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: context.palette.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('📌', style: TextStyle(fontSize: 13)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'SmartNest observations celebrate each child\'s individual path. Indicators represent observational moments and are not tests, formal stages, or standardized ratings.',
                      style: AppTextStyles.caption(
                        color: context.palette.textSecondary,
                        fontSize: 11,
                      ).copyWith(fontStyle: FontStyle.italic),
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

  Widget _buildIndicatorGuideRow({
    required LearningObservationIndicator indicator,
    required String meaning,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: indicator.backgroundColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: indicator.color.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(indicator.emoji, style: const TextStyle(fontSize: 11)),
              const SizedBox(width: 4),
              Text(
                indicator.label,
                style: AppTextStyles.caption(
                  color: indicator.color,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            meaning,
            style: AppTextStyles.body(
              color: context.palette.textSecondary,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  // --- 6. TEACHER FEEDBACK SECTION ---
  Widget _buildTeacherFeedbackSection(CategoryTeacherFeedback feedback) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06273449),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: context.palette.peachTint,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    feedback.teacherAvatar,
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Teacher Feedback & Reflections',
                      style: AppTextStyles.cardTitle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${feedback.teacherName} • ${DateFormat('MMM d').format(feedback.date)}',
                      style: AppTextStyles.caption(
                        color: context.palette.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _repo.isEducatorView
                      ? context.palette.peachTint
                      : context.palette.mintTint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _repo.isEducatorView ? 'Staff Note' : 'Family Summary',
                  style: AppTextStyles.caption(
                    color: _repo.isEducatorView
                        ? AppColors.peachDark
                        : AppColors.mintGreenDark,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Content respecting role visibility
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.palette.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _repo.isEducatorView
                  ? feedback.educatorReflection
                  : feedback.parentVisibleSummary,
              style: AppTextStyles.body(
                color: context.palette.textPrimary,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- 7. OBSERVED LEARNING EXPERIENCES ---
  Widget _buildObservedExperiencesSection(
    List<ChildObservationModel> observations,
    String childName,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Observed Learning Experiences (${observations.length})',
              style: AppTextStyles.sectionHeading(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: context.palette.textPrimary,
              ),
            ),
            Text(
              _repo.isEducatorView ? 'All Staff Records' : 'Parent Visible',
              style: AppTextStyles.caption(
                color: context.palette.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        if (observations.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: context.palette.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: context.palette.border),
            ),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: SmartNestPalette.active.surfaceFor(_selectedCategory.pastelColor),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.search_off_rounded,
                      color: _selectedCategory.accentColor,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'No Observations for ${_selectedDateFilter.label}',
                  style: AppTextStyles.cardTitle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'No observations recorded in ${_selectedCategory.displayName} for $childName during ${_selectedDateFilter.label.toLowerCase()}.',
                  style: AppTextStyles.body(
                    color: context.palette.textSecondary,
                    fontSize: 13,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  key: const Key('reset_date_filter_button'),
                  onPressed: () => _onDateFilterSelected(DateFilterOption.allRecords),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('View All Records'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _selectedCategory.accentColor,
                    side: BorderSide(color: _selectedCategory.accentColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          ...observations.map((obs) => _buildObservationCard(obs)),
      ],
    );
  }

  Widget _buildObservationCard(ChildObservationModel obs) {
    final formattedDate = DateFormat('MMM d, yyyy').format(obs.date);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: obs.isParentVisible
              ? context.palette.border
              : AppColors.peachDark.withValues(alpha: 0.3),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06273449),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Title & Indicator Pill
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  obs.title,
                  style: AppTextStyles.cardTitle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: context.palette.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: obs.indicator.backgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(obs.indicator.emoji, style: const TextStyle(fontSize: 11)),
                    const SizedBox(width: 4),
                    Text(
                      obs.indicator.label,
                      style: AppTextStyles.caption(
                        color: obs.indicator.color,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Date & Teacher Metadata
          Row(
            children: [
               Icon(Icons.calendar_today_rounded, size: 12, color: context.palette.textMuted),
              const SizedBox(width: 4),
              Text(
                formattedDate,
                style: AppTextStyles.caption(
                  color: context.palette.textMuted,
                  fontSize: 11,
                ),
              ),
              const SizedBox(width: 10),
               Icon(Icons.person_outline_rounded, size: 12, color: context.palette.textMuted),
              const SizedBox(width: 4),
              Text(
                'Ms. Elena Rostova',
                style: AppTextStyles.caption(
                  color: context.palette.textMuted,
                  fontSize: 11,
                ),
              ),
              if (!obs.isParentVisible) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: context.palette.peachTint,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Educator Only',
                    style: AppTextStyles.caption(
                      color: AppColors.peachDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 9,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),

          // Observation Description
          Text(
            obs.description,
            style: AppTextStyles.body(
              color: context.palette.textPrimary,
              fontSize: 13,
            ),
          ),

          // Teacher Notes (if present)
          if (obs.observationNotes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: context.palette.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Icon(Icons.notes_rounded, size: 14, color: context.palette.textSecondary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      obs.observationNotes,
                      style: AppTextStyles.caption(
                        color: context.palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Learning Milestone Tag
          if (obs.learningMilestone.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  size: 14,
                  color: AppColors.mintGreenDark,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Milestone: ${obs.learningMilestone}',
                    style: AppTextStyles.caption(
                      color: AppColors.mintGreenDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // --- 8. RECENT CLASSROOM ACTIVITIES ---
  Widget _buildClassroomActivitiesSection(
    List<CategoryActivityExample> activities,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
             Icon(Icons.school_rounded, size: 18, color: context.palette.textPrimary),
            const SizedBox(width: 6),
            Text(
              'Classroom Activity Examples (${activities.length})',
              style: AppTextStyles.sectionHeading(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: context.palette.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Engaging learning stations and group activities exploring this domain',
          style: AppTextStyles.caption(
            color: context.palette.textSecondary,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 12),

        ...activities.map((act) => _buildClassroomActivityCard(act)),
      ],
    );
  }

  Widget _buildClassroomActivityCard(CategoryActivityExample act) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x04273449),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(act.emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  act.title,
                  style: AppTextStyles.cardTitle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: context.palette.background,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  act.duration,
                  style: AppTextStyles.caption(
                    color: context.palette.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            act.description,
            style: AppTextStyles.body(
              color: context.palette.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 10),

          // Learning Focus Tags
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: act.learningFocus.map((focus) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: SmartNestPalette.active.surfaceFor(_selectedCategory.pastelColor),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '# $focus',
                  style: AppTextStyles.caption(
                    color: _selectedCategory.accentColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 10,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // --- 9. HOME LEARNING IDEAS ---
  Widget _buildHomeLearningSection(
    List<CategoryHomeSuggestion> suggestions,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
             Icon(Icons.home_rounded, size: 18, color: context.palette.textPrimary),
            const SizedBox(width: 6),
            Text(
              'Home Learning Ideas (${suggestions.length})',
              style: AppTextStyles.sectionHeading(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: context.palette.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Playful follow-ups to nurture curiosity and bonding at home',
          style: AppTextStyles.caption(
            color: context.palette.textSecondary,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 12),

        ...suggestions.map((sug) => _buildHomeSuggestionCard(sug)),

        const SizedBox(height: 8),
        // Explore All Home Suggestions CTA
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _selectedCategory.accentColor.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: context.palette.card,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text('🏡', style: TextStyle(fontSize: 22)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'More Home Activities',
                      style: AppTextStyles.cardTitle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Discover curated weekend ideas & sensory play recipes.',
                      style: AppTextStyles.caption(
                        color: context.palette.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                key: const Key('open_home_activities_button'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ParentHomeActivitySuggestionsScreen(),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _selectedCategory.accentColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Explore', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHomeSuggestionCard(CategoryHomeSuggestion sug) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x04273449),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(sug.emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  sug.title,
                  style: AppTextStyles.cardTitle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: context.palette.mintTint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  sug.duration,
                  style: AppTextStyles.caption(
                    color: AppColors.mintGreenDark,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Materials required
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
               Icon(Icons.inventory_2_outlined, size: 14, color: context.palette.textMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Materials: ${sug.materials}',
                  style: AppTextStyles.caption(
                    color: context.palette.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Instructions
          Text(
            sug.instructions,
            style: AppTextStyles.body(
              color: context.palette.textPrimary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // --- 10. CONNECTED QUICK NAVIGATION BAR ---
  Widget _buildQuickNavigationSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Explore Module Views'.tr(),
            style: AppTextStyles.cardTitle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildNavigationButton(
                  key: const Key('nav_to_observation_history'),
                  icon: Icons.history_edu_rounded,
                  label: 'Observation History',
                  color: AppColors.skyBlueDark,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DevelopmentObservationHistoryScreen(
                          initialCategory: _selectedCategory,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildNavigationButton(
                  key: const Key('nav_to_progress_charts'),
                  icon: Icons.bar_chart_rounded,
                  label: 'Progress Charts',
                  color: AppColors.mintGreenDark,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const DevelopmentProgressChartsScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationButton({
    required Key key,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: AppTextStyles.caption(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
