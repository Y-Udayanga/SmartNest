import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

import '../../../../core/localization/app_strings.dart';
/// Attractive preschool and nursery-themed illustration for the SmartNest Registration screen.
/// Features a warm welcoming nursery card with floating early-learning elements
/// (seedling, teddy/blocks, star, puzzle piece, nursery nest) and gentle floating animation.
class RegistrationIllustration extends StatefulWidget {
  final bool enableContinuousAnimation;

  const RegistrationIllustration({
    super.key,
    this.enableContinuousAnimation = true,
  });

  @override
  State<RegistrationIllustration> createState() =>
      _RegistrationIllustrationState();
}

class _RegistrationIllustrationState extends State<RegistrationIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutSine,
    );

    if (widget.enableContinuousAnimation) {
      _controller.repeat(reverse: true);
    } else {
      _controller.value = 0.5;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final floatOffset = widget.enableContinuousAnimation
            ? math.sin(_animation.value * 2 * math.pi) * 4.0
            : 0.0;
        final swayOffset = widget.enableContinuousAnimation
            ? math.cos(_animation.value * 2 * math.pi) * 3.0
            : 0.0;

        return SizedBox(
          width: 270,
          height: 135,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Soft background pastel aura
              Positioned(
                top: 8 + floatOffset * 0.3,
                child: Container(
                  width: 160,
                  height: 105,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(60),
                    gradient: RadialGradient(
                      colors: [
                        AppColors.secondaryMintGreen.withValues(alpha: 0.40),
                        AppColors.primarySkyBlue.withValues(alpha: 0.25),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // Main Nursery Community Card
              Transform.translate(
                offset: Offset(0, floatOffset * 0.5),
                child: Container(
                  width: 220,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.secondaryMintGreen.withValues(
                        alpha: 0.5,
                      ),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.mintGreenDark.withValues(alpha: 0.08),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Nursery seedling badge
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.mintGreenLight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Center(
                          child: Text('🌱', style: TextStyle(fontSize: 22)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Community Label and mini pills
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Wrap(
                              spacing: 4,
                              runSpacing: 2,
                              children: [
                                _buildMiniTag(
                                  'NURSERY',
                                  AppColors.mintGreenDark,
                                ),
                                _buildMiniTag('FAMILY', AppColors.skyBlueDark),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'SmartNest Family'.tr(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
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

              // Floating teddy / toy (top left)
              Positioned(
                top: 4 + floatOffset,
                left: 10 + swayOffset,
                child: _buildFloatingBubble('🧸', AppColors.peachLight),
              ),

              // Floating star (top right)
              Positioned(
                top: 6 - floatOffset,
                right: 14 - swayOffset,
                child: const Icon(
                  Icons.star_rounded,
                  size: 24,
                  color: AppColors.yellowDark,
                ),
              ),

              // Floating sprout / leaf (bottom left)
              Positioned(
                bottom: 6 + floatOffset * 0.7,
                left: 16 - swayOffset,
                child: _buildFloatingBubble('🌿', AppColors.mintGreenLight),
              ),

              // Floating puzzle piece (bottom right)
              Positioned(
                bottom: 8 - floatOffset * 0.7,
                right: 14 + swayOffset,
                child: _buildFloatingBubble('🧩', AppColors.lavenderLight),
              ),
            ],
          ),
        );
      },
    );
  }

  static Widget _buildMiniTag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w800,
          color: color,
          letterSpacing: 0.3,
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
