import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../data/models/activity_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class LiveActivityTimeline extends StatelessWidget {
  final List<ActivityModel> activities;
  final VoidCallback onViewAll;

  const LiveActivityTimeline({
    super.key,
    required this.activities,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ...activities.map((activity) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: CustomCard(
              padding: const EdgeInsets.all(16),
              onTap: () => _showActivityDetailSheet(context, activity),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Time & Icon column
                  Column(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _getCategoryColor(activity.category)
                              .withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _getCategoryIcon(activity.category),
                          color: _getCategoryColor(activity.category),
                          size: 22,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        activity.time,
                        style: AppTextStyles.dataLabel(
                          color: context.palette.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  // Activity details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                activity.title,
                                style: AppTextStyles.cardTitle(
                                  color: context.palette.textPrimary,
                                  fontSize: 15.5,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            StatusPill(
                              label: '${activity.durationMinutes}m',
                              backgroundColor: context.palette.skyTint,
                              textColor: AppColors.skyBlueDark,
                              fontSize: 10.5,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          activity.description,
                          style: AppTextStyles.body(
                            color: context.palette.textSecondary,
                          ).copyWith(fontSize: 13),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.softYellow.withValues(
                                  alpha: 0.4,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.mood_rounded,
                                    size: 12,
                                    color: AppColors.yellowDark,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    activity.mood,
                                    style:
                                        AppTextStyles.caption(
                                          color: AppColors.yellowDark,
                                        ).copyWith(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Text(
                              'Details'.tr(),
                              style: AppTextStyles.dashboardLabel(
                                color: AppColors.skyBlueDark,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 10,
                              color: AppColors.skyBlueDark,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: onViewAll,
            icon: const Icon(Icons.history_edu_rounded, size: 18),
            label: Text('View All Activities & Observations'.tr()),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.skyBlueDark,
              side: const BorderSide(color: AppColors.skyBlueDark, width: 1.2),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showActivityDetailSheet(BuildContext context, ActivityModel activity) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        decoration:  BoxDecoration(
          color: context.palette.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: context.palette.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _getCategoryColor(activity.category)
                        .withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _getCategoryIcon(activity.category),
                    color: _getCategoryColor(activity.category),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activity.title,
                        style: AppTextStyles.cardTitle().copyWith(fontSize: 18),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${activity.time} • ${activity.durationMinutes} mins • ${activity.category}',
                        style: AppTextStyles.caption(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'Activity Description'.tr(),
              style: AppTextStyles.dashboardLabel(fontSize: 14),
            ),
            const SizedBox(height: 6),
            Text(activity.description, style: AppTextStyles.body()),
            const SizedBox(height: 16),
            Text(
              'Teacher Observations'.tr(),
              style: AppTextStyles.dashboardLabel(fontSize: 14),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.palette.mintTint,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.secondaryMintGreen),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.format_quote_rounded,
                    color: AppColors.mintGreenDark,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      activity.teacherNotes,
                      style: AppTextStyles.body(color: context.palette.textPrimary)
                          .copyWith(fontSize: 13.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Learning Domains',
              style: AppTextStyles.dashboardLabel(fontSize: 14),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: activity.learningDomains.map((domain) {
                return StatusPill(
                  label: domain,
                  backgroundColor: context.palette.skyTint,
                  textColor: AppColors.skyBlueDark,
                  icon: Icons.check_circle_outline_rounded,
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Close'.tr()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Social-Emotional':
        return AppColors.lavenderDark;
      case 'Language & Literacy':
        return AppColors.skyBlueDark;
      case 'Creative Arts':
        return AppColors.peachDark;
      case 'Gross Motor':
        return AppColors.mintGreenDark;
      case 'Rest & Wellness':
        return AppColors.yellowDark;
      default:
        return AppColors.skyBlueDark;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Social-Emotional':
        return Icons.favorite_rounded;
      case 'Language & Literacy':
        return Icons.menu_book_rounded;
      case 'Creative Arts':
        return Icons.palette_rounded;
      case 'Gross Motor':
        return Icons.sports_gymnastics_rounded;
      case 'Rest & Wellness':
        return Icons.nightlight_round;
      default:
        return Icons.star_rounded;
    }
  }
}
