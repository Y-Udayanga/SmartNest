import 'package:flutter/material.dart';
import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/smart_nest_palette.dart';

enum StatusChipType {
  active,
  pending,
  inactive,
  paid,
  partiallyPaid,
  overdue,
  custom,
}

class StatusChip extends StatelessWidget {
  final String label;
  final StatusChipType type;
  final Color? customBgColor;
  final Color? customTextColor;
  final IconData? icon;

  const StatusChip({
    super.key,
    required this.label,
    this.type = StatusChipType.active,
    this.customBgColor,
    this.customTextColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;

    switch (type) {
      case StatusChipType.active:
      case StatusChipType.paid:
        bg = context.palette.mintTint;
        fg = AppColors.mintGreenDark;
        break;
      case StatusChipType.pending:
      case StatusChipType.partiallyPaid:
        bg = context.palette.yellowTint;
        fg = AppColors.yellowDark;
        break;
      case StatusChipType.overdue:
        bg = const Color(0xFFFFECEB);
        fg = AppColors.error;
        break;
      case StatusChipType.inactive:
        bg = const Color(0xFFF0F3F7);
        fg = context.palette.textSecondary;
        break;
      case StatusChipType.custom:
        bg = customBgColor ?? context.palette.skyTint;
        fg = customTextColor ?? AppColors.skyBlueDark;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: fg.withValues(alpha: 0.25), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AdminTextStyles.badge(color: fg),
          ),
        ],
      ),
    );
  }
}
