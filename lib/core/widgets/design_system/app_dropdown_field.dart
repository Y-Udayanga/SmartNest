import 'package:flutter/material.dart';
import '../../localization/app_strings.dart';
import '../../theme/app_dark_tokens.dart';

/// AppDropdownField: Standard dropdown input.
/// Specifications:
/// - Same height / style as AppTextField (min height 56, radius 14, 1px border)
/// - Full width
/// - 12px gap above and below (via vertical margin)
/// - Dark dropdown menu popup with WCAG AA compliance
class AppDropdownField<T> extends StatelessWidget {
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? label;
  final String? hintText;
  final Widget? prefixIcon;
  final bool enabled;
  final String? errorText;
  final EdgeInsetsGeometry? margin;

  const AppDropdownField({
    super.key,
    required this.items,
    required this.onChanged,
    this.value,
    this.label,
    this.hintText,
    this.prefixIcon,
    this.enabled = true,
    this.errorText,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null && errorText!.isNotEmpty;

    return Padding(
      padding: margin ?? const EdgeInsets.symmetric(vertical: AppSpacing.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label != null) ...[
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 6),
              child: Text(
                label!.tr(context),
                style: AppTypography.caption(
                  color: hasError
                      ? AppColorsDark.danger
                      : AppColorsDark.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 56),
            decoration: BoxDecoration(
              color: enabled
                  ? AppColorsDark.surface
                  : AppColorsDark.surfaceElevated,
              borderRadius: AppRadius.inputRadius,
              border: Border.all(
                color: hasError
                    ? AppColorsDark.danger
                    : AppColorsDark.border,
                width: 1.0,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            child: DropdownButtonHideUnderline(
              child: DropdownButton<T>(
                value: value,
                items: items,
                onChanged: enabled ? onChanged : null,
                isExpanded: true,
                dropdownColor: AppColorsDark.surfaceElevated,
                borderRadius: AppRadius.inputRadius,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColorsDark.textSecondary,
                ),
                hint: hintText != null
                    ? Text(
                        hintText!.tr(context),
                        style: AppTypography.body(
                          color: AppColorsDark.textDisabled,
                        ),
                      )
                    : null,
                style: AppTypography.body(
                  color: enabled
                      ? AppColorsDark.textPrimary
                      : AppColorsDark.textDisabled,
                ),
              ),
            ),
          ),
          if (hasError) ...[
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 6),
              child: Text(
                errorText!.tr(context),
                style: AppTypography.caption(
                  color: AppColorsDark.danger,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
