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
import 'development_category_detail_screen.dart';
import 'development_progress_charts_screen.dart';
import 'development_growth_passport_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Time periods for grouping chronological observations.
enum ObservationTimePeriod {
  today,
  thisWeek,
  earlierThisMonth,
  previousMonths;

  String get label {
    switch (this) {
      case ObservationTimePeriod.today:
        return 'Today';
      case ObservationTimePeriod.thisWeek:
        return 'This Week';
      case ObservationTimePeriod.earlierThisMonth:
        return 'Earlier This Month';
      case ObservationTimePeriod.previousMonths:
        return 'Previous Months';
    }
  }

  String get emoji {
    switch (this) {
      case ObservationTimePeriod.today:
        return '☀️';
      case ObservationTimePeriod.thisWeek:
        return '🗓️';
      case ObservationTimePeriod.earlierThisMonth:
        return '📅';
      case ObservationTimePeriod.previousMonths:
        return '⏳';
    }
  }

  static ObservationTimePeriod forDate(DateTime date, DateTime now) {
    if (date.year == now.year && date.month == now.month && date.day == now.day) {
      return ObservationTimePeriod.today;
    }
    final sevenDaysAgo = now.subtract(const Duration(days: 7));
    if (date.isAfter(sevenDaysAgo)) {
      return ObservationTimePeriod.thisWeek;
    }
    if (date.year == now.year && date.month == now.month) {
      return ObservationTimePeriod.earlierThisMonth;
    }
    return ObservationTimePeriod.previousMonths;
  }
}

/// Date range filter options.
enum HistoryDateFilter {
  allDates,
  today,
  thisWeek,
  earlierThisMonth,
  previousMonths;

  String get label {
    switch (this) {
      case HistoryDateFilter.allDates:
        return 'All Dates';
      case HistoryDateFilter.today:
        return 'Today';
      case HistoryDateFilter.thisWeek:
        return 'This Week';
      case HistoryDateFilter.earlierThisMonth:
        return 'Earlier This Month';
      case HistoryDateFilter.previousMonths:
        return 'Previous Months';
    }
  }

  bool matches(DateTime date, DateTime now) {
    switch (this) {
      case HistoryDateFilter.allDates:
        return true;
      case HistoryDateFilter.today:
        return date.year == now.year && date.month == now.month && date.day == now.day;
      case HistoryDateFilter.thisWeek:
        final sevenDaysAgo = now.subtract(const Duration(days: 7));
        return date.isAfter(sevenDaysAgo) && !date.isAfter(now);
      case HistoryDateFilter.earlierThisMonth:
        final sevenDaysAgo = now.subtract(const Duration(days: 7));
        return date.year == now.year && date.month == now.month && !date.isAfter(sevenDaysAgo);
      case HistoryDateFilter.previousMonths:
        return date.year < now.year || (date.year == now.year && date.month < now.month);
    }
  }
}

/// Observation History Screen allowing parents and teachers to browse, search,
/// filter, and inspect chronological teacher observations for a selected child.
class DevelopmentObservationHistoryScreen extends StatefulWidget {
  final DevelopmentCategoryType? initialCategory;

  const DevelopmentObservationHistoryScreen({
    super.key,
    this.initialCategory,
  });

  @override
  State<DevelopmentObservationHistoryScreen> createState() =>
      _DevelopmentObservationHistoryScreenState();
}

class _DevelopmentObservationHistoryScreenState
    extends State<DevelopmentObservationHistoryScreen>
    with SingleTickerProviderStateMixin {
  final _repo = DevelopmentRepository.instance;
  final TextEditingController _searchController = TextEditingController();

  DevelopmentCategoryType? _selectedCategory;
  HistoryDateFilter _selectedDateFilter = HistoryDateFilter.allDates;
  LearningObservationIndicator? _selectedIndicator;

  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    _repo.addListener(_onRepoChanged);

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOut,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _searchController.dispose();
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

  void _clearAllFilters() {
    setState(() {
      _searchController.clear();
      _selectedCategory = null;
      _selectedDateFilter = HistoryDateFilter.allDates;
      _selectedIndicator = null;
    });
    _triggerAnimation();
  }

  bool get _hasActiveFilters =>
      _searchController.text.trim().isNotEmpty ||
      _selectedCategory != null ||
      _selectedDateFilter != HistoryDateFilter.allDates ||
      _selectedIndicator != null;

  List<ChildObservationModel> _getFilteredObservations(String childId) {
    // 1. Fetch records according to role visibility
    var list = _repo.getFilteredObservations(childId, parentOnly: !_repo.isEducatorView);

    // 2. Search query filter
    final q = _searchController.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((obs) {
        return obs.title.toLowerCase().contains(q) ||
            obs.description.toLowerCase().contains(q) ||
            obs.domain.toLowerCase().contains(q) ||
            obs.categories.any((c) => c.toLowerCase().contains(q)) ||
            obs.observationNotes.toLowerCase().contains(q) ||
            obs.learningMilestone.toLowerCase().contains(q) ||
            obs.studentName.toLowerCase().contains(q) ||
            obs.teacherRecommendation.toLowerCase().contains(q);
      }).toList();
    }

    // 3. Category filter
    if (_selectedCategory != null) {
      list = list.where((obs) {
        final matchesDomain = DevelopmentCategoryType.fromString(obs.domain) == _selectedCategory;
        final matchesTags = obs.categories.any((c) => DevelopmentCategoryType.fromString(c) == _selectedCategory);
        return matchesDomain || matchesTags;
      }).toList();
    }

    // 4. Indicator filter
    if (_selectedIndicator != null) {
      list = list.where((obs) => obs.indicator == _selectedIndicator).toList();
    }

    // 5. Date filter
    final now = DateTime.now();
    list = list.where((obs) => _selectedDateFilter.matches(obs.date, now)).toList();

    // 6. Chronological sort (newest first)
    list.sort((a, b) => b.date.compareTo(a.date));

    return list;
  }

  Map<ObservationTimePeriod, List<ChildObservationModel>> _groupObservations(
    List<ChildObservationModel> observations,
  ) {
    final now = DateTime.now();
    final groups = <ObservationTimePeriod, List<ChildObservationModel>>{};

    for (final period in ObservationTimePeriod.values) {
      final inPeriod = observations.where((o) => ObservationTimePeriod.forDate(o.date, now) == period).toList();
      if (inPeriod.isNotEmpty) {
        groups[period] = inPeriod;
      }
    }

    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final child = _repo.currentChild;
    final filteredObs = _getFilteredObservations(child.id);
    final groupedObs = _groupObservations(filteredObs);

    // Dynamic stats calculated from accessible records
    final totalObs = filteredObs.length;
    final categoriesRepresented = filteredObs
        .map((o) => DevelopmentCategoryType.fromString(o.domain))
        .toSet()
        .length;
    final latestDateStr = filteredObs.isNotEmpty
        ? DateFormat('MMM d, yyyy').format(filteredObs.first.date)
        : 'None';

    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          'Observation History',
          style: AppTextStyles.sectionHeading(
            fontSize: 18,
            color: context.palette.textPrimary,
          ),
        ),
        backgroundColor: context.palette.card,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          key: const Key('observation_history_back_button'),
          icon:  Icon(Icons.arrow_back_ios_new_rounded, color: context.palette.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // Role toggle pill (Parent View vs Teacher View)
          GestureDetector(
            key: const Key('history_role_toggle_button'),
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
          // 1. Header Banner & Filter Controls Container
          Container(
            color: context.palette.card,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Child Context Banner with Subtitle
                _buildChildContextBanner(child),
                const SizedBox(height: 12),

                // Search Bar
                _buildSearchBar(),
                const SizedBox(height: 10),

                // Filter Rows (Category, Date Range, Indicator)
                _buildFilterControls(),
              ],
            ),
          ),

          // 2. Observation Summary Card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: _buildSummaryCard(totalObs, categoriesRepresented, latestDateStr),
          ),

          // 3. Chronological Vertical Timeline or Empty States
          Expanded(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: filteredObs.isEmpty
                  ? _buildEmptyState()
                  : _buildTimelineView(groupedObs),
            ),
          ),
        ],
      ),
    );
  }

  // --- 1. CHILD CONTEXT BANNER ---
  Widget _buildChildContextBanner(dynamic child) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.palette.card,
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
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: context.palette.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: context.palette.background,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: context.palette.border),
                      ),
                      child: Text(
                        '${child.formattedAge} • ${child.className.isNotEmpty ? child.className : 'Grade Nursery'}',
                        style: AppTextStyles.caption(
                          color: context.palette.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Every little achievement tells a story.',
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
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: context.palette.card,
              shape: BoxShape.circle,
              border: Border.all(color: context.palette.border),
            ),
            child: const Text('🔍', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }

  // --- 2. SEARCH BAR ---
  Widget _buildSearchBar() {
    return TextField(
      key: const Key('observation_search_field'),
      controller: _searchController,
      onChanged: (_) {
        setState(() {});
        _triggerAnimation();
      },
      decoration: InputDecoration(
        hintText: 'Search by title, activity, domain, teacher...',
        hintStyle: AppTextStyles.body(color: context.palette.textMuted, fontSize: 13),
        prefixIcon:  Icon(Icons.search_rounded, color: context.palette.textMuted, size: 20),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear_rounded, size: 18),
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                  _triggerAnimation();
                },
              )
            : null,
        filled: true,
        fillColor: context.palette.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:  BorderSide(color: context.palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:  BorderSide(color: context.palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.skyBlueDark),
        ),
      ),
    );
  }

  // --- 3. FILTER CONTROLS (CATEGORY, DATE, INDICATOR) ---
  Widget _buildFilterControls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Category Horizontal Chips
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _buildCategoryChip('All Categories', null, key: const Key('category_filter_all')),
              ...DevelopmentCategoryType.values.map(
                (cat) => _buildCategoryChip(
                  '${cat.emoji} ${cat.displayName}',
                  cat,
                  key: Key('category_filter_${cat.name}'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Date Range & Indicator Chips Row
        SizedBox(
          height: 32,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              // Date Range chips
              ...HistoryDateFilter.values.map((filter) {
                final isSelected = _selectedDateFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    key: Key('date_filter_${filter.name}'),
                    selected: isSelected,
                    showCheckmark: false,
                    label: Text(
                      filter.label,
                      style: AppTextStyles.caption(
                        color: isSelected ? Colors.white : context.palette.textPrimary,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        fontSize: 11,
                      ),
                    ),
                    selectedColor: AppColors.skyBlueDark,
                    backgroundColor: context.palette.card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(
                        color: isSelected ? AppColors.skyBlueDark : context.palette.border,
                      ),
                    ),
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedDateFilter = filter);
                        _triggerAnimation();
                      }
                    },
                  ),
                );
              }),

              // Indicator Chips
              ...LearningObservationIndicator.values.map((indicator) {
                final isSelected = _selectedIndicator == indicator;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    key: Key('indicator_filter_${indicator.name}'),
                    selected: isSelected,
                    showCheckmark: false,
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(indicator.emoji, style: const TextStyle(fontSize: 10)),
                        const SizedBox(width: 4),
                        Text(
                          indicator.label,
                          style: AppTextStyles.caption(
                            color: isSelected ? Colors.white : indicator.color,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    selectedColor: indicator.color,
                    backgroundColor: SmartNestPalette.active.surfaceFor(indicator.backgroundColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(
                        color: isSelected ? indicator.color : context.palette.border,
                      ),
                    ),
                    onSelected: (selected) {
                      setState(() {
                        _selectedIndicator = isSelected ? null : indicator;
                      });
                      _triggerAnimation();
                    },
                  ),
                );
              }),

              if (_hasActiveFilters)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(
                    key: const Key('clear_all_filters_button'),
                    avatar: const Icon(Icons.close_rounded, size: 14, color: AppColors.peachDark),
                    label: Text(
                      'Clear Filters',
                      style: AppTextStyles.caption(
                        color: AppColors.peachDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                    backgroundColor: context.palette.peachTint,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: AppColors.peachDark.withValues(alpha: 0.3)),
                    ),
                    onPressed: _clearAllFilters,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryChip(String label, DevelopmentCategoryType? category, {required Key key}) {
    final isSelected = _selectedCategory == category;
    final color = category != null ? category.accentColor : AppColors.skyBlueDark;

    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        key: key,
        selected: isSelected,
        showCheckmark: false,
        label: Text(
          label,
          style: AppTextStyles.caption(
            color: isSelected ? Colors.white : context.palette.textPrimary,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 11.5,
          ),
        ),
        selectedColor: color,
        backgroundColor: context.palette.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isSelected ? color : context.palette.border,
          ),
        ),
        onSelected: (selected) {
          setState(() {
            _selectedCategory = isSelected ? null : category;
          });
          _triggerAnimation();
        },
      ),
    );
  }

  // --- 4. SUMMARY CARD ---
  Widget _buildSummaryCard(int total, int categoriesCount, String latestDate) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x04273449),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildSummaryItem(
            key: const Key('stat_total_observations'),
            label: 'Observations',
            value: '$total',
            icon: Icons.visibility_rounded,
            color: AppColors.skyBlueDark,
          ),
          Container(width: 1, height: 26, color: context.palette.border),
          _buildSummaryItem(
            key: const Key('stat_categories_represented'),
            label: 'Categories',
            value: '$categoriesCount of 8',
            icon: Icons.category_rounded,
            color: AppColors.mintGreenDark,
          ),
          Container(width: 1, height: 26, color: context.palette.border),
          _buildSummaryItem(
            key: const Key('stat_latest_date'),
            label: 'Latest Entry',
            value: latestDate,
            icon: Icons.calendar_today_rounded,
            color: AppColors.yellowDark,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem({
    required Key key,
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Row(
      key: key,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: AppTextStyles.cardTitle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: context.palette.textPrimary,
              ),
            ),
            Text(
              label,
              style: AppTextStyles.caption(
                color: context.palette.textMuted,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // --- 5. TIMELINE VIEW ---
  Widget _buildTimelineView(Map<ObservationTimePeriod, List<ChildObservationModel>> grouped) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
      itemCount: grouped.keys.length,
      itemBuilder: (context, groupIndex) {
        final period = grouped.keys.elementAt(groupIndex);
        final list = grouped[period]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Period Group Header
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: context.palette.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: context.palette.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(period.emoji, style: const TextStyle(fontSize: 12)),
                        const SizedBox(width: 6),
                        Text(
                          period.label,
                          style: AppTextStyles.cardTitle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: context.palette.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: context.palette.background,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${list.length}',
                            style: AppTextStyles.caption(
                              color: context.palette.textSecondary,
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                   Expanded(
                    child: Divider(color: context.palette.border, height: 1),
                  ),
                ],
              ),
            ),

            // Timeline Items
            ...list.asMap().entries.map((entry) {
              final idx = entry.key;
              final obs = entry.value;
              final isFirst = idx == 0 && groupIndex == 0;
              final isLast = idx == list.length - 1 && groupIndex == grouped.keys.length - 1;

              return _buildTimelineItem(obs, isFirst: isFirst, isLast: isLast);
            }),
          ],
        );
      },
    );
  }

  Widget _buildTimelineItem(
    ChildObservationModel obs, {
    required bool isFirst,
    required bool isLast,
  }) {
    final catType = DevelopmentCategoryType.fromString(obs.domain);
    final indicator = obs.indicator;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Vertical Timeline Line & Node
          SizedBox(
            width: 34,
            child: Column(
              children: [
                // Top line
                Container(
                  width: 2,
                  height: 12,
                  color: isFirst ? Colors.transparent : catType.accentColor.withValues(alpha: 0.3),
                ),
                // Bullet node with emoji
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: catType.pastelColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: catType.accentColor, width: 2),
                  ),
                  child: Center(
                    child: Text(catType.emoji, style: const TextStyle(fontSize: 13)),
                  ),
                ),
                // Bottom line
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast ? Colors.transparent : catType.accentColor.withValues(alpha: 0.3),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Timeline Observation Card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                key: Key('timeline_card_${obs.id}'),
                onTap: () => _showObservationDetailSheet(obs),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: context.palette.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: obs.isParentVisible
                          ? context.palette.border
                          : AppColors.peachDark.withValues(alpha: 0.35),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x06273449),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row: Category Pill & Timestamp
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DevelopmentCategoryDetailScreen(
                                    initialCategory: catType,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: catType.pastelColor,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(catType.emoji, style: const TextStyle(fontSize: 10)),
                                  const SizedBox(width: 4),
                                  Text(
                                    catType.displayName,
                                    style: AppTextStyles.caption(
                                      color: catType.accentColor,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            DateFormat('MMM d • h:mm a').format(obs.date),
                            style: AppTextStyles.caption(
                              color: context.palette.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Title
                      Text(
                        obs.title,
                        style: AppTextStyles.cardTitle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: context.palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),

                      // Description
                      Text(
                        obs.description,
                        style: AppTextStyles.body(
                          color: context.palette.textPrimary,
                          fontSize: 12.5,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),

                      // Associated Activity / Milestone Tag
                      if (obs.learningMilestone.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 13,
                              color: AppColors.mintGreenDark,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                obs.learningMilestone,
                                style: AppTextStyles.caption(
                                  color: AppColors.mintGreenDark,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 10),
                       Divider(height: 1, color: context.palette.border),
                      const SizedBox(height: 8),

                      // Bottom Row: Teacher & Indicator Pill
                      Row(
                        children: [
                          const Text('👩‍🏫', style: TextStyle(fontSize: 13)),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Ms. Elena Rostova',
                              style: AppTextStyles.caption(
                                color: context.palette.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (!obs.isParentVisible) ...[
                            Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: context.palette.peachTint,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Staff Only',
                                style: AppTextStyles.caption(
                                  color: AppColors.peachDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 9.5,
                                ),
                              ),
                            ),
                          ],
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: indicator.backgroundColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(indicator.emoji, style: const TextStyle(fontSize: 10)),
                                const SizedBox(width: 4),
                                Text(
                                  indicator.label,
                                  style: AppTextStyles.caption(
                                    color: indicator.color,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- 6. OBSERVATION DETAILS BOTTOM SHEET ---
  void _showObservationDetailSheet(ChildObservationModel obs) {
    final catType = DevelopmentCategoryType.fromString(obs.domain);
    final indicator = obs.indicator;
    final child = _repo.currentChild;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration:  BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: context.palette.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Category and Visibility Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: catType.pastelColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(catType.emoji, style: const TextStyle(fontSize: 13)),
                          const SizedBox(width: 6),
                          Text(
                            catType.displayName,
                            style: AppTextStyles.caption(
                              color: catType.accentColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: obs.isParentVisible
                            ? context.palette.mintTint
                            : context.palette.peachTint,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        obs.isParentVisible ? 'Family Visible' : 'Staff Only Note',
                        style: AppTextStyles.caption(
                          color: obs.isParentVisible
                              ? AppColors.mintGreenDark
                              : AppColors.peachDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Observation Title
                Text(
                  obs.title,
                  style: AppTextStyles.sectionHeading(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: context.palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),

                // Student and Teacher Info Row
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.palette.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          ChildAvatar(
                            emoji: child.avatarEmoji,
                            radius: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${child.name} (${child.age} yrs)',
                            style: AppTextStyles.caption(
                              fontWeight: FontWeight.w700,
                              color: context.palette.textPrimary,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '• ${child.className}',
                            style: AppTextStyles.caption(
                              color: context.palette.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                       Divider(height: 14, color: context.palette.border),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                           Icon(Icons.school_rounded, size: 14, color: context.palette.textSecondary),
                          const SizedBox(width: 6),
                          Text(
                            'Teacher: Ms. Elena Rostova',
                            style: AppTextStyles.caption(
                              color: context.palette.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                           Icon(Icons.access_time_rounded, size: 13, color: context.palette.textMuted),
                          const SizedBox(width: 4),
                          Text(
                            DateFormat('MMM d, yyyy • h:mm a').format(obs.date),
                            style: AppTextStyles.caption(
                              color: context.palette.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Qualitative Indicator Badge & Meaning
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: indicator.backgroundColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: indicator.color.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Text(indicator.emoji, style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Indicator: ${indicator.label}',
                              style: AppTextStyles.cardTitle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: indicator.color,
                              ),
                            ),
                            Text(
                              indicator.description,
                              style: AppTextStyles.caption(
                                color: context.palette.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Detailed Observation
                Text(
                  'Detailed Observation',
                  style: AppTextStyles.cardTitle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  obs.description,
                  style: AppTextStyles.body(
                    color: context.palette.textPrimary,
                    fontSize: 13,
                  ),
                ),

                // Teacher Notes
                if (obs.observationNotes.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Teacher Reflection & Notes',
                    style: AppTextStyles.cardTitle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: context.palette.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      obs.observationNotes,
                      style: AppTextStyles.body(
                        color: context.palette.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],

                // Recognized Milestone
                if (obs.learningMilestone.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: context.palette.mintTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.celebration_rounded,
                          color: AppColors.mintGreenDark,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Documented Milestone',
                                style: AppTextStyles.caption(
                                  color: AppColors.mintGreenDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                              Text(
                                obs.learningMilestone,
                                style: AppTextStyles.caption(
                                  color: context.palette.textPrimary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Action to Explore Category Screen
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    key: const Key('detail_sheet_explore_domain_button'),
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DevelopmentCategoryDetailScreen(
                            initialCategory: catType,
                          ),
                        ),
                      );
                    },
                    icon: Text(catType.emoji, style: const TextStyle(fontSize: 14)),
                    label: Text('Explore ${catType.displayName} Domain'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: catType.accentColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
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
        );
      },
    );
  }

  // --- 7. EMPTY STATES ---
  Widget _buildEmptyState() {
    final query = _searchController.text.trim();

    String title;
    String message;
    IconData icon;

    if (query.isNotEmpty) {
      title = 'No Observations Found';
      message = 'No recorded observations match "$query". Try searching for a different keyword or category.';
      icon = Icons.search_off_rounded;
    } else if (_selectedDateFilter != HistoryDateFilter.allDates) {
      title = 'No Records for Selected Date';
      message = 'No observations match the "${_selectedDateFilter.label}" period. Try selecting "All Dates" to browse all entries.';
      icon = Icons.date_range_rounded;
    } else if (_selectedCategory != null || _selectedIndicator != null) {
      title = 'No Matching Filter Results';
      message = 'No observations match the current category and indicator combination.';
      icon = Icons.filter_alt_off_rounded;
    } else {
      title = 'No Observations Available';
      message = _repo.isEducatorView
          ? 'No observation records found for ${_repo.currentChild.name}.'
          : 'No parent-visible observations published for ${_repo.currentChild.name} yet.';
      icon = Icons.sticky_note_2_outlined;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: context.palette.peachTint,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(icon, color: AppColors.peachDark, size: 30),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: AppTextStyles.sectionHeading(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: context.palette.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppTextStyles.body(
                color: context.palette.textSecondary,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            if (_hasActiveFilters)
              OutlinedButton.icon(
                key: const Key('empty_state_clear_filters_button'),
                onPressed: _clearAllFilters,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Clear All Filters'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.skyBlueDark,
                  side: const BorderSide(color: AppColors.skyBlueDark),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
