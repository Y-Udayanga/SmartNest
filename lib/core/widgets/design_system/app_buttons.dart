import 'package:flutter/material.dart';
import '../../localization/app_strings.dart';
import '../../theme/app_dark_tokens.dart';

/// AppPrimaryButton: Filled primary button (#4C8DFF).
/// Specifications:
/// - Fixed height 52
/// - Radius 14
/// - Disabled state clearly visible (background #1B2F5C, text #5B6881)
/// - WCAG AA compliant text contrast
class AppPrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final Widget? icon;
  final bool isLoading;
  final double? width;

  const AppPrimaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null && !isLoading;

    return SizedBox(
      width: width,
      height: 52,
      child: AppButtonPressMotion(
        enabled: isEnabled,
        child: ElevatedButton(
        onPressed: isEnabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColorsDark.primary,
          disabledBackgroundColor: AppColorsDark.primaryContainer,
          foregroundColor: AppColorsDark.textPrimary,
          disabledForegroundColor: AppColorsDark.textDisabled,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.buttonRadius,
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: AppColorsDark.textPrimary,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    icon!,
                    const SizedBox(width: AppSpacing.s8),
                  ],
                  Flexible(
                    child: Text(
                      text.tr(context),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.section(
                        color: isEnabled
                            ? AppColorsDark.textPrimary
                            : AppColorsDark.textDisabled,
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

/// AppSecondaryButton: Elevated surface button with 1px border.
/// Specifications:
/// - Fixed height 52
/// - Radius 14
/// - Surface color #1A2540, 1px border #26334F
/// - Disabled state clearly visible
class AppSecondaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final Widget? icon;
  final bool isLoading;
  final double? width;

  const AppSecondaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null && !isLoading;

    return SizedBox(
      width: width,
      height: 52,
      child: AppButtonPressMotion(
        enabled: isEnabled,
        child: OutlinedButton(
        onPressed: isEnabled ? onPressed : null,
        style: OutlinedButton.styleFrom(
          backgroundColor: isEnabled
              ? AppColorsDark.surfaceElevated
              : AppColorsDark.surface,
          foregroundColor: AppColorsDark.textPrimary,
          disabledForegroundColor: AppColorsDark.textDisabled,
          side: BorderSide(
            color: isEnabled
                ? AppColorsDark.border
                : AppColorsDark.border.withValues(alpha: 0.4),
            width: 1.0,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.buttonRadius,
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: AppColorsDark.textSecondary,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    icon!,
                    const SizedBox(width: AppSpacing.s8),
                  ],
                  Flexible(
                    child: Text(
                      text.tr(context),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.section(
                        color: isEnabled
                            ? AppColorsDark.textPrimary
                            : AppColorsDark.textDisabled,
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

/// AppTextButton: Low-emphasis flat button.
/// Specifications:
/// - Fixed height 52
/// - Radius 14
/// - Transparent background, colored or muted text
class AppTextButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final Widget? icon;
  final Color? textColor;
  final double? width;

  const AppTextButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.textColor,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null;

    return SizedBox(
      width: width,
      height: 52,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: textColor ?? AppColorsDark.textSecondary,
          disabledForegroundColor: AppColorsDark.textDisabled,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.buttonRadius,
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              icon!,
              const SizedBox(width: AppSpacing.s8),
            ],
            Flexible(
              child: Text(
                text.tr(context),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.section(
                  color: isEnabled
                      ? (textColor ?? AppColorsDark.textSecondary)
                      : AppColorsDark.textDisabled,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Subtle 100ms scale-down motion on press for tactile feedback.
class AppButtonPressMotion extends StatefulWidget {
  final Widget child;
  final bool enabled;

  const AppButtonPressMotion({
    super.key,
    required this.child,
    this.enabled = true,
  });

  @override
  State<AppButtonPressMotion> createState() => _AppButtonPressMotionState();
}

class _AppButtonPressMotionState extends State<AppButtonPressMotion> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOutQuad,
        child: widget.child,
      ),
    );
  }
}

