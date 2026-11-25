import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';

import '../../../../core/localization/app_strings.dart';
/// Interactive, preschool-themed illustrations for all 4 onboarding pages.
/// Built with Flutter shapes, gradients, and subtle floating animations.

/// Page 1 Illustration: Welcome to SmartNest preschool environment
class WelcomeOnboardingIllustration extends StatelessWidget {
  final Animation<double> floatAnimation;

  const WelcomeOnboardingIllustration({
    super.key,
    required this.floatAnimation,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: floatAnimation,
      builder: (context, child) {
        final floatOffset = math.sin(floatAnimation.value * 2 * math.pi) * 6.0;
        final swayOffset = math.cos(floatAnimation.value * 2 * math.pi) * 4.0;

        return SizedBox(
          width: 310,
          height: 200,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Background soft circular glow
              Positioned(
                top: 15 + floatOffset * 0.5,
                child: Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.primarySkyBlue.withValues(alpha: 0.35),
                        AppColors.skyBlueLight.withValues(alpha: 0.1),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // Main Preschool Center Card (scaled down gracefully if needed)
              Transform.translate(
                offset: Offset(0, floatOffset * 0.4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    width: 270,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: AppColors.primarySkyBlue.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.skyBlueDark.withValues(alpha: 0.14),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildBuildingBlock(
                              'S',
                              AppColors.primarySkyBlue,
                              AppColors.skyBlueDark,
                            ),
                            const SizedBox(width: 6),
                            _buildBuildingBlock(
                              'M',
                              AppColors.secondaryMintGreen,
                              AppColors.mintGreenDark,
                            ),
                            const SizedBox(width: 6),
                            _buildBuildingBlock(
                              'A',
                              AppColors.accentPeach,
                              AppColors.peachDark,
                            ),
                            const SizedBox(width: 6),
                            _buildBuildingBlock(
                              'R',
                              AppColors.lavender,
                              AppColors.lavenderDark,
                            ),
                            const SizedBox(width: 6),
                            _buildBuildingBlock(
                              'T',
                              AppColors.softYellow,
                              AppColors.yellowDark,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.skyBlueLight,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('🏫', style: TextStyle(fontSize: 16)),
                                SizedBox(width: 6),
                                Text(
                                  'SmartNest Early Learning',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.skyBlueDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Floating playful child avatar (top left)
              Positioned(
                top: 0 + floatOffset,
                left: 12 + swayOffset,
                child: _buildAvatarBubble(
                  '👦',
                  AppColors.skyBlueLight,
                  AppColors.skyBlueDark,
                ),
              ),

              // Floating playful child avatar (top right)
              Positioned(
                top: 6 - floatOffset,
                right: 14 - swayOffset,
                child: _buildAvatarBubble(
                  '👧',
                  AppColors.peachLight,
                  AppColors.peachDark,
                ),
              ),

              // Floating colorful star (bottom left)
              Positioned(
                bottom: 6 + floatOffset * 0.8,
                left: 20 - swayOffset,
                child: const Icon(
                  Icons.star_rounded,
                  size: 26,
                  color: AppColors.yellowDark,
                ),
              ),

              // Floating book badge (bottom right)
              Positioned(
                bottom: 2 - floatOffset * 0.6,
                right: 24 + swayOffset,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: AppColors.mintGreenLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.auto_stories_rounded,
                    size: 18,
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

  Widget _buildBuildingBlock(String letter, Color bg, Color text) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: bg, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: text.withValues(alpha: 0.12),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: text,
        ),
      ),
    );
  }

  Widget _buildAvatarBubble(String emoji, Color bg, Color border) {
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: border.withValues(alpha: 0.4), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Text(emoji, style: const TextStyle(fontSize: 20)),
    );
  }
}

/// Page 2 Illustration: Stay Connected with real-time child updates on smartphone
class ConnectedOnboardingIllustration extends StatelessWidget {
  final Animation<double> floatAnimation;

  const ConnectedOnboardingIllustration({
    super.key,
    required this.floatAnimation,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: floatAnimation,
      builder: (context, child) {
        final floatOffset = math.sin(floatAnimation.value * 2 * math.pi) * 6.0;

        return SizedBox(
          width: 310,
          height: 200,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Phone mockup container (scaled down gracefully if needed)
              Transform.translate(
                offset: Offset(0, floatOffset * 0.4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    width: 240,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: AppColors.peachDark.withValues(alpha: 0.35),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.peachDark.withValues(alpha: 0.14),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Phone top notch / status
                        Container(
                          width: 44,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.cardBorder,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Card Item 1: Live Attendance
                        _buildUpdateRow(
                          icon: Icons.check_circle_rounded,
                          color: AppColors.success,
                          title: 'Amaya Checked In',
                          subtitle: '8:15 AM • Temp 36.6°C',
                        ),
                        const SizedBox(height: 6),
                        // Card Item 2: Nutritious Meal
                        _buildUpdateRow(
                          icon: Icons.restaurant_rounded,
                          color: AppColors.warning,
                          title: 'Morning Snack',
                          subtitle: 'Fresh Apple Slices & Milk 🥛',
                        ),
                        const SizedBox(height: 6),
                        // Card Item 3: Creative Art
                        _buildUpdateRow(
                          icon: Icons.palette_rounded,
                          color: AppColors.lavenderDark,
                          title: 'Finger Painting Play',
                          subtitle: 'Rainbow Colors 🎨',
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Floating parent badge (top left)
              Positioned(
                top: 8 + floatOffset,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.peachLight,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.accentPeach,
                      width: 1.5,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.cardShadow,
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Text('👩‍👧', style: TextStyle(fontSize: 22)),
                ),
              ),

              // Floating notification pill (bottom right)
              Positioned(
                bottom: 6 - floatOffset,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accentPeach,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.peachDark.withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.notifications_active_rounded,
                        size: 13,
                        color: AppColors.primaryText,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Live Update',
                        style: AuthTextStyles.formLabel(
                          fontSize: 11,
                          color: AppColors.primaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildUpdateRow({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.backgroundCream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryText,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 9.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Page 3 Illustration: Empower Teachers in managing classrooms & activities
class TeacherOnboardingIllustration extends StatelessWidget {
  final Animation<double> floatAnimation;

  const TeacherOnboardingIllustration({
    super.key,
    required this.floatAnimation,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: floatAnimation,
      builder: (context, child) {
        final floatOffset = math.sin(floatAnimation.value * 2 * math.pi) * 6.0;

        return SizedBox(
          width: 310,
          height: 200,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Teacher classroom clipboard card (scaled down gracefully if needed)
              Transform.translate(
                offset: Offset(0, floatOffset * 0.4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    width: 260,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: AppColors.secondaryMintGreen,
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.mintGreenDark.withValues(
                            alpha: 0.14,
                          ),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(5),
                              decoration: const BoxDecoration(
                                color: AppColors.mintGreenLight,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.assignment_turned_in_rounded,
                                size: 16,
                                color: AppColors.mintGreenDark,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Little Explorers',
                                    style: AuthTextStyles.formLabel(
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  const Text(
                                    'Daily Plan & Tasks',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryMintGreen.withValues(
                                  alpha: 0.5,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                '24 Enrolled',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.mintGreenDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _buildChecklistItem(
                          'Morning Roll Call',
                          '21 Present, 1 Late',
                          true,
                        ),
                        const SizedBox(height: 5),
                        _buildChecklistItem(
                          'Sensory Activity',
                          'Water & Color Splash',
                          true,
                        ),
                        const SizedBox(height: 5),
                        _buildChecklistItem(
                          'Observation Log',
                          'AI Feedback Prepared',
                          false,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Floating teacher avatar (top right)
              Positioned(
                top: 2 + floatOffset,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: AppColors.mintGreenLight,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.mintGreenDark.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.cardShadow,
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Text('👩‍🏫', style: TextStyle(fontSize: 22)),
                ),
              ),

              // Floating palette & crayons (bottom left)
              Positioned(
                bottom: 6 - floatOffset,
                left: 14,
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: const BoxDecoration(
                    color: AppColors.softYellow,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.edit_note_rounded,
                    size: 18,
                    color: AppColors.yellowDark,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildChecklistItem(String title, String subtitle, bool done) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.mintGreenLight.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            done
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 14,
            color: done ? AppColors.mintGreenDark : AppColors.textMuted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryText,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 9,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Page 4 Illustration: Grow Together with family, educators, and AI-powered insights
class CommunityOnboardingIllustration extends StatelessWidget {
  final Animation<double> floatAnimation;

  const CommunityOnboardingIllustration({
    super.key,
    required this.floatAnimation,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: floatAnimation,
      builder: (context, child) {
        final floatOffset = math.sin(floatAnimation.value * 2 * math.pi) * 6.0;

        return SizedBox(
          width: 310,
          height: 200,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Central partnership card (scaled down gracefully if needed)
              Transform.translate(
                offset: Offset(0, floatOffset * 0.4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    width: 270,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: AppColors.lavender, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.lavenderDark.withValues(alpha: 0.15),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Community Avatars Trio (wrapped in FittedBox to guarantee fit)
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildRoleTag(
                                'Parent',
                                '👨‍👩‍👧',
                                AppColors.skyBlueLight,
                                AppColors.skyBlueDark,
                              ),
                              const SizedBox(width: 6),
                              _buildRoleTag(
                                'Child',
                                '⭐',
                                AppColors.yellowLight,
                                AppColors.yellowDark,
                              ),
                              const SizedBox(width: 6),
                              _buildRoleTag(
                                'Teacher',
                                '👩‍🏫',
                                AppColors.mintGreenLight,
                                AppColors.mintGreenDark,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        // AI Growth Card
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AppColors.lavenderLight,
                                AppColors.skyBlueLight,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.lavender),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(5),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 15,
                                  color: AppColors.lavenderDark,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'AI Growth Insights'.tr(),
                                      style: AuthTextStyles.formLabel(
                                        fontSize: 11.5,
                                        color: AppColors.lavenderDark,
                                      ),
                                    ),
                                    const Text(
                                      'Personalized developmental tracking',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Floating golden celebration badge (top left)
              Positioned(
                top: 4 + floatOffset,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: AppColors.softYellow,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.celebration_rounded,
                    size: 18,
                    color: AppColors.yellowDark,
                  ),
                ),
              ),

              // Floating growth badge (bottom right)
              Positioned(
                bottom: 4 - floatOffset,
                right: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lavender,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.cardShadow,
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.trending_up_rounded,
                        size: 13,
                        color: AppColors.lavenderDark,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Growing Every Day',
                        style: AuthTextStyles.formLabel(
                          fontSize: 10.5,
                          color: AppColors.lavenderDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRoleTag(String role, String emoji, Color bg, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 4),
          Text(
            role,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
