import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Attractive preschool and nursery-themed illustration for the SmartNest Password Recovery screen.
/// Features a warm welcoming security/recovery card with an envelope, friendly lock/key badges,
/// floating elements (stars, paper plane, heart, key), and gentle floating animation.
class ForgotPasswordIllustration extends StatefulWidget {
  final bool enableContinuousAnimation;
  final bool isConfirmed;

  const ForgotPasswordIllustration({
    super.key,
    this.enableContinuousAnimation = true,
    this.isConfirmed = false,
  });

  @override
  State<ForgotPasswordIllustration> createState() =>
      _ForgotPasswordIllustrationState();
}

class _ForgotPasswordIllustrationState extends State<ForgotPasswordIllustration>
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
        final floatOffset =
            widget.enableContinuousAnimation
                ? math.sin(_animation.value * 2 * math.pi) * 4.0
                : 0.0;
        final swayOffset =
            widget.enableContinuousAnimation
                ? math.cos(_animation.value * 2 * math.pi) * 3.0
                : 0.0;

        return SizedBox(
          width: 270,
          height: 140,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Soft background pastel aura
              Positioned(
                top: 8 + floatOffset * 0.3,
                child: Container(
                  width: 170,
                  height: 110,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(60),
                    gradient: RadialGradient(
                      colors: [
                        widget.isConfirmed
                            ? AppColors.secondaryMintGreen.withValues(alpha: 0.45)
                            : AppColors.primarySkyBlue.withValues(alpha: 0.35),
                        widget.isConfirmed
                            ? AppColors.peachLight.withValues(alpha: 0.25)
                            : AppColors.mintGreenLight.withValues(alpha: 0.25),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // Main Card
              Transform.translate(
                offset: Offset(0, floatOffset * 0.5),
                child: Container(
                  width: 220,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color:
                          widget.isConfirmed
                              ? AppColors.secondaryMintGreen.withValues(
                                alpha: 0.55,
                              )
                              : AppColors.primarySkyBlue.withValues(
                                alpha: 0.55,
                              ),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color:
                            widget.isConfirmed
                                ? AppColors.mintGreenDark.withValues(alpha: 0.09)
                                : AppColors.skyBlueDark.withValues(alpha: 0.09),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Badge icon
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color:
                              widget.isConfirmed
                                  ? AppColors.mintGreenLight
                                  : AppColors.skyBlueLight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            widget.isConfirmed ? '💌' : '🔐',
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Label & Subtitle in Flexible column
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
                                  widget.isConfirmed ? 'CONFIRMED' : 'RECOVERY',
                                  widget.isConfirmed
                                      ? AppColors.mintGreenDark
                                      : AppColors.skyBlueDark,
                                ),
                                _buildMiniTag(
                                  'DEMO',
                                  AppColors.peachDark,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.isConfirmed
                                  ? 'Instructions Sent'
                                  : 'Reset Assistance',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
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

              // Floating key / envelope (top left)
              Positioned(
                top: 4 + floatOffset,
                left: 10 + swayOffset,
                child: _buildFloatingBubble(
                  widget.isConfirmed ? '✉️' : '🔑',
                  AppColors.yellowLight,
                ),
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

              // Floating heart / sprout (bottom left)
              Positioned(
                bottom: 6 + floatOffset * 0.7,
                left: 16 - swayOffset,
                child: _buildFloatingBubble(
                  widget.isConfirmed ? '🎉' : '🛡️',
                  AppColors.mintGreenLight,
                ),
              ),

              // Floating paper plane / check (bottom right)
              Positioned(
                bottom: 8 - floatOffset * 0.7,
                right: 14 + swayOffset,
                child: _buildFloatingBubble(
                  widget.isConfirmed ? '✨' : '📨',
                  AppColors.peachLight,
                ),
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
            color: bg.withValues(alpha: 0.4),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: Text(emoji, style: const TextStyle(fontSize: 15)),
      ),
    );
  }
}
