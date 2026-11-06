import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class AiBadge extends StatelessWidget {
  final String label;
  final bool showSparkle;

  const AiBadge({
    super.key,
    this.label = 'AI Simulated',
    this.showSparkle = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFEADBFF),
            Color(0xFFCCE4FF),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.lavenderDark.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showSparkle) ...[
            const Icon(
              Icons.auto_awesome,
              size: 13,
              color: AppColors.lavenderDark,
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: AppTextStyles.badge(
              color: AppColors.lavenderDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
