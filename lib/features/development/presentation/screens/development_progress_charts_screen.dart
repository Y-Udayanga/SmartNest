import '../../../../data/models/child_observation_model.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/development_models.dart';
import '../../data/repositories/development_repository.dart';

/// Progress Charts screen illustrating qualitative engagement balance,
/// multi-domain exploration distribution, and classroom activity continuity.
///
/// NOTE: Strictly avoids clinical or competitive scores/grades in accordance with
/// early childhood developmental guidelines.
class DevelopmentProgressChartsScreen extends StatefulWidget {
  const DevelopmentProgressChartsScreen({super.key});

  @override
  State<DevelopmentProgressChartsScreen> createState() =>
      _DevelopmentProgressChartsScreenState();
}

class _DevelopmentProgressChartsScreenState
    extends State<DevelopmentProgressChartsScreen> {
  final _repo = DevelopmentRepository.instance;

  @override
  void initState() {
    super.initState();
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
    final categorySummaries = _repo.getCategorySummaries(child.id);
    final observations = _repo.getFilteredObservations(child.id);

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: AppBar(
        title: Text(
          'Learning Journey Charts',
          style: AppTextStyles.sectionHeading(fontSize: 18, color: AppColors.primaryText),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.primaryText, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Pedagogical Framing Header Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFEAF5FF), Color(0xFFF3EBFF)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primarySkyBlue.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                const Text('🌱', style: TextStyle(fontSize: 26)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Strengths-Based Progression',
                        style: AppTextStyles.cardTitle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.skyBlueDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Charts reflect curiosity, activity variety, and joyful engagement rather than numerical ratings.',
                        style: AppTextStyles.caption(
                          color: AppColors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Domain Exploration Distribution Chart
          _buildDomainDistributionCard(categorySummaries),
          const SizedBox(height: 16),

          // Qualitative Indicator Engagement Breakdown
          _buildIndicatorBreakdownCard(observations),
          const SizedBox(height: 16),

          // Monthly Activity Continuity Card
          _buildActivityContinuityCard(child.name),
        ],
      ),
    );
  }

  Widget _buildDomainDistributionCard(List<DevelopmentCategorySummary> summaries) {
    final maxCount = summaries.map((s) => s.observationCount).fold<int>(1, math.max);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08273449),
            blurRadius: 12,
            offset: Offset(0, 4),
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
                'Domain Exploration Balance',
                style: AppTextStyles.sectionHeading(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const Icon(Icons.bar_chart_rounded, color: AppColors.skyBlueDark, size: 20),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Distribution of observed activities across 8 developmental areas',
            style: AppTextStyles.caption(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),

          ...summaries.map((cat) {
            final ratio = maxCount > 0 ? (cat.observationCount / maxCount).clamp(0.08, 1.0) : 0.1;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text(cat.emoji, style: const TextStyle(fontSize: 12)),
                          const SizedBox(width: 6),
                          Text(
                            cat.name,
                            style: AppTextStyles.caption(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryText,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${cat.observationCount} obs',
                        style: AppTextStyles.caption(
                          color: cat.accentColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      height: 8,
                      width: double.infinity,
                      color: AppColors.backgroundCream,
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: ratio,
                        child: Container(
                          decoration: BoxDecoration(
                            color: cat.accentColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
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

  Widget _buildIndicatorBreakdownCard(List observations) {
    final confidentCount = observations.where((o) => o.indicator == LearningObservationIndicator.showingConfidence).length;
    final practicingCount = observations.where((o) => o.indicator == LearningObservationIndicator.practicing).length;
    final exploringCount = observations.where((o) => o.indicator == LearningObservationIndicator.exploring).length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08273449),
            blurRadius: 12,
            offset: Offset(0, 4),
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
                'Engagement Dynamics',
                style: AppTextStyles.sectionHeading(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const Icon(Icons.donut_large_rounded, color: AppColors.mintGreenDark, size: 20),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Qualitative stages of child exploration & practice',
            style: AppTextStyles.caption(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),

          // Horizontal composite bar
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 16,
              child: Row(
                children: [
                  Expanded(
                    flex: confidentCount > 0 ? confidentCount : 1,
                    child: Container(color: AppColors.mintGreenDark),
                  ),
                  Expanded(
                    flex: practicingCount > 0 ? practicingCount : 1,
                    child: Container(color: AppColors.lavenderDark),
                  ),
                  Expanded(
                    flex: exploringCount > 0 ? exploringCount : 1,
                    child: Container(color: AppColors.skyBlueDark),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Legend
          Wrap(
            alignment: WrapAlignment.spaceAround,
            spacing: 12,
            runSpacing: 8,
            children: [
              _buildLegendItem('⭐ Confident', '$confidentCount', AppColors.mintGreenDark),
              _buildLegendItem('🔄 Practicing', '$practicingCount', AppColors.lavenderDark),
              _buildLegendItem('🌱 Exploring', '$exploringCount', AppColors.skyBlueDark),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, String count, Color color) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          '$label ($count)',
          style: AppTextStyles.caption(
            color: AppColors.primaryText,
            fontWeight: FontWeight.w600,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildActivityContinuityCard(String childName) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.favorite_outline_rounded, color: AppColors.peachDark, size: 18),
              const SizedBox(width: 8),
              Text(
                'Classroom Educator Reflections',
                style: AppTextStyles.cardTitle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '$childName thrives especially when hands-on tactile media (clay, water, painting) are paired with open-ended storytelling and peer collaboration.',
            style: AppTextStyles.body(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
