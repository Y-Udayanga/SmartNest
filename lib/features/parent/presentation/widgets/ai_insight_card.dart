import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../../../data/models/ai_insight_model.dart';
import '../../data/parent_module_environment.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class AiInsightCard extends StatefulWidget {
  final AiInsightModel insight;
  final VoidCallback onFavoriteToggle;
  final VoidCallback? onViewAll;

  const AiInsightCard({
    super.key,
    required this.insight,
    required this.onFavoriteToggle,
    this.onViewAll,
  });

  @override
  State<AiInsightCard> createState() => _AiInsightCardState();
}

class _AiInsightCardState extends State<AiInsightCard> {
  bool _isExpanded = false;
  bool _feedbackGiven = false;

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      padding: const EdgeInsets.all(18),
      gradient: context.palette.isDark
          ? null
          : const LinearGradient(
              colors: [Color(0xFFFBF6FF), Color(0xFFF2F8FF), Color(0xFFFFF9F2)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
      borderColor: context.palette.isDark
          ? context.palette.border
          : AppColors.lavenderDark.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: AI Badge & Favorite Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const AiBadge(label: 'SmartNest AI Insight (Simulated)'),
              Row(
                children: [
                  IconButton(
                    icon: Icon(
                      widget.insight.isFavorited
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: widget.insight.isFavorited
                          ? AppColors.peachDark
                          : context.palette.textMuted,
                      size: 22,
                    ),
                    onPressed: widget.onFavoriteToggle,
                    tooltip: 'Save to Favorites'.tr(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  if (widget.onViewAll != null) ...[
                    const SizedBox(width: 10),
                    InkWell(
                      onTap: widget.onViewAll,
                      child: Text(
                        'All (${ParentModuleEnvironment.instance.demoCatalog?.aiInsights.length ?? 0})',
                        style: AppTextStyles.dashboardLabel(
                          color: AppColors.lavenderDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Title & Domain
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.palette.lavenderTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.lavenderDark.withValues(alpha: 0.2),
                  ),
                ),
                child: Center(
                  child: Text(
                    widget.insight.iconEmoji,
                    style: const TextStyle(fontSize: 22),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.insight.title,
                      style: AppTextStyles.cardTitle(
                        color: context.palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.insight.developmentalDomain,
                      style: AppTextStyles.dashboardLabel(
                        color: AppColors.lavenderDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Classroom Observation
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.palette.card.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.palette.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.psychology_alt_rounded,
                  size: 18,
                  color: AppColors.skyBlueDark,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.insight.observation,
                    style: AppTextStyles.body(color: context.palette.textPrimary)
                        .copyWith(fontSize: 13.5),
                  ),
                ),
              ],
            ),
          ),

          if (_isExpanded) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.palette.mintTint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.secondaryMintGreen),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.home_work_rounded,
                        size: 16,
                        color: AppColors.mintGreenDark,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Home Engagement Recommendation:',
                        style: AppTextStyles.dashboardLabel(
                          color: AppColors.mintGreenDark,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.insight.recommendation,
                    style: AppTextStyles.body(color: context.palette.textPrimary)
                        .copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Bottom Action Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _isExpanded = !_isExpanded;
                  });
                },
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.lavenderDark,
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: Icon(
                  _isExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 18,
                ),
                label: Text(
                  _isExpanded ? 'Show Less' : 'View Home Suggestion',
                  style: AppTextStyles.dashboardLabel(
                    color: AppColors.lavenderDark,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  setState(() {
                    _feedbackGiven = !_feedbackGiven;
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: context.palette.textPrimary,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      content: Text(
                        _feedbackGiven
                            ? 'Thank you. This suggestion stays on your dashboard.'
                            : 'Feedback removed.',
                        style: AppTextStyles.caption(color: Colors.white),
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _feedbackGiven
                        ? context.palette.mintTint
                        : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _feedbackGiven
                          ? AppColors.secondaryMintGreen
                          : context.palette.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _feedbackGiven
                            ? Icons.thumb_up_alt_rounded
                            : Icons.thumb_up_alt_outlined,
                        size: 13,
                        color: _feedbackGiven
                            ? AppColors.mintGreenDark
                            : context.palette.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _feedbackGiven ? 'Helpful' : 'Helpful?',
                        style: AppTextStyles.dashboardLabel(
                          color: _feedbackGiven
                              ? AppColors.mintGreenDark
                              : context.palette.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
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
}
