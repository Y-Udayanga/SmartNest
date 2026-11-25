import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Attractive animated page indicator component for the SmartNest onboarding tour.
/// Uses smooth animated capsules that dynamically expand and reflect the active page's accent color.
class OnboardingPageIndicator extends StatelessWidget {
  final int count;
  final int currentPage;
  final Color activeColor;
  final ValueChanged<int>? onDotTapped;

  const OnboardingPageIndicator({
    super.key,
    required this.count,
    required this.currentPage,
    this.activeColor = AppColors.skyBlueDark,
    this.onDotTapped,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(count, (index) {
        final isActive = index == currentPage;

        return GestureDetector(
          onTap: onDotTapped != null ? () => onDotTapped!(index) : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            height: 8,
            width: isActive ? 28 : 8,
            decoration: BoxDecoration(
              color: isActive ? activeColor : context.palette.border,
              borderRadius: BorderRadius.circular(4),
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: activeColor.withValues(alpha: 0.35),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
          ),
        );
      }),
    );
  }
}
