import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

import '../../../../core/localization/app_strings.dart';
/// Attractive preschool educational illustration for the SmartNest Login screen.
/// Features a friendly preschool learning center card with floating educational
/// elements (blocks, stars, pencils, secure learning shield) and gentle floating animation.
class LoginIllustration extends StatelessWidget {
  final Animation<double> floatAnimation;

  const LoginIllustration({super.key, required this.floatAnimation});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: floatAnimation,
      builder: (context, child) {
        final floatOffset = math.sin(floatAnimation.value * 2 * math.pi) * 4.0;
        final swayOffset = math.cos(floatAnimation.value * 2 * math.pi) * 3.0;

        return SizedBox(
          width: 260,
          height: 140,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Soft background pastel aura
              Positioned(
                top: 10 + floatOffset * 0.4,
                child: Container(
                  width: 140,
                  height: 110,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(60),
                    gradient: RadialGradient(
                      colors: [
                        AppColors.skyBlueLight.withValues(alpha: 0.5),
                        AppColors.peachLight.withValues(alpha: 0.25),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // Main Learning & Welcome Card
              Transform.translate(
                offset: Offset(0, floatOffset * 0.5),
                child: Container(
                  width: 210,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: AppColors.primarySkyBlue.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.skyBlueDark.withValues(alpha: 0.10),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Preschool icon / crest badge
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.skyBlueLight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Center(
                          child: Text('🏫', style: TextStyle(fontSize: 22)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Portal Label and mini pills
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                _buildMiniBadge('A', AppColors.primarySkyBlue),
                                const SizedBox(width: 4),
                                _buildMiniBadge(
                                  'B',
                                  AppColors.secondaryMintGreen,
                                ),
                                const SizedBox(width: 4),
                                _buildMiniBadge('C', AppColors.accentPeach),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'SmartNest Portal'.tr(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryText,
                                letterSpacing: 0.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Floating playful graduation cap / child avatar (top left)
              Positioned(
                top: 4 + floatOffset,
                left: 12 + swayOffset,
                child: _buildFloatingBubble('🎒', AppColors.peachLight),
              ),

              // Floating star (top right)
              Positioned(
                top: 8 - floatOffset,
                right: 14 - swayOffset,
                child: const Icon(
                  Icons.star_rounded,
                  size: 24,
                  color: AppColors.yellowDark,
                ),
              ),

              // Floating pencil / learning badge (bottom left)
              Positioned(
                bottom: 8 + floatOffset * 0.7,
                left: 18 - swayOffset,
                child: _buildFloatingBubble('✏️', AppColors.mintGreenLight),
              ),

              // Floating security key / shield badge (bottom right)
              Positioned(
                bottom: 6 - floatOffset * 0.7,
                right: 18 + swayOffset,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: AppColors.lavenderLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.verified_user_rounded,
                    size: 16,
                    color: AppColors.lavenderDark,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static Widget _buildMiniBadge(String letter, Color color) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Center(
        child: Text(
          letter,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryText,
          ),
        ),
      ),
    );
  }

  static Widget _buildFloatingBubble(String emoji, Color bg) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: bg.withValues(alpha: 0.5),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(child: Text(emoji, style: const TextStyle(fontSize: 15))),
    );
  }
}
