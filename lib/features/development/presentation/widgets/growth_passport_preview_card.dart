import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/development_models.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Growth Passport Preview Card displaying memorable milestone entries,
/// keepsake stamps, and direct navigation to the full Growth Passport screen.
class GrowthPassportPreviewCard extends StatelessWidget {
  final GrowthPassportEntry? latestEntry;
  final VoidCallback onViewPassport;

  const GrowthPassportPreviewCard({
    super.key,
    required this.latestEntry,
    required this.onViewPassport,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Row(
              children: [
                Icon(
                  Icons.card_membership_rounded,
                  size: 18,
                  color: SmartNestPalette.active.accentFor(
                    AppColors.lavenderDark,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Growth Passport'.tr(),
                  style: AppTextStyles.sectionHeading(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            TextButton(
              key: const Key('btn_view_passport_header'),
              onPressed: onViewPassport,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.lavenderDark,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'View Passport',
                    style: AppTextStyles.caption(
                      color: SmartNestPalette.active.accentFor(
                        AppColors.lavenderDark,
                      ),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_forward_rounded, size: 14),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        if (latestEntry == null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.palette.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: context.palette.border),
            ),
            child: Row(
              children: [
                const Text('📘', style: TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your Passport is Ready',
                        style: AppTextStyles.cardTitle(fontSize: 14),
                      ),
                      Text(
                        'New milestone stamps will be stamped as your child explores!',
                        style: AppTextStyles.caption(
                          color: context.palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          InkWell(
            key: const Key('card_growth_passport_preview'),
            onTap: onViewPassport,
            borderRadius: BorderRadius.circular(22),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: SmartNestPalette.active.surfaceColors([
                    Color(0xFFFCF9FF), // Soft lavender tint
                    Colors.white,
                    Color(0xFFF7F3FF),
                  ]),
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: AppColors.lavender.withValues(alpha: 0.8),
                  width: 1.3,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x106B48B8),
                    blurRadius: 14,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Row: Category tag, date, and passport stamp
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: latestEntry!.category.pastelColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: latestEntry!.category.accentColor.withValues(
                              alpha: 0.3,
                            ),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              latestEntry!.category.emoji,
                              style: const TextStyle(fontSize: 11),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                latestEntry!.category.displayName,
                                style: AppTextStyles.caption(
                                  color: latestEntry!.category.accentColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        DateFormat('MMMM d, yyyy').format(latestEntry!.date),
                        style: AppTextStyles.caption(
                          color: context.palette.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Middle Row: Passport Stamp Emblem & Milestone Quote
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Stamp Emblem
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: latestEntry!.badgeColor.withValues(
                            alpha: 0.12,
                          ),
                          border: Border.all(
                            color: latestEntry!.badgeColor.withValues(
                              alpha: 0.4,
                            ),
                            width: 1.8,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            latestEntry!.stampEmoji,
                            style: const TextStyle(fontSize: 26),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),

                      // Title & Quote
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              latestEntry!.title,
                              style: AppTextStyles.cardTitle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '"${latestEntry!.quoteOrMilestone}"',
                              style: AppTextStyles.body(
                                fontSize: 13,
                                color: context.palette.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Bottom Action Link & Teacher Sign-off
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Icon(
                              Icons.verified_outlined,
                              size: 13,
                              color: SmartNestPalette.active.accentFor(
                                AppColors.mintGreenDark,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Recorded by ${latestEntry!.teacherName}',
                                style: AppTextStyles.caption(
                                  color: context.palette.textSecondary,
                                  fontSize: 11,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Open Passport →',
                        style: AppTextStyles.caption(
                          color: SmartNestPalette.active.accentFor(
                            AppColors.lavenderDark,
                          ),
                          fontWeight: FontWeight.w800,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
