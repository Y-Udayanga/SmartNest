import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class TeacherWelcomeHeader extends StatefulWidget {
  final String teacherName;
  final String? avatarEmoji;
  final int unreadCount;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onProfileTap;

  const TeacherWelcomeHeader({
    super.key,
    required this.teacherName,
    this.avatarEmoji,
    this.unreadCount = 0,
    required this.onNotificationTap,
    required this.onProfileTap,
  });

  @override
  State<TeacherWelcomeHeader> createState() => _TeacherWelcomeHeaderState();
}

class _TeacherWelcomeHeaderState extends State<TeacherWelcomeHeader>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate = DateFormat('EEEE, MMMM d, y').format(DateTime.now());

    return Container(
      decoration: BoxDecoration(
        gradient: context.palette.isDark
            ? LinearGradient(
                colors: [context.palette.card, context.palette.background],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [
                  Color(0xFFE8F4FD), // Soft sky blue
                  Color(0xFFEFF9F1), // Gentle mint
                  Color(0xFFFFF9F2), // Warm cream
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: context.palette.isDark
              ? context.palette.border
              : AppColors.primarySkyBlue.withValues(alpha: 0.4),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0E273449),
            blurRadius: 18,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            // Floating classroom motifs animated painter
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _animController,
                builder: (context, child) {
                  return CustomPaint(
                    painter: _ClassroomMotifPainter(
                      animValue: _animController.value,
                    ),
                  );
                },
              ),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Row: Brand & Action Icons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // SmartNest Brand badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5.5,
                        ),
                        decoration: BoxDecoration(
                          color: context.palette.card.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: context.palette.border,
                            width: 1,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x08273449),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: AppColors.primarySkyBlue,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.school_rounded,
                                size: 13,
                                color: AppColors.skyBlueDark,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              'SmartNest'.tr(),
                              style: TeacherTextStyles.sectionHeading(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: context.palette.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: context.palette.mintTint,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Teacher Hub'.tr(context),
                                style: TeacherTextStyles.caption(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: context.palette.mint,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Notification and Profile Avatar
                      Row(
                        children: [
                          // Notification bell with badge
                          if (widget.onNotificationTap != null)
                            InkWell(
                              onTap: widget.onNotificationTap,
                              borderRadius: BorderRadius.circular(22),
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: context.palette.card.withValues(alpha: 0.95),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: context.palette.border,
                                    width: 1,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x0A273449),
                                      blurRadius: 6,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                     Icon(
                                      Icons.notifications_outlined,
                                      color: context.palette.textPrimary,
                                      size: 22,
                                    ),
                                    if (widget.unreadCount > 0)
                                      Positioned(
                                        top: 8,
                                        right: 8,
                                        child: Container(
                                          padding: const EdgeInsets.all(3),
                                          decoration: const BoxDecoration(
                                            color: AppColors.error,
                                            shape: BoxShape.circle,
                                          ),
                                          constraints: const BoxConstraints(
                                            minWidth: 16,
                                            minHeight: 16,
                                          ),
                                          child: Center(
                                            child: Text(
                                              widget.unreadCount > 9
                                                  ? '9+'
                                                  : '${widget.unreadCount}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.bold,
                                                height: 1,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(width: 10),

                          // Teacher Profile Avatar
                          InkWell(
                            onTap: widget.onProfileTap,
                            borderRadius: BorderRadius.circular(22),
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.primarySkyBlue,
                                    AppColors.lavender,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x15273449),
                                    blurRadius: 8,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  widget.avatarEmoji ?? '👩‍🏫',
                                  style: const TextStyle(fontSize: 22),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Personalized Greeting
                  Text(
                    'Good Morning, ${widget.teacherName}!'.tr(context),
                    style: TeacherTextStyles.pageTitle(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                      color: context.palette.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 4),

                  // Current Date & Weather/Encouragement
                  Row(
                    children: [
                       Icon(
                        Icons.calendar_today_rounded,
                        size: 13,
                        color: context.palette.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          formattedDate,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TeacherTextStyles.caption(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: context.palette.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '🌤️ Ready for learning'.tr(context),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: context.palette.mint,
                          ),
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

class _ClassroomMotifPainter extends CustomPainter {
  final double animValue;

  _ClassroomMotifPainter({required this.animValue});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2B7EC9)
          .withValues(alpha: 0.05 + (animValue * 0.02))
      ..style = PaintingStyle.fill;

    // Gentle floating clouds / bubbles
    final bubbleOffset1 = Offset(
      size.width * 0.82,
      size.height * 0.25 + (math.sin(animValue * math.pi) * 6),
    );
    canvas.drawCircle(bubbleOffset1, 46, paint);

    final bubbleOffset2 = Offset(
      size.width * 0.94,
      size.height * 0.72 - (math.cos(animValue * math.pi) * 5),
    );
    canvas.drawCircle(bubbleOffset2, 34, paint);

    final yellowPaint = Paint()
      ..color = const Color(0xFFFFD59E).withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;
    final starOffset = Offset(
      size.width * 0.72,
      size.height * 0.76 + (math.sin(animValue * math.pi) * 4),
    );
    canvas.drawCircle(starOffset, 16, yellowPaint);
  }

  @override
  bool shouldRepaint(covariant _ClassroomMotifPainter oldDelegate) {
    return oldDelegate.animValue != animValue;
  }
}
