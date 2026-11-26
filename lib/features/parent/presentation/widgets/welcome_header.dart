import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class WelcomeHeader extends StatefulWidget {
  final String childName;
  final String? guardianName;
  final String? avatarEmoji;
  final int unreadCount;
  final VoidCallback onNotificationTap;
  final VoidCallback onProfileTap;

  const WelcomeHeader({
    super.key,
    required this.childName,
    this.guardianName,
    this.avatarEmoji,
    this.unreadCount = 0,
    required this.onNotificationTap,
    required this.onProfileTap,
  });

  @override
  State<WelcomeHeader> createState() => _WelcomeHeaderState();
}

class _WelcomeHeaderState extends State<WelcomeHeader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dayName = DateFormat('EEEE').format(now).tr(context);
    final monthName = DateFormat('MMMM').format(now).tr(context);
    final formattedDate = '$dayName, $monthName ${now.day}';

    return Container(
      decoration: BoxDecoration(
        gradient: context.palette.isDark
            ? LinearGradient(
                colors: [context.palette.card, context.palette.background],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [Color(0xFFE3F2FD), Color(0xFFF1F8E9), Color(0xFFFFF9F2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: context.palette.isDark
              ? context.palette.border
              : AppColors.primarySkyBlue.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C273449),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            // Animated whimsical cloud and sun background illustrations
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return CustomPaint(
                    painter: _HeaderWhimsyPainter(
                      animationValue: _controller.value,
                    ),
                  );
                },
              ),
            ),

            // Header Content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top bar: Branding & Actions
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // SmartNest Brand pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: context.palette.card.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.primarySkyBlue.withValues(
                              alpha: 0.5,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('🪺', style: TextStyle(fontSize: 14)),
                            const SizedBox(width: 5),
                            Text(
                              'SmartNest'.tr(),
                              style: AppTextStyles.dashboardLabel(
                                color: AppColors.skyBlueDark,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Right Icons: Notification Bell & Profile Avatar
                      Row(
                        children: [
                          InkWell(
                            onTap: widget.onNotificationTap,
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: context.palette.card,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: context.palette.border),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x08273449),
                                    blurRadius: 6,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                   Icon(
                                    Icons.notifications_none_rounded,
                                    size: 22,
                                    color: context.palette.textPrimary,
                                  ),
                                  if (widget.unreadCount > 0)
                                    Positioned(
                                      top: -2,
                                      right: -2,
                                      child: Container(
                                        width: 8.5,
                                        height: 8.5,
                                        decoration: const BoxDecoration(
                                          color: AppColors.peachDark,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          InkWell(
                            onTap: widget.onProfileTap,
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.accentPeach,
                                    AppColors.softYellow,
                                  ],
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x10273449),
                                    blurRadius: 6,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  widget.avatarEmoji ?? '👩',
                                  style: const TextStyle(fontSize: 18),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Greeting & Date
                  Text(
                    'Good Morning, ${widget.guardianName != null && widget.guardianName!.trim().isNotEmpty ? widget.guardianName! : 'Parent'}! ☀️'.tr(context),
                    style: AppTextStyles.screenTitle(
                      color: context.palette.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                       Icon(
                        Icons.calendar_today_rounded,
                        size: 13,
                        color: context.palette.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        formattedDate,
                        style: AppTextStyles.dashboardLabel(
                          color: context.palette.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom painter for gentle preschool cloud, sun, and star background elements
class _HeaderWhimsyPainter extends CustomPainter {
  final double animationValue;

  _HeaderWhimsyPainter({required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    final sunPaint = Paint()
      ..color = const Color(0xFFFFE082).withValues(alpha: 0.28)
      ..style = PaintingStyle.fill;

    final cloudPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;

    // Gentle floating sun circle in top right
    final sunOffset = Offset(size.width - 35, 30 + (animationValue * 4));
    canvas.drawCircle(sunOffset, 32, sunPaint);

    // Cute stylized cloud puff 1 in top left
    final cloudOffset = Offset(30 + (animationValue * 6), 25);
    canvas.drawCircle(cloudOffset, 16, cloudPaint);
    canvas.drawCircle(cloudOffset + const Offset(14, -5), 18, cloudPaint);
    canvas.drawCircle(cloudOffset + const Offset(28, 2), 14, cloudPaint);

    // Cute floating leaf in bottom right
    final leafPaint = Paint()
      ..color = const Color(0xFFC8E6C9).withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    final leafCenter = Offset(
      size.width - 70,
      size.height - 20 - (animationValue * 5),
    );
    canvas.drawOval(
      Rect.fromCenter(center: leafCenter, width: 22, height: 12),
      leafPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _HeaderWhimsyPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}
