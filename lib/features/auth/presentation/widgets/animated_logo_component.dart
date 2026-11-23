import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';
import 'smartnest_brand_widget.dart';

/// Animated logo component handling coordinated fade-in, gentle scale bounce,
/// and smooth tagline reveal.
class AnimatedLogoComponent extends StatelessWidget {
  final AnimationController animationController;
  final double logoSize;

  const AnimatedLogoComponent({
    super.key,
    required this.animationController,
    this.logoSize = 100,
  });

  @override
  Widget build(BuildContext context) {
    // 1. Logo Scale (gentle spring/back ease)
    final scaleAnimation = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: animationController,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOutBack),
      ),
    );

    // 2. Logo Fade
    final logoFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: animationController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );

    // 3. Tagline Slide and Fade
    final taglineFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: animationController,
        curve: const Interval(0.4, 0.9, curve: Curves.easeOut),
      ),
    );

    final taglineSlideAnimation =
        Tween<Offset>(begin: const Offset(0.0, 0.4), end: Offset.zero).animate(
          CurvedAnimation(
            parent: animationController,
            curve: const Interval(0.4, 0.9, curve: Curves.easeOutCubic),
          ),
        );

    return AnimatedBuilder(
      animation: animationController,
      builder: (context, child) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Scaled and faded brand emblem & name
            Transform.scale(
              scale: scaleAnimation.value,
              child: Opacity(
                opacity: logoFadeAnimation.value,
                child: SmartNestBrandWidget(logoSize: logoSize, showText: true),
              ),
            ),
            const SizedBox(height: 10),
            // Sliding and fading tagline
            SlideTransition(
              position: taglineSlideAnimation,
              child: Opacity(
                opacity: taglineFadeAnimation.value,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primarySkyBlue.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    'Little Steps, Bright Futures!',
                    style: AuthTextStyles.tagline(
                      color: AppColors.skyBlueDark,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
