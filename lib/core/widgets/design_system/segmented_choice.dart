import 'package:flutter/material.dart';
import '../../localization/app_strings.dart';
import '../../theme/app_dark_tokens.dart';

/// Single option in a SegmentedChoice bar.
class SegmentedOption<T> {
  final Key? key;
  final T value;
  final String label;
  final IconData? icon;
  final Color? selectedColor;
  final Color? selectedTextColor;

  const SegmentedOption({
    this.key,
    required this.value,
    required this.label,
    this.icon,
    this.selectedColor,
    this.selectedTextColor,
  });
}

/// SegmentedChoice: Equal-width horizontal selector.
/// Specifications:
/// - Equal-width options (Expanded)
/// - Consistent height (44)
/// - Selected state: filled primary (#4C8DFF) or custom option.selectedColor
/// - Unselected state: surface / surfaceElevated with border
/// - Used for:
///   * Attendance: Present / Late / Absent
///   * Activities: Participated / Partial / No Join / Skip
///   * Lesson Plans: Draft / Planned
/// - Guaranteed no overflow on 360px screen with 1.3 text scale.
class SegmentedChoice<T> extends StatelessWidget {
  final List<SegmentedOption<T>> options;
  final T? selectedValue;
  final ValueChanged<T> onSelected;
  final double height;

  const SegmentedChoice({
    super.key,
    required this.options,
    required this.selectedValue,
    required this.onSelected,
    this.height = 44,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColorsDark.surface,
        borderRadius: AppRadius.inputRadius,
        border: Border.all(color: AppColorsDark.border, width: 1.0),
      ),
      padding: const EdgeInsets.all(3.0),
      child: Row(
        children: options.map((option) {
          final isSelected = option.value == selectedValue;
          final activeFillColor = option.selectedColor ?? AppColorsDark.primary;
          final activeTextColor = option.selectedTextColor ?? AppColorsDark.textPrimary;

          return Expanded(
            child: GestureDetector(
              key: option.key,
              onTap: () => onSelected(option.value),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeInOut,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? activeFillColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.input - 3),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: activeFillColor.withValues(alpha: 0.35),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (option.icon != null) ...[
                      Icon(
                        option.icon,
                        size: 14,
                        color: isSelected
                            ? activeTextColor
                            : AppColorsDark.textSecondary,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          option.label.tr(context),
                          maxLines: 1,
                          style: AppTypography.caption(
                            color: isSelected
                                ? activeTextColor
                                : AppColorsDark.textSecondary,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
