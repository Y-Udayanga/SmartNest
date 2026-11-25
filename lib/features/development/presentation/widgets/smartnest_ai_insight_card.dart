import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../data/models/development_models.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// SmartNest AI-inspired learning insight card with demo suggestion banner,
/// observation context, and home follow-up activity.
class SmartNestAiInsightCard extends StatelessWidget {
  final DevelopmentAiInsight insight;
  final VoidCallback? onTryActivity;

  const SmartNestAiInsightCard({
    super.key,
    required this.insight,
    this.onTryActivity,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: SmartNestPalette.active.surfaceColors([
            Color(0xFFFBF8FF), // Soft lavender tint
            Color(0xFFF3F7FF), // Soft sky blue tint
            Colors.white,
          ]),
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.lavender.withValues(alpha: 0.8),
          width: 1.3,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0E6B48B8),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: AI Badge & Demo Disclaimer Tag
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              const AiBadge(label: 'SmartNest AI Insight', showSparkle: true),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: SmartNestPalette.active.peachTint,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.accentPeach, width: 0.8),
                ),
                child: Text(
                  'Demo Suggestion',
                  style: AppTextStyles.caption(
                    color: SmartNestPalette.active.accentFor(
                      AppColors.peachDark,
                    ),
                    fontWeight: FontWeight.w700,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Headline
          Text(
            insight.headline,
            style: AppTextStyles.cardTitle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),

          // Observation Context
          Text(
            insight.observationContext,
            style: AppTextStyles.body(
              color: SmartNestPalette.active.textSecondary,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 10),

          // Home Follow-Up Recommendation Box
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SmartNestPalette.active.card.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.primarySkyBlue.withValues(alpha: 0.4),
                width: 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('💡', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Home Follow-Up Idea:',
                        style: AppTextStyles.caption(
                          color: SmartNestPalette.active.accentFor(
                            AppColors.skyBlueDark,
                          ),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        insight.homeFollowUpSuggestion,
                        style: AppTextStyles.caption(
                          color: SmartNestPalette.active.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Action row
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(
                'Activity: "${insight.recommendedActivityTitle}"',
                style: AppTextStyles.caption(
                  color: SmartNestPalette.active.textMuted,
                  fontSize: 11,
                ),
              ),
              InkWell(
                key: const Key('btn_explore_ai_activity'),
                onTap:
                    onTryActivity ??
                    () => _showActivityGuideSheet(context, insight),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Text(
                        'Activity Guide'.tr(),
                        style: AppTextStyles.caption(
                          color: SmartNestPalette.active.accentFor(
                            AppColors.lavenderDark,
                          ),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.open_in_new_rounded,
                        size: 13,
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
        ],
      ),
    );
  }

  void _showActivityGuideSheet(
    BuildContext context,
    DevelopmentAiInsight insight,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: SmartNestPalette.active.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: SmartNestPalette.active.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const AiBadge(label: 'Home Activity Guide • SmartNest Demo'),
            const SizedBox(height: 12),
            Text(
              insight.recommendedActivityTitle,
              style: AppTextStyles.sectionHeading(fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              insight.homeFollowUpSuggestion,
              style: AppTextStyles.body(
                color: SmartNestPalette.active.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            _buildStepRow(
              1,
              'Gather simple household items (colored papers, leaves, or crayons).',
            ),
            _buildStepRow(
              2,
              'Let your child lead the exploration and describe what they see.',
            ),
            _buildStepRow(
              3,
              'Celebrate effort and curiosity rather than perfection!',
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.skyBlueDark,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text('Got it!'.tr()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepRow(int step, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: SmartNestPalette.active.skyTint,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$step',
                style: AppTextStyles.caption(
                  color: SmartNestPalette.active.accentFor(
                    AppColors.skyBlueDark,
                  ),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.caption(
                color: SmartNestPalette.active.textPrimary,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
