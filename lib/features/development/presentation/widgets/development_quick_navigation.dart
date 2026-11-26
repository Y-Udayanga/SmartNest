import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Quick Navigation buttons providing one-tap access to all 5 module sub-sections:
/// 1. Category Details
/// 2. Observation History
/// 3. Progress Charts
/// 4. Growth Passport
/// 5. Monthly Report
class DevelopmentQuickNavigation extends StatelessWidget {
  final VoidCallback onCategoryDetails;
  final VoidCallback onObservationHistory;
  final VoidCallback onProgressCharts;
  final VoidCallback onGrowthPassport;
  final VoidCallback onMonthlyReport;

  const DevelopmentQuickNavigation({
    super.key,
    required this.onCategoryDetails,
    required this.onObservationHistory,
    required this.onProgressCharts,
    required this.onGrowthPassport,
    required this.onMonthlyReport,
  });

  @override
  Widget build(BuildContext context) {
    final navItems = [
      _NavItem(
        key: const Key('quick_nav_categories'),
        label: 'Category Details',
        icon: Icons.category_rounded,
        color: SmartNestPalette.active.accentFor(AppColors.skyBlueDark),
        bgColor: context.palette.skyTint,
        borderColor: AppColors.primarySkyBlue,
        onTap: onCategoryDetails,
      ),
      _NavItem(
        key: const Key('quick_nav_history'),
        label: 'Observation History',
        icon: Icons.history_edu_rounded,
        color: SmartNestPalette.active.accentFor(AppColors.lavenderDark),
        bgColor: context.palette.lavenderTint,
        borderColor: AppColors.lavender,
        onTap: onObservationHistory,
      ),
      _NavItem(
        key: const Key('quick_nav_charts'),
        label: 'Progress Charts',
        icon: Icons.insights_rounded,
        color: SmartNestPalette.active.accentFor(AppColors.mintGreenDark),
        bgColor: context.palette.mintTint,
        borderColor: AppColors.secondaryMintGreen,
        onTap: onProgressCharts,
      ),
      _NavItem(
        key: const Key('quick_nav_passport'),
        label: 'Growth Passport',
        icon: Icons.card_membership_rounded,
        color: SmartNestPalette.active.accentFor(const Color(0xFFD84A78)),
        bgColor: SmartNestPalette.active.surfaceFor(const Color(0xFFFFEFF5)),
        borderColor: const Color(0xFFFFBFD4),
        onTap: onGrowthPassport,
      ),
      _NavItem(
        key: const Key('quick_nav_report'),
        label: 'Monthly Report',
        icon: Icons.summarize_rounded,
        color: SmartNestPalette.active.accentFor(AppColors.yellowDark),
        bgColor: context.palette.yellowTint,
        borderColor: AppColors.softYellow,
        onTap: onMonthlyReport,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.explore_outlined,
              size: 18,
              color: SmartNestPalette.active.accentFor(AppColors.skyBlueDark),
            ),
            const SizedBox(width: 8),
            Text(
              'Quick Navigation'.tr(),
              style: AppTextStyles.sectionHeading(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Horizontal scrolling chips / cards for quick navigation
        SizedBox(
          height: 104,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: navItems.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final item = navItems[index];
              return InkWell(
                key: item.key,
                onTap: item.onTap,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: 110,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: context.palette.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: item.borderColor.withValues(alpha: 0.6),
                      width: 1.2,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0A273449),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: SmartNestPalette.active.surfaceFor(
                            item.bgColor,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(item.icon, size: 20, color: item.color),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.label,
                        style: AppTextStyles.caption(
                          color: context.palette.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 10.5,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _NavItem {
  final Key key;
  final String label;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final Color borderColor;
  final VoidCallback onTap;

  const _NavItem({
    required this.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.borderColor,
    required this.onTap,
  });
}
