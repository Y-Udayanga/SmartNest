import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Attractive preschool and community illustration for the Role Selection Screen.
/// Depicts a playful nursery schoolhouse surrounded by community badges:
/// - Family & heart (Parent)
/// - Open book & pencil (Teacher)
/// - Shield & star (Administrator)
/// along with soft clouds, sparkles, and gentle pastel aura.
class RoleSelectionIllustration extends StatefulWidget {
  final double size;
  final bool enableContinuousAnimation;

  const RoleSelectionIllustration({
    super.key,
    this.size = 180,
    this.enableContinuousAnimation = true,
  });

  @override
  State<RoleSelectionIllustration> createState() =>
      _RoleSelectionIllustrationState();
}

class _RoleSelectionIllustrationState extends State<RoleSelectionIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );

    if (widget.enableContinuousAnimation) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(RoleSelectionIllustration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enableContinuousAnimation != oldWidget.enableContinuousAnimation) {
      if (widget.enableContinuousAnimation) {
        _controller.repeat(reverse: true);
      } else {
        _controller.stop();
        _controller.value = 0.0;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prefersReducedMotion = MediaQuery.of(context).disableAnimations;
    final animate = widget.enableContinuousAnimation && !prefersReducedMotion;

    return Semantics(
      label: 'SmartNest community illustration showing preschool schoolhouse, family, and educator symbols',
      child: AnimatedBuilder(
        animation: animate ? _controller : const AlwaysStoppedAnimation(0.0),
        builder: (context, child) {
          final animValue = animate ? _controller.value : 0.0;
          return CustomPaint(
            size: Size(widget.size, widget.size * 0.85),
            painter: _RoleSelectionIllustrationPainter(progress: animValue),
          );
        },
      ),
    );
  }
}

class _RoleSelectionIllustrationPainter extends CustomPainter {
  final double progress;

  _RoleSelectionIllustrationPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = math.min(size.width, size.height) / 2;

    // 1. Soft pastel background glow aura
    final auraPaint =
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppColors.skyBlueLight.withValues(alpha: 0.65),
              AppColors.mintGreenLight.withValues(alpha: 0.45),
              AppColors.peachLight.withValues(alpha: 0.20),
              Colors.transparent,
            ],
            stops: const [0.0, 0.45, 0.75, 1.0],
          ).createShader(
            Rect.fromCircle(center: center, radius: baseRadius * 1.08),
          );
    canvas.drawCircle(center, baseRadius * 1.05, auraPaint);

    // 2. Playful fluffy background clouds
    final cloudPaint =
        Paint()
          ..color = Colors.white.withValues(alpha: 0.82)
          ..style = PaintingStyle.fill;

    _drawCloud(canvas, cloudPaint, Offset(size.width * 0.20, size.height * 0.28), 16);
    _drawCloud(canvas, cloudPaint, Offset(size.width * 0.80, size.height * 0.25), 18);

    // 3. Central Preschool Schoolhouse
    final buildingWidth = size.width * 0.38;
    final buildingHeight = size.height * 0.42;
    final buildingLeft = center.dx - buildingWidth / 2;
    final buildingTop = center.dy - buildingHeight * 0.25;

    // Schoolhouse body
    final buildingRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(buildingLeft, buildingTop, buildingWidth, buildingHeight),
      const Radius.circular(14),
    );
    final buildingPaint =
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.fill;
    final buildingShadowPaint =
        Paint()
          ..color = AppColors.cardShadow.withValues(alpha: 0.08)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    canvas.drawRRect(buildingRect.shift(const Offset(0, 4)), buildingShadowPaint);
    canvas.drawRRect(buildingRect, buildingPaint);

    // Schoolhouse roof (sloped triangle with rounded cap)
    final roofHeight = buildingHeight * 0.44;
    final roofPath =
        Path()
          ..moveTo(buildingLeft - 8, buildingTop + 2)
          ..lineTo(center.dx, buildingTop - roofHeight)
          ..lineTo(buildingLeft + buildingWidth + 8, buildingTop + 2)
          ..close();

    final roofPaint =
        Paint()
          ..color = AppColors.primarySkyBlue
          ..style = PaintingStyle.fill;
    canvas.drawPath(roofPath, roofPaint);

    // Bell tower / flagpole at peak
    final flagPaint =
        Paint()
          ..color = AppColors.peachDark
          ..style = PaintingStyle.fill;
    final polePaint =
        Paint()
          ..color = AppColors.textMuted
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;

    final poleTop = buildingTop - roofHeight - 12;
    canvas.drawLine(Offset(center.dx, buildingTop - roofHeight), Offset(center.dx, poleTop), polePaint);

    // Little triangular fluttering flag
    final flagPath =
        Path()
          ..moveTo(center.dx, poleTop)
          ..lineTo(center.dx + 12 + math.sin(progress * math.pi * 2) * 2, poleTop + 4)
          ..lineTo(center.dx, poleTop + 8)
          ..close();
    canvas.drawPath(flagPath, flagPaint);

    // Arched doorway
    final doorWidth = buildingWidth * 0.36;
    final doorHeight = buildingHeight * 0.48;
    final doorLeft = center.dx - doorWidth / 2;
    final doorTop = buildingTop + buildingHeight - doorHeight;

    final doorPath =
        Path()
          ..moveTo(doorLeft, doorTop + doorHeight)
          ..lineTo(doorLeft, doorTop + doorWidth / 2)
          ..arcToPoint(
            Offset(doorLeft + doorWidth, doorTop + doorWidth / 2),
            radius: Radius.circular(doorWidth / 2),
            clockwise: true,
          )
          ..lineTo(doorLeft + doorWidth, doorTop + doorHeight)
          ..close();

    final doorPaint =
        Paint()
          ..color = AppColors.mintGreenLight
          ..style = PaintingStyle.fill;
    final doorBorder =
        Paint()
          ..color = AppColors.secondaryMintGreen
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke;

    canvas.drawPath(doorPath, doorPaint);
    canvas.drawPath(doorPath, doorBorder);

    // Little round clock above door
    final clockCenter = Offset(center.dx, buildingTop + buildingHeight * 0.24);
    final clockPaint =
        Paint()
          ..color = AppColors.skyBlueLight
          ..style = PaintingStyle.fill;
    final clockBorder =
        Paint()
          ..color = AppColors.skyBlueDark
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke;
    canvas.drawCircle(clockCenter, 9, clockPaint);
    canvas.drawCircle(clockCenter, 9, clockBorder);

    // Clock hands
    final handPaint =
        Paint()
          ..color = AppColors.skyBlueDark
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round;
    canvas.drawLine(clockCenter, clockCenter + const Offset(0, -5), handPaint);
    canvas.drawLine(clockCenter, clockCenter + const Offset(4, 0), handPaint);

    // 4. Floating Role Badges orbiting the schoolhouse
    // Left Badge: Family / Heart (Parent role)
    final floatOffsetLeft = math.sin(progress * math.pi * 2) * 4;
    final leftBadgeCenter = Offset(size.width * 0.16, size.height * 0.58 + floatOffsetLeft);
    _drawRoleBadge(
      canvas,
      center: leftBadgeCenter,
      radius: 20,
      bgColor: AppColors.skyBlueLight,
      borderColor: AppColors.skyBlueDark,
      iconType: _BadgeIconType.heart,
    );

    // Right Badge: Book / Classroom (Teacher role)
    final floatOffsetRight = -math.sin(progress * math.pi * 2) * 4;
    final rightBadgeCenter = Offset(size.width * 0.84, size.height * 0.58 + floatOffsetRight);
    _drawRoleBadge(
      canvas,
      center: rightBadgeCenter,
      radius: 20,
      bgColor: AppColors.mintGreenLight,
      borderColor: AppColors.mintGreenDark,
      iconType: _BadgeIconType.book,
    );

    // Top Center/Right: Shield / Star (Administrator role)
    final floatOffsetTop = math.cos(progress * math.pi * 2) * 3;
    final topBadgeCenter = Offset(size.width * 0.72, size.height * 0.18 + floatOffsetTop);
    _drawRoleBadge(
      canvas,
      center: topBadgeCenter,
      radius: 17,
      bgColor: AppColors.peachLight,
      borderColor: AppColors.peachDark,
      iconType: _BadgeIconType.shield,
    );

    // 5. Sparkle Stars
    _drawSparkle(canvas, Offset(size.width * 0.28, size.height * 0.18), 5.5, AppColors.peachDark);
    _drawSparkle(canvas, Offset(size.width * 0.88, size.height * 0.38), 4.5, AppColors.skyBlueDark);
    _drawSparkle(canvas, Offset(size.width * 0.12, size.height * 0.40), 4.0, AppColors.mintGreenDark);
  }

  void _drawCloud(Canvas canvas, Paint paint, Offset center, double radius) {
    canvas.drawCircle(center, radius, paint);
    canvas.drawCircle(center + Offset(-radius * 0.7, radius * 0.2), radius * 0.65, paint);
    canvas.drawCircle(center + Offset(radius * 0.7, radius * 0.2), radius * 0.65, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center + Offset(0, radius * 0.4), width: radius * 2.2, height: radius * 0.8),
        Radius.circular(radius * 0.4),
      ),
      paint,
    );
  }

  void _drawRoleBadge(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color bgColor,
    required Color borderColor,
    required _BadgeIconType iconType,
  }) {
    // Drop shadow
    final shadowPaint =
        Paint()
          ..color = borderColor.withValues(alpha: 0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawCircle(center + const Offset(0, 3), radius, shadowPaint);

    // Badge circle
    final bgPaint =
        Paint()
          ..color = bgColor
          ..style = PaintingStyle.fill;
    final borderPaint =
        Paint()
          ..color = borderColor
          ..strokeWidth = 2.0
          ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, radius, bgPaint);
    canvas.drawCircle(center, radius, borderPaint);

    // Icon detail
    final iconPaint =
        Paint()
          ..color = borderColor
          ..style = PaintingStyle.fill;

    switch (iconType) {
      case _BadgeIconType.heart:
        // Double-lobed heart
        final heartPath =
            Path()
              ..moveTo(center.dx, center.dy + radius * 0.45)
              ..cubicTo(
                center.dx - radius * 0.6,
                center.dy + radius * 0.1,
                center.dx - radius * 0.65,
                center.dy - radius * 0.45,
                center.dx,
                center.dy - radius * 0.15,
              )
              ..cubicTo(
                center.dx + radius * 0.65,
                center.dy - radius * 0.45,
                center.dx + radius * 0.6,
                center.dy + radius * 0.1,
                center.dx,
                center.dy + radius * 0.45,
              )
              ..close();
        canvas.drawPath(heartPath, iconPaint);
        break;

      case _BadgeIconType.book:
        // Open book wings
        final bookWidth = radius * 0.9;
        final bookHeight = radius * 0.65;
        final leftWing =
            RRect.fromRectAndRadius(
              Rect.fromLTWH(center.dx - bookWidth / 2, center.dy - bookHeight / 2, bookWidth * 0.46, bookHeight),
              const Radius.circular(2),
            );
        final rightWing =
            RRect.fromRectAndRadius(
              Rect.fromLTWH(center.dx + bookWidth * 0.04, center.dy - bookHeight / 2, bookWidth * 0.46, bookHeight),
              const Radius.circular(2),
            );
        canvas.drawRRect(leftWing, iconPaint);
        canvas.drawRRect(rightWing, iconPaint);
        break;

      case _BadgeIconType.shield:
        // Shield outline with star
        final shieldPath =
            Path()
              ..moveTo(center.dx - radius * 0.42, center.dy - radius * 0.4)
              ..lineTo(center.dx + radius * 0.42, center.dy - radius * 0.4)
              ..lineTo(center.dx + radius * 0.42, center.dy)
              ..cubicTo(
                center.dx + radius * 0.42,
                center.dy + radius * 0.45,
                center.dx,
                center.dy + radius * 0.55,
                center.dx,
                center.dy + radius * 0.55,
              )
              ..cubicTo(
                center.dx,
                center.dy + radius * 0.55,
                center.dx - radius * 0.42,
                center.dy + radius * 0.45,
                center.dx - radius * 0.42,
                center.dy,
              )
              ..close();
        canvas.drawPath(shieldPath, iconPaint);
        break;
    }
  }

  void _drawSparkle(Canvas canvas, Offset center, double size, Color color) {
    final paint =
        Paint()
          ..color = color.withValues(alpha: 0.8)
          ..style = PaintingStyle.fill;

    final path =
        Path()
          ..moveTo(center.dx, center.dy - size)
          ..quadraticBezierTo(center.dx, center.dy, center.dx + size, center.dy)
          ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + size)
          ..quadraticBezierTo(center.dx, center.dy, center.dx - size, center.dy)
          ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - size)
          ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _RoleSelectionIllustrationPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

enum _BadgeIconType { heart, book, shield }
