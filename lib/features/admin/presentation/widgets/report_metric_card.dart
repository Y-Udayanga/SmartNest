import 'package:flutter/material.dart';
import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class ReportMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String? comparisonText;
  final bool isPositive;
  final double? progress;
  final Color accentColor;
  final IconData? icon;

  const ReportMetricCard({
    super.key,
    required this.title,
    required this.value,
    this.comparisonText,
    this.isPositive = true,
    this.progress,
    this.accentColor = AppColors.skyBlueDark,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.palette.border),
        boxShadow:  [
          BoxShadow(
            color: context.palette.shadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AdminTextStyles.dataLabel(fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (icon != null)
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: accentColor, size: 16),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AdminTextStyles.kpiValue(fontSize: 24),
          ),
          if (progress != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress!.clamp(0.0, 1.0),
                backgroundColor: context.palette.progressTrack,
                valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                minHeight: 6,
              ),
            ),
          ],
          if (comparisonText != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  isPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                  size: 15,
                  color: isPositive ? AppColors.mintGreenDark : AppColors.error,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    comparisonText!,
                    style: AdminTextStyles.caption(
                      color: isPositive ? AppColors.mintGreenDark : AppColors.error,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
