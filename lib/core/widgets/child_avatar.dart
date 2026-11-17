import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/smart_nest_palette.dart';

class ChildAvatar extends StatelessWidget {
  final String emoji;
  final double radius;
  final bool isPresent;
  final VoidCallback? onTap;

  const ChildAvatar({
    super.key,
    required this.emoji,
    this.radius = 24,
    this.isPresent = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: radius * 2,
            height: radius * 2,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primarySkyBlue, AppColors.lavender],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              border: Border.all(color: context.palette.card, width: 2.2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A273449),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: Text(
                emoji,
                style: TextStyle(fontSize: radius * 0.95),
              ),
            ),
          ),
          if (isPresent)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: radius * 0.55,
                height: radius * 0.55,
                decoration: BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.8),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
