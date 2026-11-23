import 'package:flutter/material.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class OverviewCardData {
  final String title;
  final String summary;
  final String actionLabel;
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final Color cardBorderColor;
  final VoidCallback onAction;

  const OverviewCardData({
    required this.title,
    required this.summary,
    required this.actionLabel,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.cardBorderColor,
    required this.onAction,
  });
}

class TodayOverviewSection extends StatelessWidget {
  final List<OverviewCardData> cards;

  const TodayOverviewSection({super.key, required this.cards});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Adapt child aspect ratio based on available screen width
        final isSmall = constraints.maxWidth < 360;
        final aspectRatio = isSmall ? 1.05 : 1.16;

        return GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: cards.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: aspectRatio,
          ),
          itemBuilder: (context, index) {
            final card = cards[index];
            return CustomCard(
              padding: const EdgeInsets.all(14),
              borderColor: card.cardBorderColor.withValues(alpha: 0.4),
              onTap: card.onAction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: card.iconBgColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(card.icon, size: 20, color: card.iconColor),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: card.iconBgColor.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              card.actionLabel,
                              style: AppTextStyles.dashboardLabel(
                                color: card.iconColor,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 9,
                              color: card.iconColor,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        card.title,
                        style: AppTextStyles.cardTitle(fontSize: 14.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        card.summary,
                        style: AppTextStyles.dataLabel(
                          color: context.palette.textSecondary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w400,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
