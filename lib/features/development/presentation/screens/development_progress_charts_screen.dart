import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../../../core/widgets/dashboard_states.dart';
import '../../../../data/models/child_observation_model.dart';
import '../../data/models/development_models.dart';
import '../../data/models/development_chart_models.dart';
import '../../data/repositories/development_repository.dart';
import 'development_category_detail_screen.dart';
import 'development_observation_history_screen.dart';
import 'development_monthly_report_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Modern, interactive Child Progress Charts Screen illustrating patterns
/// in children's documented learning experiences without unsupported numerical scores.
class DevelopmentProgressChartsScreen extends StatefulWidget {
  const DevelopmentProgressChartsScreen({super.key});

  @override
  State<DevelopmentProgressChartsScreen> createState() =>
      _DevelopmentProgressChartsScreenState();
}

class _DevelopmentProgressChartsScreenState
    extends State<DevelopmentProgressChartsScreen>
    with SingleTickerProviderStateMixin {
  final _repo = DevelopmentRepository.instance;

  ChartReportingPeriod _selectedPeriod = ChartReportingPeriod.thisMonth;
  DateTimeRange? _customDateRange;
  DevelopmentCategoryType _selectedCategory = DevelopmentCategoryType.creativityAndImagination;
  int? _selectedTimelinePointIndex;

  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _repo.addListener(_onRepoChanged);

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOut,
    );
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

  void _triggerAnimation() {
    _animController.reset();
    _animController.forward();
  }

  Future<void> _pickCustomDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _customDateRange ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 30)),
            end: now,
          ),
    );

    if (picked != null) {
      setState(() {
        _customDateRange = picked;
        _selectedPeriod = ChartReportingPeriod.custom;
      });
      _triggerAnimation();
    }
  }

  @override
  Widget build(BuildContext context) {
    final child = _repo.currentChild;
    final observations = _repo.getFilteredObservations(child.id, parentOnly: !_repo.isEducatorView);
    final aggregator = DevelopmentChartDataAggregator(
      observations: observations,
      period: _selectedPeriod,
      customRange: _customDateRange,
    );

    final totalObs = aggregator.totalObservations;
    final categoriesCount = aggregator.categoriesExploredCount;
    final timelinePoints = aggregator.computeTimelinePoints();
    final categoryDist = aggregator.computeCategoryDistribution();
    final qualitativeTrends = aggregator.computeQualitativeTrends();
    final activityCategories = aggregator.computeActivityCategories();
    final milestonesCount = _repo.getMilestones(child.id).length;
    final activitiesCount = aggregator.periodObservations.length + 3;

    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          'Learning Progress',
          style: AppTextStyles.sectionHeading(fontSize: 18, color: context.palette.textPrimary),
        ),
        backgroundColor: context.palette.card,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          key: const Key('progress_charts_back_button'),
          icon:  Icon(Icons.arrow_back_ios_new_rounded, color: context.palette.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // Role toggle pill (Parent View vs Teacher View)
          GestureDetector(
            key: const Key('charts_role_toggle_button'),
            onTap: () {
              _repo.toggleViewRole();
              _triggerAnimation();
            },
            child: Container(
              margin: const EdgeInsets.only(right: 14),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _repo.isEducatorView ? context.palette.peachTint : context.palette.skyTint,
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
                    _repo.isEducatorView ? Icons.school_rounded : Icons.family_restroom_rounded,
                    size: 14,
                    color: _repo.isEducatorView ? AppColors.peachDark : AppColors.skyBlueDark,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _repo.isEducatorView ? 'Teacher View' : 'Parent View',
                    style: AppTextStyles.caption(
                      color: _repo.isEducatorView ? AppColors.peachDark : AppColors.skyBlueDark,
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
          // 1. Header & Period Selector Container
          Container(
            color: context.palette.card,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              children: [
                _buildHeaderBanner(child),
                const SizedBox(height: 12),
                _buildPeriodSelector(),
              ],
            ),
          ),

          // Main Scrollable Chart Content
          Expanded(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                children: [
                  // 2. Progress Overview Cards (4 summary cards)
                  _buildProgressOverviewSection(
                    totalObs: totalObs,
                    categoriesCount: categoriesCount,
                    activitiesCount: activitiesCount,
                    milestonesCount: milestonesCount,
                  ),
                  const SizedBox(height: 16),

                  if (totalObs == 0) ...[
                    // Empty state for selected period
                    _buildEmptyPeriodState(child.name),
                  ] else ...[
                    // 3. Observation Timeline Chart (Interactive Column Chart)
                    _buildTimelineChartSection(timelinePoints),
                    const SizedBox(height: 16),

                    // 4. Learning Category Distribution Chart (8 Categories)
                    _buildCategoryDistributionSection(categoryDist),
                    const SizedBox(height: 16),

                    // 5. Category-Specific Details (when category selected)
                    _buildCategoryDetailCard(child.id),
                    const SizedBox(height: 16),

                    // 6. Qualitative Observation Trends (Stacked Distribution)
                    _buildQualitativeTrendsSection(qualitativeTrends),
                    const SizedBox(height: 16),

                    // 7. Classroom Activity Chart (Participation by Domain)
                    _buildClassroomActivityChartSection(activityCategories),
                    const SizedBox(height: 16),

                    // 8. Simulated AI Learning Insight Card
                    if (!_repo.isLiveMode)
                    _buildAiLearningInsightCard(aggregator.computeInsightText(child.name)),
                    const SizedBox(height: 20),
                  ],

                  // 9. Connected Navigation Bar
                  _buildConnectedNavigationSection(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- 1. HEADER BANNER ---
  Widget _buildHeaderBanner(dynamic child) {
    final periodText = _selectedPeriod == ChartReportingPeriod.custom && _customDateRange != null
        ? '${DateFormat('MMM d').format(_customDateRange!.start)} – ${DateFormat('MMM d').format(_customDateRange!.end)}'
        : _selectedPeriod.label;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.palette.card,
        gradient: context.palette.isDark
            ? LinearGradient(
                colors: [
                  context.palette.card,
                  Color.alphaBlend(
                    context.palette.lavender.withValues(alpha: 0.08),
                    context.palette.card,
                  ),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [Color(0xFFEFF6FF), Color(0xFFFAF5FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.border),
      ),
      child: Row(
        children: [
          ChildAvatar(
            emoji: child.avatarEmoji,
            radius: 26,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      child.name,
                      style: AppTextStyles.cardTitle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: context.palette.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: context.palette.isDark
                            ? context.palette.skyTint
                            : context.palette.card,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: context.palette.isDark
                              ? context.palette.sky.withValues(alpha: 0.3)
                              : context.palette.border,
                        ),
                      ),
                      child: Text(
                        'Period: $periodText',
                        style: AppTextStyles.caption(
                          color: context.palette.isDark
                              ? context.palette.sky
                              : AppColors.skyBlueDark,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Exploring every step of the learning journey!'.tr(),
                  style: AppTextStyles.caption(
                    color: context.palette.textSecondary,
                    fontSize: 11,
                  ).copyWith(fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: context.palette.isDark
                  ? context.palette.surfaceFor(context.palette.card)
                  : context.palette.card,
              shape: BoxShape.circle,
              border: Border.all(color: context.palette.border),
            ),
            child: const Text('📊', style: TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
  }

  // --- 2. REPORTING PERIOD SELECTOR ---
  Widget _buildPeriodSelector() {
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: ChartReportingPeriod.values.length,
        separatorBuilder: (context, index) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final p = ChartReportingPeriod.values[index];
          final isSelected = p == _selectedPeriod;

          return ChoiceChip(
            key: Key('period_filter_${p.name}'),
            selected: isSelected,
            showCheckmark: false,
            label: Text(
              p.label,
              style: AppTextStyles.caption(
                color: isSelected ? Colors.white : context.palette.textPrimary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 11.5,
              ),
            ),
            selectedColor: AppColors.skyBlueDark,
            backgroundColor: context.palette.background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(
                color: isSelected ? AppColors.skyBlueDark : context.palette.border,
              ),
            ),
            onSelected: (selected) {
              if (p == ChartReportingPeriod.custom) {
                _pickCustomDateRange();
              } else if (selected) {
                setState(() {
                  _selectedPeriod = p;
                  _selectedTimelinePointIndex = null;
                });
                _triggerAnimation();
              }
            },
          );
        },
      ),
    );
  }

  // --- 3. PROGRESS OVERVIEW SECTION (4 CARDS) ---
  Widget _buildProgressOverviewSection({
    required int totalObs,
    required int categoriesCount,
    required int activitiesCount,
    required int milestonesCount,
  }) {
    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            key: const Key('stat_total_observations'),
            icon: Icons.visibility_rounded,
            title: 'Observations',
            value: '$totalObs',
            color: AppColors.skyBlueDark,
            bgColor: context.palette.skyTint,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildSummaryCard(
            key: const Key('stat_categories_explored'),
            icon: Icons.category_rounded,
            title: 'Categories',
            value: '$categoriesCount of 8',
            color: AppColors.mintGreenDark,
            bgColor: context.palette.mintTint,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildSummaryCard(
            key: const Key('stat_activities_recorded'),
            icon: Icons.school_rounded,
            title: 'Activities',
            value: '$activitiesCount',
            color: AppColors.yellowDark,
            bgColor: context.palette.yellowTint,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildSummaryCard(
            key: const Key('stat_milestones_documented'),
            icon: Icons.celebration_rounded,
            title: 'Milestones',
            value: '$milestonesCount',
            color: AppColors.lavenderDark,
            bgColor: context.palette.lavenderTint,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required Key key,
    required IconData icon,
    required String title,
    required String value,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x04273449),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
            child: Icon(icon, size: 12, color: color),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppTextStyles.cardTitle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: context.palette.textPrimary,
            ),
          ),
          Text(
            title,
            style: AppTextStyles.caption(
              color: context.palette.textMuted,
              fontSize: 9.5,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // --- 4. OBSERVATION TIMELINE CHART ---
  Widget _buildTimelineChartSection(List<ObservationTimelinePoint> points) {
    final maxCount = points.fold<int>(0, (prev, p) => p.count > prev ? p.count : prev);
    final chartMax = maxCount > 4 ? maxCount + 1 : 5;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(color: Color(0x06273449), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header & Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Observation Timeline',
                style: AppTextStyles.cardTitle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.skyBlueDark,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Recorded Observations',
                    style: AppTextStyles.caption(color: context.palette.textMuted, fontSize: 10.5),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Interactive Tooltip if column tapped
          if (_selectedTimelinePointIndex != null &&
              _selectedTimelinePointIndex! < points.length) ...[
            Container(
              key: const Key('timeline_tooltip'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: context.palette.skyTint,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.skyBlueDark.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.info_outline_rounded, size: 14, color: AppColors.skyBlueDark),
                  const SizedBox(width: 6),
                  Text(
                    '${points[_selectedTimelinePointIndex!].label} (${points[_selectedTimelinePointIndex!].dateRangeText}): ${points[_selectedTimelinePointIndex!].count} observations recorded',
                    style: AppTextStyles.caption(
                      color: AppColors.skyBlueDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Bar Visualization
          SizedBox(
            height: 130,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: points.asMap().entries.map((entry) {
                final idx = entry.key;
                final point = entry.value;
                final isSelected = _selectedTimelinePointIndex == idx;
                final heightFactor = point.count / chartMax;

                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedTimelinePointIndex = isSelected ? null : idx;
                      });
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        // Count label above bar
                        if (point.count > 0)
                          Text(
                            '${point.count}',
                            style: AppTextStyles.caption(
                              color: isSelected ? AppColors.skyBlueDark : context.palette.textSecondary,
                              fontWeight: FontWeight.w800,
                              fontSize: 10,
                            ),
                          ),
                        const SizedBox(height: 4),
                        // Bar Column
                        Container(
                          height: (heightFactor * 80).clamp(6.0, 80.0),
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.skyBlueDark : const Color(0xFFBAE6FD),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                            border: isSelected
                                ? Border.all(color: AppColors.skyBlueDark, width: 1.5)
                                : null,
                          ),
                        ),
                        const SizedBox(height: 6),
                        // Bottom Label
                        Text(
                          point.label,
                          style: AppTextStyles.caption(
                            color: isSelected ? context.palette.textPrimary : context.palette.textMuted,
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                            fontSize: 10,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
           Divider(height: 1, color: context.palette.border),
          const SizedBox(height: 8),

          // Explanatory note
          Text(
            '📌 This chart shows how many teacher observations were recorded during the selected period. A higher or lower count reflects documented moments, not developmental speed.',
            style: AppTextStyles.caption(
              color: context.palette.textSecondary,
              fontSize: 11,
            ).copyWith(fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }

  // --- 5. LEARNING CATEGORY DISTRIBUTION (8 BARS) ---
  Widget _buildCategoryDistributionSection(List<CategoryDistributionItem> dist) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(color: Color(0x06273449), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Category Distribution',
                style: AppTextStyles.cardTitle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              Text(
                'Tap to inspect records',
                style: AppTextStyles.caption(color: context.palette.textMuted, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 12),

          ...dist.map((item) {
            final isSelected = item.category == _selectedCategory;

            return InkWell(
              key: Key('category_bar_${item.category.name}'),
              onTap: () {
                setState(() => _selectedCategory = item.category);
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? item.pastelColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: isSelected
                      ? Border.all(color: item.color.withValues(alpha: 0.5), width: 1.2)
                      : null,
                ),
                child: Row(
                  children: [
                    Text(item.category.emoji, style: const TextStyle(fontSize: 14)),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 140,
                      child: Text(
                        item.category.displayName,
                        style: AppTextStyles.caption(
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: isSelected ? item.color : context.palette.textPrimary,
                          fontSize: 11.5,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Proportional Fill Bar
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: item.percentage.clamp(0.02, 1.0),
                          minHeight: 8,
                          backgroundColor: context.palette.background,
                          valueColor: AlwaysStoppedAnimation<Color>(item.color),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Exact Count Display
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.white : context.palette.background,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${item.count}',
                        style: AppTextStyles.caption(
                          fontWeight: FontWeight.w800,
                          color: isSelected ? item.color : context.palette.textPrimary,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // --- 6. CATEGORY-SPECIFIC DETAILS (WHEN SELECTED) ---
  Widget _buildCategoryDetailCard(String childId) {
    final catObs = _repo.getCategoryFilteredObservations(
      childId,
      _selectedCategory,
      parentOnly: !_repo.isEducatorView,
    );
    final classroomActs = _repo.getCategoryClassroomActivities(_selectedCategory);
    final feedback = _repo.getTeacherFeedback(childId, _selectedCategory);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _selectedCategory.accentColor.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: _selectedCategory.accentColor.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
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
                  color: _selectedCategory.pastelColor,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(_selectedCategory.emoji, style: const TextStyle(fontSize: 18)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedCategory.displayName,
                      style: AppTextStyles.cardTitle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _selectedCategory.accentColor,
                      ),
                    ),
                    Text(
                      '${catObs.length} observations • ${classroomActs.length} curriculum activities',
                      style: AppTextStyles.caption(color: context.palette.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: context.palette.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _repo.isEducatorView ? feedback.educatorReflection : feedback.parentVisibleSummary,
              style: AppTextStyles.body(color: context.palette.textPrimary, fontSize: 12),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('open_category_details_button'),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DevelopmentCategoryDetailScreen(
                      initialCategory: _selectedCategory,
                    ),
                  ),
                );
              },
              icon: Text(_selectedCategory.emoji, style: const TextStyle(fontSize: 14)),
              label: Text('Open ${_selectedCategory.displayName} Details'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _selectedCategory.accentColor,
                side: BorderSide(color: _selectedCategory.accentColor),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- 7. QUALITATIVE OBSERVATION TRENDS (STACKED BAR) ---
  Widget _buildQualitativeTrendsSection(QualitativeTrendSummary trends) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(color: Color(0x06273449), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Qualitative Observation Trends',
            style: AppTextStyles.cardTitle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Distribution of educator observational indicators in this period',
            style: AppTextStyles.caption(color: context.palette.textSecondary, fontSize: 11.5),
          ),
          const SizedBox(height: 14),

          // Stacked Horizontal Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 14,
              child: Row(
                children: [
                  if (trends.showingConfidenceCount > 0)
                    Expanded(
                      flex: (trends.showingConfidenceRatio * 100).toInt(),
                      child: Container(color: AppColors.mintGreenDark),
                    ),
                  if (trends.practicingCount > 0)
                    Expanded(
                      flex: (trends.practicingRatio * 100).toInt(),
                      child: Container(color: AppColors.lavenderDark),
                    ),
                  if (trends.exploringCount > 0)
                    Expanded(
                      flex: (trends.exploringRatio * 100).toInt(),
                      child: Container(color: AppColors.skyBlueDark),
                    ),
                  if (trends.notObservedCount > 0)
                    Expanded(
                      flex: (trends.notObservedRatio * 100).toInt(),
                      child: Container(color: context.palette.textMuted),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 4 Indicator Summary Pills
          Row(
            children: [
              Expanded(
                child: _buildIndicatorTrendPill(
                  emoji: '⭐',
                  label: 'Confidence',
                  count: trends.showingConfidenceCount,
                  color: AppColors.mintGreenDark,
                  bgColor: context.palette.mintTint,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildIndicatorTrendPill(
                  emoji: '🔄',
                  label: 'Practicing',
                  count: trends.practicingCount,
                  color: AppColors.lavenderDark,
                  bgColor: context.palette.lavenderTint,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildIndicatorTrendPill(
                  emoji: '🌱',
                  label: 'Exploring',
                  count: trends.exploringCount,
                  color: AppColors.skyBlueDark,
                  bgColor: context.palette.skyTint,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildIndicatorTrendPill(
                  emoji: '⏳',
                  label: 'Not Obs.',
                  count: trends.notObservedCount,
                  color: context.palette.textMuted,
                  bgColor: context.palette.background,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
           Divider(height: 1, color: context.palette.border),
          const SizedBox(height: 8),

          Text(
            '📌 Indicators summarize teacher observations rather than standardized developmental levels. No numerical score is computed.',
            style: AppTextStyles.caption(
              color: context.palette.textSecondary,
              fontSize: 11,
            ).copyWith(fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }

  Widget _buildIndicatorTrendPill({
    required String emoji,
    required String label,
    required int count,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 10)),
              const SizedBox(width: 2),
              Text(
                '$count',
                style: AppTextStyles.cardTitle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTextStyles.caption(color: color, fontSize: 9.5, fontWeight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // --- 8. CLASSROOM ACTIVITY CHART ---
  Widget _buildClassroomActivityChartSection(List<ChartActivityCategoryItem> items) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(color: Color(0x06273449), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
               Icon(Icons.local_activity_rounded, size: 16, color: context.palette.textPrimary),
              const SizedBox(width: 6),
              Text(
                'Classroom Activity Distribution',
                style: AppTextStyles.cardTitle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 12),

          ...items.map((item) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Text(item.emoji, style: const TextStyle(fontSize: 14)),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 120,
                    child: Text(
                      item.categoryName,
                      style: AppTextStyles.caption(
                        fontWeight: FontWeight.w600,
                        color: context.palette.textPrimary,
                        fontSize: 11.5,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (item.count / 10).clamp(0.1, 1.0),
                        minHeight: 7,
                        backgroundColor: context.palette.background,
                        valueColor: AlwaysStoppedAnimation<Color>(item.color),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${item.count} acts',
                    style: AppTextStyles.caption(
                      fontWeight: FontWeight.w700,
                      color: context.palette.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // --- 9. SIMULATED AI LEARNING INSIGHT CARD ---
  Widget _buildAiLearningInsightCard(String insightText) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        gradient: context.palette.isDark
            ? LinearGradient(
                colors: [
                  context.palette.card,
                  Color.alphaBlend(
                    context.palette.lavender.withValues(alpha: 0.10),
                    context.palette.card,
                  ),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [Color(0xFFF3EBFF), Color(0xFFEAF5FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: context.palette.isDark
              ? context.palette.lavender.withValues(alpha: 0.3)
              : AppColors.lavenderDark.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AiBadge(label: 'AI Learning Insight'),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: context.palette.isDark
                      ? context.palette.lavenderTint
                      : context.palette.card,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Demo Suggestion',
                  style: AppTextStyles.caption(
                    color: context.palette.isDark
                        ? context.palette.lavender
                        : AppColors.lavenderDark,
                    fontWeight: FontWeight.w700,
                    fontSize: 9.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            insightText,
            style: AppTextStyles.body(color: context.palette.textPrimary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // --- 10. CONNECTED NAVIGATION BAR ---
  Widget _buildConnectedNavigationSection() {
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
            style: AppTextStyles.cardTitle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildNavigationButton(
                  key: const Key('charts_nav_to_history'),
                  icon: Icons.history_edu_rounded,
                  label: 'Observation History',
                  color: AppColors.skyBlueDark,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const DevelopmentObservationHistoryScreen(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildNavigationButton(
                  key: const Key('charts_nav_to_report'),
                  icon: Icons.assignment_outlined,
                  label: 'Monthly Report',
                  color: AppColors.mintGreenDark,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const DevelopmentMonthlyReportScreen(),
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
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 4),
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

  // --- 11. EMPTY PERIOD STATE ---
  Widget _buildEmptyPeriodState(String childName) {
    return Container(
      padding: const EdgeInsets.all(28),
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
            decoration:  BoxDecoration(
              color: context.palette.peachTint,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(Icons.bar_chart_rounded, color: AppColors.peachDark, size: 28),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'No Observations in this Period',
            style: AppTextStyles.cardTitle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'No teacher observations were recorded for $childName during ${_selectedPeriod.label.toLowerCase()}. Try selecting "Last 6 Months" to view earlier milestones.',
            style: AppTextStyles.body(color: context.palette.textSecondary, fontSize: 13),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            key: const Key('reset_charts_period_button'),
            onPressed: () {
              setState(() => _selectedPeriod = ChartReportingPeriod.last6Months);
              _triggerAnimation();
            },
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('View Last 6 Months'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.skyBlueDark,
              side: const BorderSide(color: AppColors.skyBlueDark),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }
}
