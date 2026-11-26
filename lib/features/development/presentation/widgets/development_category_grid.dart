import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/development_models.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Eight interactive development category cards with pastel accents,
/// qualitative indicators, observation counts, and detail navigation.
class DevelopmentCategoryGrid extends StatelessWidget {
  final List<DevelopmentCategorySummary> categories;
  final ValueChanged<DevelopmentCategoryType> onCategorySelected;

  const DevelopmentCategoryGrid({
    super.key,
    required this.categories,
    required this.onCategorySelected,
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
                    Icons.grid_view_rounded,
                    size: 18,
                    color: SmartNestPalette.active.accentFor(
                      AppColors.skyBlueDark,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Development Categories',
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
            Text(
              '8 Core Areas'.tr(),
              style: AppTextStyles.caption(
                color: SmartNestPalette.active.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 8 Interactive Category Cards
        LayoutBuilder(
          builder: (context, constraints) {
            // Adaptive column count: 2 columns on mobile, 3 or 4 on wider screens
            final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final crossAxisCount = (constraints.maxWidth / (180 * textScale))
                .floor()
                .clamp(1, 4);
            final spacing = 12.0;
            final itemWidth =
                (constraints.maxWidth - (spacing * (crossAxisCount - 1))) /
                crossAxisCount;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: categories.map((cat) {
                return _buildCategoryCard(cat, itemWidth);
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCategoryCard(DevelopmentCategorySummary cat, double width) {
    final indicator = cat.latestIndicator;

    return InkWell(
      key: Key('category_card_${cat.type.name}'),
      onTap: () => onCategorySelected(cat.type),
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: SmartNestPalette.active.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: cat.accentColor.withValues(alpha: 0.35),
            width: 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: cat.accentColor.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: Emoji/Icon in pastel circle & count badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: SmartNestPalette.active.surfaceFor(cat.pastelColor),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      cat.emoji,
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: SmartNestPalette.active.surfaceFor(cat.pastelColor),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${cat.observationCount} obs',
                    style: AppTextStyles.caption(
                      color: SmartNestPalette.active.accentFor(cat.accentColor),
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Category Name
            Text(
              cat.name,
              style: AppTextStyles.cardTitle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),

            // Short Description
            Text(
              cat.description,
              style: AppTextStyles.caption(
                color: SmartNestPalette.active.textSecondary,
                fontSize: 11,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),

            // Qualitative Indicator Pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: SmartNestPalette.active.surfaceFor(
                  indicator.backgroundColor,
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: indicator.color.withValues(alpha: 0.3),
                  width: 0.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(indicator.emoji, style: const TextStyle(fontSize: 11)),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      indicator.label,
                      style: AppTextStyles.caption(
                        color: SmartNestPalette.active.accentFor(
                          indicator.color,
                        ),
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Navigation action hint
            Row(
              children: [
                Flexible(
                  child: Text(
                    'Explore Area',
                    style: AppTextStyles.caption(
                      color: SmartNestPalette.active.accentFor(cat.accentColor),
                      fontWeight: FontWeight.w700,
                      fontSize: 10.5,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 3),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 11,
                  color: SmartNestPalette.active.accentFor(cat.accentColor),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
