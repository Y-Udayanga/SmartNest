import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dashboard_states.dart';
import '../../../../data/models/child_observation_model.dart';
import '../../data/models/development_models.dart';
import '../../data/repositories/development_repository.dart';

/// Complete Observation History screen featuring live search,
/// category filtering, indicator filtering, and detailed observation logs.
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
    extends State<DevelopmentObservationHistoryScreen> {
  final _repo = DevelopmentRepository.instance;
  final TextEditingController _searchController = TextEditingController();

  DevelopmentCategoryType? _selectedCategory;
  LearningObservationIndicator? _selectedIndicator;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    _repo.addListener(_onRepoChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _repo.removeListener(_onRepoChanged);
    super.dispose();
  }

  void _onRepoChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final child = _repo.currentChild;
    final observations = _repo.getAllObservations(
      child.id,
      categoryFilter: _selectedCategory,
      indicatorFilter: _selectedIndicator,
      searchQuery: _searchController.text,
    );

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: AppBar(
        title: Text(
          'Observation History',
          style: AppTextStyles.sectionHeading(
            fontSize: 18,
            color: AppColors.primaryText,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.primaryText, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // Privacy Role View indicator
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _repo.isEducatorView
                      ? AppColors.lavenderLight
                      : AppColors.skyBlueLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _repo.isEducatorView ? 'Teacher View' : 'Parent View',
                  style: AppTextStyles.caption(
                    color: _repo.isEducatorView
                        ? AppColors.lavenderDark
                        : AppColors.skyBlueDark,
                    fontWeight: FontWeight.w700,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search & Filter Header Container
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              children: [
                // Search Bar
                TextField(
                  key: const Key('observation_search_field'),
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search observations, milestones, tags...',
                    hintStyle: AppTextStyles.body(color: AppColors.textMuted, fontSize: 13),
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMuted, size: 20),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.backgroundCream.withValues(alpha: 0.6),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.skyBlueDark),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Category Chips
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _buildCategoryFilterChip('All Categories', null),
                      ...DevelopmentCategoryType.values.map(
                        (cat) => _buildCategoryFilterChip(cat.displayName, cat),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Observation Cards List
          Expanded(
            child: observations.isEmpty
                ? AppEmptyState(
                    title: 'No Matching Observations',
                    message: 'No recorded observations matched your filter or search criteria.',
                    icon: Icons.search_off_rounded,
                    actionLabel: 'Clear Filters',
                    onAction: () {
                      setState(() {
                        _searchController.clear();
                        _selectedCategory = null;
                        _selectedIndicator = null;
                      });
                    },
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: observations.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final obs = observations[index];
                      return _buildHistoryCard(obs);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryFilterChip(String label, DevelopmentCategoryType? category) {
    final isSelected = _selectedCategory == category;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: isSelected,
        showCheckmark: false,
        label: Text(
          label,
          style: AppTextStyles.caption(
            color: isSelected ? Colors.white : AppColors.primaryText,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        selectedColor: AppColors.skyBlueDark,
        backgroundColor: AppColors.backgroundCream,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isSelected ? AppColors.skyBlueDark : AppColors.cardBorder,
          ),
        ),
        onSelected: (selected) {
          setState(() {
            _selectedCategory = isSelected ? null : category;
          });
        },
      ),
    );
  }

  Widget _buildHistoryCard(ChildObservationModel obs) {
    final catType = DevelopmentCategoryType.fromString(obs.domain);
    final indicator = obs.indicator;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08273449),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top metadata
          Row(
            children: [
              Container(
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
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                DateFormat('MMM d, yyyy • h:mm a').format(obs.date),
                style: AppTextStyles.caption(color: AppColors.textMuted, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Title & Description
          Text(
            obs.title,
            style: AppTextStyles.cardTitle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            obs.description,
            style: AppTextStyles.body(color: AppColors.primaryText, fontSize: 13),
          ),
          const SizedBox(height: 10),

          // Teacher Notes
          if (obs.observationNotes.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.backgroundCream,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.sticky_note_2_outlined, size: 14, color: AppColors.textMuted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      obs.observationNotes,
                      style: AppTextStyles.caption(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),

          // Bottom Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.person_pin_circle_outlined, size: 13, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Text(
                    'Observed by Teacher',
                    style: AppTextStyles.caption(color: AppColors.textSecondary, fontSize: 11),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: indicator.backgroundColor,
                  borderRadius: BorderRadius.circular(8),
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
            ],
          ),
        ],
      ),
    );
  }
}
