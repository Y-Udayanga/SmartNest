import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Preschool-themed illustration container featuring subtle floating clouds,
/// gentle stars, pastel bubbles, and playful building blocks.
class SplashIllustration extends StatelessWidget {
  final Animation<double> floatAnimation;

  const SplashIllustration({super.key, required this.floatAnimation});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: floatAnimation,
      builder: (context, child) {
        final floatOffset = math.sin(floatAnimation.value * 2 * math.pi) * 8.0;
        final swayOffset = math.cos(floatAnimation.value * 2 * math.pi) * 6.0;

        return SizedBox(
          width: 320,
          height: 190,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Central glowing preschool scene card
              Transform.translate(
                offset: Offset(0, floatOffset * 0.5),
                child: Container(
                  width: 280,
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primarySkyBlue.withValues(alpha: 0.25),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: Stack(
                      children: [
                        // Subtle pastel rainbow background
                        Positioned(
                          top: -30,
                          right: -30,
                          child: Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  AppColors.softYellow.withValues(alpha: 0.6),
                                  AppColors.accentPeach.withValues(alpha: 0.2),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Happy Sun icon
                        Positioned(
                          top: 14,
                          right: 18,
                          child: Icon(
                            Icons.wb_sunny_rounded,
                            size: 32,
                            color: AppColors.yellowDark.withValues(alpha: 0.85),
                          ),
                        ),
                        // Cheerful classroom blocks and elements
                        Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildMiniCard(
                                icon: Icons.palette_rounded,
                                label: 'Creativity',
                                color: AppColors.lavender,
                                darkColor: AppColors.lavenderDark,
                              ),
                              const SizedBox(width: 12),
                              _buildMiniCard(
                                icon: Icons.menu_book_rounded,
                                label: 'Learning',
                                color: AppColors.primarySkyBlue,
                                darkColor: AppColors.skyBlueDark,
                              ),
                              const SizedBox(width: 12),
                              _buildMiniCard(
                                icon: Icons.sports_soccer_rounded,
                                label: 'Play',
                                color: AppColors.secondaryMintGreen,
                                darkColor: AppColors.mintGreenDark,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Floating cloud 1 (Top Left)
              Positioned(
                top: 0 + floatOffset,
                left: 10 + swayOffset,
                child: _buildCloud(size: 48, opacity: 0.9),
              ),

              // Floating cloud 2 (Bottom Right)
              Positioned(
                bottom: 8 - floatOffset,
                right: 8 - swayOffset,
                child: _buildCloud(size: 40, opacity: 0.8),
              ),

              // Floating star 1 (Top Right)
              Positioned(
                top: 8 - floatOffset * 0.8,
                right: 36 + swayOffset,
                child: const Icon(
                  Icons.star_rounded,
                  size: 24,
                  color: AppColors.yellowDark,
                ),
              ),

              // Floating star 2 (Bottom Left)
              Positioned(
                bottom: 14 + floatOffset * 0.8,
                left: 32 - swayOffset,
                child: Icon(
                  Icons.auto_awesome,
                  size: 20,
                  color: AppColors.peachDark.withValues(alpha: 0.7),
                ),
              ),

              // Little green leaf badge
              Positioned(
                bottom: -2 + floatOffset * 0.6,
                right: 70 + swayOffset * 0.5,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: const BoxDecoration(
                    color: AppColors.mintGreenLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.eco_rounded,
                    size: 16,
                    color: AppColors.mintGreenDark,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMiniCard({
    required IconData icon,
    required String label,
    required Color color,
    required Color darkColor,
  }) {
    return Container(
      width: 72,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.7), width: 1.2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: darkColor.withValues(alpha: 0.15),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, size: 20, color: darkColor),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: darkColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCloud({required double size, required double opacity}) {
    return Container(
      width: size * 1.5,
      height: size * 0.9,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: opacity),
        borderRadius: BorderRadius.circular(size),
        boxShadow: [
          BoxShadow(
            color: AppColors.skyBlueDark.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: size * 0.25,
            top: -size * 0.25,
            child: Container(
              width: size * 0.65,
              height: size * 0.65,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: opacity),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: size * 0.2,
            top: -size * 0.15,
            child: Container(
              width: size * 0.5,
              height: size * 0.5,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: opacity),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
