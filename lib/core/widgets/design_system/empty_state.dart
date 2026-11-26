import 'package:flutter/material.dart';
import '../../localization/app_strings.dart';
import '../../theme/app_dark_tokens.dart';
import 'app_buttons.dart';

/// EmptyState: Unified empty placeholder for SmartNest.
/// Specifications:
/// - Icon in a soft circle
/// - Title (section typography, max 1 line)
/// - One-line hint (caption / secondary text, max 1 line)
/// - Optional button (AppPrimaryButton or AppSecondaryButton)
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String hint;
  final String? buttonText;
  final VoidCallback? onButtonPressed;
  final Widget? customAction;

  const EmptyState({
    super.key,
    required this.title,
    required this.hint,
    this.icon = Icons.inbox_outlined,
    this.buttonText,
    this.onButtonPressed,
    this.customAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s24,
          vertical: AppSpacing.s32,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColorsDark.surfaceElevated,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColorsDark.border,
                  width: 1.0,
                ),
              ),
              child: Icon(
                icon,
                size: 32,
                color: AppColorsDark.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            Text(
              title.tr(context),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.section(),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(
              hint.tr(context),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption(),
            ),
            if (customAction != null) ...[
              const SizedBox(height: AppSpacing.s20),
              customAction!,
            ] else if (buttonText != null && onButtonPressed != null) ...[
              const SizedBox(height: AppSpacing.s20),
              AppPrimaryButton(
                text: buttonText!,
                onPressed: onButtonPressed,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
