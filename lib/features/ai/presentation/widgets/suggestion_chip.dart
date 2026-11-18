import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class SuggestionChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final Color accent;
  final IconData? icon;

  const SuggestionChip({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.accent = AppColors.lavenderDark,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final selectedColor = palette.accentFor(accent);
    return Material(
      color: selected ? selectedColor.withValues(alpha: 0.14) : palette.card,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected
                  ? selectedColor
                  : palette.isDark
                  ? palette.border
                  : AppColors.lavender.withValues(alpha: 0.9),
            ),
          ),
          child: icon == null
              ? Text(
                  label,
                  style: AppTextStyles.dashboardLabel(
                    color: selected
                        ? selectedColor
                        : context.palette.textPrimary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    fontSize: 13,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 18,
                      color: selected
                          ? selectedColor
                          : context.palette.textPrimary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        style: AppTextStyles.dashboardLabel(
                          color: selected
                              ? selectedColor
                              : context.palette.textPrimary,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
