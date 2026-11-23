import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/development_models.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Summary overview cards for observed learning experiences,
/// activities recorded, milestones, and categories explored.
///
/// NOTE: Adheres strictly to the pedagogical principle:
/// "Do not display an overall developmental score."
class LearningOverviewCards extends StatelessWidget {
  final DevelopmentSummaryStats stats;
  final VoidCallback? onObservationsTap;
  final VoidCallback? onActivitiesTap;
  final VoidCallback? onMilestonesTap;
  final VoidCallback? onCategoriesTap;

  const LearningOverviewCards({
    super.key,
    required this.stats,
    this.onObservationsTap,
    this.onActivitiesTap,
    this.onMilestonesTap,
    this.onCategoriesTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Icon(
                    Icons.pie_chart_outline_rounded,
                    size: 18,
                    color: SmartNestPalette.active.accentFor(
                      AppColors.skyBlueDark,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Learning Overview',
                      style: AppTextStyles.sectionHeading(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: SmartNestPalette.active.mintTint,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.secondaryMintGreen,
                  width: 0.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.favorite_rounded,
                    size: 11,
                    color: SmartNestPalette.active.accentFor(
                      AppColors.mintGreenDark,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Strengths-Based',
                    style: AppTextStyles.caption(
                      color: SmartNestPalette.active.accentFor(
                        AppColors.mintGreenDark,
                      ),
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 4 Summary Cards Grid
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = (constraints.maxWidth - 12) / 2;

            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _buildSummaryCard(
                  key: const Key('stat_card_observations'),
                  width: cardWidth,
                  title: 'Observations',
                  subtitle: 'This Month',
                  value: '${stats.observationsThisMonth}',
                  icon: Icons.remove_red_eye_rounded,
                  iconBgColor: SmartNestPalette.active.skyTint,
                  iconColor: SmartNestPalette.active.accentFor(
                    AppColors.skyBlueDark,
                  ),
                  borderColor: AppColors.primarySkyBlue.withValues(alpha: 0.5),
                  onTap: onObservationsTap,
                ),
                _buildSummaryCard(
                  key: const Key('stat_card_activities'),
                  width: cardWidth,
                  title: 'Learning Activities',
                  subtitle: 'Recorded',
                  value: '${stats.learningActivitiesRecorded}',
                  icon: Icons.palette_rounded,
                  iconBgColor: SmartNestPalette.active.peachTint,
                  iconColor: SmartNestPalette.active.accentFor(
                    AppColors.peachDark,
                  ),
                  borderColor: AppColors.accentPeach.withValues(alpha: 0.5),
                  onTap: onActivitiesTap,
                ),
                _buildSummaryCard(
                  key: const Key('stat_card_milestones'),
                  width: cardWidth,
                  title: 'Recent Milestones',
                  subtitle: 'Demonstrated',
                  value: '${stats.recentMilestones}',
                  icon: Icons.emoji_events_rounded,
                  iconBgColor: SmartNestPalette.active.mintTint,
                  iconColor: SmartNestPalette.active.accentFor(
                    AppColors.mintGreenDark,
                  ),
                  borderColor: AppColors.secondaryMintGreen.withValues(
                    alpha: 0.6,
                  ),
                  onTap: onMilestonesTap,
                ),
                _buildSummaryCard(
                  key: const Key('stat_card_categories'),
                  width: cardWidth,
                  title: 'Categories',
                  subtitle: 'Explored',
                  value: '${stats.categoriesExplored} / 8',
                  icon: Icons.category_rounded,
                  iconBgColor: SmartNestPalette.active.lavenderTint,
                  iconColor: SmartNestPalette.active.accentFor(
                    AppColors.lavenderDark,
                  ),
                  borderColor: AppColors.lavender.withValues(alpha: 0.6),
                  onTap: onCategoriesTap,
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required Key key,
    required double width,
    required String title,
    required String subtitle,
    required String value,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required Color borderColor,
    VoidCallback? onTap,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: width,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: SmartNestPalette.active.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor, width: 1.2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A273449),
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
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: SmartNestPalette.active.surfaceFor(iconBgColor),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 18, color: iconColor),
                ),
                if (onTap != null)
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 11,
                    color: SmartNestPalette.active.textMuted.withValues(
                      alpha: 0.7,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: AppTextStyles.screenTitle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: SmartNestPalette.active.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: AppTextStyles.cardTitle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              subtitle,
              style: AppTextStyles.caption(
                color: SmartNestPalette.active.textMuted,
                fontSize: 11,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
