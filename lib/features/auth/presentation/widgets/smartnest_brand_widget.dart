import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';

/// Reusable SmartNest brand widget featuring the custom preschool nest emblem
/// and typography consistent with the SmartNest design system.
class SmartNestBrandWidget extends StatelessWidget {
  final double logoSize;
  final bool showText;
  final bool compact;
  final TextStyle? customTextStyle;

  const SmartNestBrandWidget({
    super.key,
    this.logoSize = 84,
    this.showText = true,
    this.compact = false,
    this.customTextStyle,
  });

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildLogoIcon(logoSize),
          if (showText) ...[
            const SizedBox(width: 10),
            Text.rich(
              TextSpan(
                text: 'Smart',
                style:
                    customTextStyle ??
                    AuthTextStyles.screenHeading(fontSize: 20),
                children: [
                  TextSpan(
                    text: 'Nest',
                    style:
                        (customTextStyle ??
                                AuthTextStyles.screenHeading(fontSize: 20))
                            .copyWith(color: AppColors.skyBlueDark),
                  ),
                ],
              ),
            ),
          ],
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildLogoIcon(logoSize),
        if (showText) ...[
          const SizedBox(height: 16),
          Text.rich(
            TextSpan(
              text: 'Smart',
              style: customTextStyle ?? AuthTextStyles.splashAppName(),
              children: [
                TextSpan(
                  text: 'Nest',
                  style: (customTextStyle ?? AuthTextStyles.splashAppName())
                      .copyWith(color: AppColors.skyBlueDark),
                ),
                const TextSpan(text: ' ✨', style: TextStyle(fontSize: 22)),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildLogoIcon(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primarySkyBlue,
            AppColors.secondaryMintGreen,
            AppColors.accentPeach,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.skyBlueDark.withValues(alpha: 0.18),
            blurRadius: size * 0.25,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      padding: EdgeInsets.all(size * 0.08),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Soft background nest glow
            Positioned(
              bottom: size * 0.16,
              child: Container(
                width: size * 0.52,
                height: size * 0.28,
                decoration: BoxDecoration(
                  color: AppColors.peachLight,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(size * 0.26),
                    bottomRight: Radius.circular(size * 0.26),
                  ),
                ),
              ),
            ),
            // Nest icon emblem
            Icon(
              Icons.cottage_rounded,
              size: size * 0.44,
              color: AppColors.skyBlueDark,
            ),
            // Playful glowing star / seedling at top right
            Positioned(
              top: size * 0.12,
              right: size * 0.16,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: AppColors.softYellow,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: size * 0.2,
                  color: AppColors.yellowDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
