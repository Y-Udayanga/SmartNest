import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../../../data/models/child_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Warm pastel header with playful decorative elements (stars, books, nature),
/// child information, and child selector action.
class DevelopmentHeader extends StatelessWidget {
  final ChildModel child;
  final VoidCallback onSelectChild;
  final bool isEducatorView;
  final VoidCallback onToggleRoleView;

  const DevelopmentHeader({
    super.key,
    required this.child,
    required this.onSelectChild,
    required this.isEducatorView,
    required this.onToggleRoleView,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: SmartNestPalette.active.surfaceColors([
            Color(0xFFFFF5EB), // Soft warm peach
            Color(0xFFEAF5FF), // Soft sky blue
            Color(0xFFF3EBFF), // Soft lavender
          ]),
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0x10273449),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Playful background decorative elements (stars, books, nature)
          Positioned(
            top: 14,
            right: 18,
            child: _buildPlayfulDecor('⭐', 18, -0.2),
          ),
          Positioned(
            top: 48,
            right: 70,
            child: _buildPlayfulDecor('✨', 14, 0.3),
          ),
          Positioned(
            bottom: 24,
            left: 14,
            child: _buildPlayfulDecor('🌿', 20, -0.15),
          ),
          Positioned(
            bottom: 16,
            right: 32,
            child: _buildPlayfulDecor('🎨', 18, 0.25),
          ),

          // Header Content
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Title Bar & Role Toggle
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: context.palette.card.withValues(
                                  alpha: 0.9,
                                ),
                                shape: BoxShape.circle,
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x0C273449),
                                    blurRadius: 8,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.auto_stories_rounded,
                                size: 18,
                                color: SmartNestPalette.active.accentFor(
                                  AppColors.skyBlueDark,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'My Learning Journey',
                                    style: AppTextStyles.screenTitle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      color: context.palette.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    'Growth & Progress',
                                    style: AppTextStyles.caption(
                                      color: context.palette.textSecondary,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 11.5,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Role view pill (Parent vs Educator view filter)
                      InkWell(
                        onTap: onToggleRoleView,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isEducatorView
                                ? AppColors.lavenderDark
                                : AppColors.skyBlueDark,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x14000000),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isEducatorView
                                    ? Icons.school_rounded
                                    : Icons.family_restroom_rounded,
                                size: 13,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isEducatorView ? 'Teacher View' : 'Parent View',
                                style: AppTextStyles.badge(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Child Information Card with Switcher Action
                  InkWell(
                    onTap: onSelectChild,
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.palette.card.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: context.palette.border,
                          width: 1.2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0E273449),
                            blurRadius: 14,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          // Child Avatar with border ring
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: SmartNestPalette.active
                                        .surfaceColors([
                                          AppColors.primarySkyBlue,
                                          AppColors.lavender,
                                        ]),
                                  ),
                                ),
                                child: ChildAvatar(
                                  emoji: child.avatarEmoji,
                                  radius: 28,
                                ),
                              ),
                              Positioned(
                                bottom: -2,
                                right: -2,
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                    color: AppColors.secondaryMintGreen,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.favorite_rounded,
                                    size: 11,
                                    color: SmartNestPalette.active.accentFor(
                                      AppColors.mintGreenDark,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 14),

                          // Child Details
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        child.name,
                                        style: AppTextStyles.cardTitle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: context.palette.textPrimary,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: context.palette.peachTint,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AppColors.accentPeach,
                                          width: 0.8,
                                        ),
                                      ),
                                      child: Text(
                                        child.formattedAge,
                                        style: AppTextStyles.caption(
                                          color: SmartNestPalette.active
                                              .accentFor(AppColors.peachDark),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.meeting_room_outlined,
                                      size: 12,
                                      color: context.palette.textMuted,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        child.className.isNotEmpty
                                            ? child.className
                                            : 'Grade Nursery',
                                        style: AppTextStyles.caption(
                                          color: context.palette.textSecondary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 11,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (child.teacherName.trim().isNotEmpty) ...[
                                      const SizedBox(width: 6),
                                      Text(
                                        '•',
                                        style: TextStyle(
                                          color: context.palette.textMuted,
                                          fontSize: 10,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          child.teacherName,
                                          style: AppTextStyles.caption(
                                            color: context.palette.textSecondary,
                                            fontSize: 11,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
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
        ],
      ),
    );
  }

  Widget _buildPlayfulDecor(String symbol, double size, double rotation) {
    return Transform.rotate(
      angle: rotation,
      child: Text(
        symbol,
        style: TextStyle(
          fontSize: size,
          shadows: const [
            Shadow(
              color: Color(0x18000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
      ),
    );
  }
}
