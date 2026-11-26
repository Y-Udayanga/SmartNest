import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dashboard_states.dart';
import '../../../../data/models/child_observation_model.dart';
import '../../data/models/development_models.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Recent parent-visible or educator-appropriate observations list
/// with formatted dates, qualitative badges, and "View All" CTA.
class RecentObservationsSection extends StatelessWidget {
  final List<ChildObservationModel> observations;
  final VoidCallback onViewAllTap;
  final ValueChanged<ChildObservationModel>? onObservationTap;

  const RecentObservationsSection({
    super.key,
    required this.observations,
    required this.onViewAllTap,
    this.onObservationTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header with View All action
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Icon(
                    Icons.rate_review_outlined,
                    size: 18,
                    color: SmartNestPalette.active.accentFor(
                      AppColors.skyBlueDark,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Recent Observations',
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
            TextButton(
              key: const Key('btn_view_all_observations'),
              onPressed: onViewAllTap,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.skyBlueDark,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'View All'.tr(),
                    style: AppTextStyles.caption(
                      color: SmartNestPalette.active.accentFor(
                        AppColors.skyBlueDark,
                      ),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 3),
                  const Icon(Icons.arrow_forward_rounded, size: 13),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        if (observations.isEmpty)
          const AppEmptyState(
            title: 'No Recent Observations',
            message: 'No recent learning observations recorded for this child.',
            icon: Icons.event_note_outlined,
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: observations.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final obs = observations[index];
              return _buildObservationCard(context, obs);
            },
          ),
      ],
    );
  }

  Widget _buildObservationCard(
    BuildContext context,
    ChildObservationModel obs,
  ) {
    final categoryType = DevelopmentCategoryType.fromString(obs.domain);
    final indicator = obs.indicator;
    final dateStr = _formatDate(obs.date);

    return InkWell(
      key: Key('observation_card_${obs.id}'),
      onTap: onObservationTap != null ? () => onObservationTap!(obs) : null,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.palette.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.palette.border, width: 1.1),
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
            // Top Row: Category pill, Qualitative Indicator, Date
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: SmartNestPalette.active.surfaceFor(
                          categoryType.pastelColor,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: categoryType.accentColor.withValues(
                            alpha: 0.3,
                          ),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            categoryType.emoji,
                            style: const TextStyle(fontSize: 10),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              categoryType.displayName,
                              style: AppTextStyles.caption(
                                color: SmartNestPalette.active.accentFor(
                                  categoryType.accentColor,
                                ),
                                fontWeight: FontWeight.w700,
                                fontSize: 10.5,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  dateStr,
                  style: AppTextStyles.caption(
                    color: context.palette.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Title & Short description
            Text(
              obs.title,
              style: AppTextStyles.cardTitle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              obs.description,
              style: AppTextStyles.body(
                color: context.palette.textSecondary,
                fontSize: 12.5,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),

            // Bottom row: Teacher name & Qualitative indicator badge
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.person_outline_rounded,
                        size: 13,
                        color: context.palette.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Teacher: Ms. Nethmi',
                          style: AppTextStyles.caption(
                            color: context.palette.textSecondary,
                            fontWeight: FontWeight.w500,
                            fontSize: 11,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                // Indicator Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: SmartNestPalette.active.surfaceFor(
                      indicator.backgroundColor,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        indicator.emoji,
                        style: const TextStyle(fontSize: 11),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        indicator.label,
                        style: AppTextStyles.caption(
                          color: SmartNestPalette.active.accentFor(
                            indicator.color,
                          ),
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
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inHours < 1) {
      return 'Just now';
    } else if (diff.inHours < 24 && date.day == now.day) {
      return 'Today, ${DateFormat('h:mm a').format(date)}';
    } else if (diff.inDays == 1 || (diff.inDays == 0 && date.day != now.day)) {
      return 'Yesterday, ${DateFormat('h:mm a').format(date)}';
    } else {
      return DateFormat('MMM d, yyyy').format(date);
    }
  }
}
