import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dashboard_states.dart';
import '../../../../data/models/child_observation_model.dart';
import '../../data/models/development_models.dart';
import '../../data/repositories/development_repository.dart';

/// Detailed view of a specific Development Category showing observations,
/// qualitative progression indicators, milestones, and home activity suggestions.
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
    extends State<DevelopmentCategoryDetailScreen> {
  final _repo = DevelopmentRepository.instance;
  late DevelopmentCategoryType _selectedCategory;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    _repo.addListener(_onRepoChanged);
  }

  @override
  void dispose() {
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
    );
    final allCategorySummaries = _repo.getCategorySummaries(child.id);
    final currentSummary = allCategorySummaries.firstWhere(
      (s) => s.type == _selectedCategory,
      orElse: () => allCategorySummaries.first,
    );

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: AppBar(
        title: Text(
          _selectedCategory.displayName,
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
      ),
      body: Column(
        children: [
          // Horizontal Category Tabs
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 10),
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
                            color: isSelected ? Colors.white : AppColors.primaryText,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    selectedColor: cat.accentColor,
                    backgroundColor: cat.pastelColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: isSelected ? cat.accentColor : AppColors.cardBorder,
                      ),
                    ),
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedCategory = cat);
                      }
                    },
                  );
                },
              ),
            ),
          ),

          // Main Scrollable Content
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Category Banner Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: _selectedCategory.accentColor.withValues(alpha: 0.3),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _selectedCategory.accentColor.withValues(alpha: 0.08),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: _selectedCategory.pastelColor,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                _selectedCategory.emoji,
                                style: const TextStyle(fontSize: 26),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _selectedCategory.displayName,
                                  style: AppTextStyles.sectionHeading(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Child: ${child.name} (${child.age} yrs)',
                                  style: AppTextStyles.caption(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: currentSummary.latestIndicator.backgroundColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(currentSummary.latestIndicator.emoji, style: const TextStyle(fontSize: 12)),
                                const SizedBox(width: 4),
                                Text(
                                  currentSummary.latestIndicator.label,
                                  style: AppTextStyles.caption(
                                    color: currentSummary.latestIndicator.color,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _selectedCategory.shortDescription,
                        style: AppTextStyles.body(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Observations Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recorded Observations (${observations.length})',
                      style: AppTextStyles.sectionHeading(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      _repo.isEducatorView ? 'Teacher Access' : 'Parent Visible',
                      style: AppTextStyles.caption(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                if (observations.isEmpty)
                  AppEmptyState(
                    title: 'No Observations for this Area',
                    message: 'No recorded observations in ${_selectedCategory.displayName} for ${child.name} yet.',
                    icon: Icons.search_off_rounded,
                  )
                else
                  ...observations.map((obs) => _buildDetailObservationCard(obs)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailObservationCard(ChildObservationModel obs) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  obs.title,
                  style: AppTextStyles.cardTitle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: obs.indicator.backgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${obs.indicator.emoji} ${obs.indicator.label}',
                  style: AppTextStyles.caption(
                    color: obs.indicator.color,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            obs.description,
            style: AppTextStyles.body(color: AppColors.primaryText, fontSize: 13),
          ),
          const SizedBox(height: 8),
          if (obs.observationNotes.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.backgroundCream,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.notes_rounded, size: 14, color: AppColors.textMuted),
                  const SizedBox(width: 6),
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
            const SizedBox(height: 8),
          ],
          if (obs.learningMilestone.isNotEmpty) ...[
            Row(
              children: [
                const Icon(Icons.check_circle_outline_rounded, size: 14, color: AppColors.mintGreenDark),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Milestone: ${obs.learningMilestone}',
                    style: AppTextStyles.caption(
                      color: AppColors.mintGreenDark,
                      fontWeight: FontWeight.w700,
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
}
