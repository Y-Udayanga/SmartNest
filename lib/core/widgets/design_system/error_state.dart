import 'package:flutter/material.dart';
import '../../localization/app_strings.dart';
import '../../theme/app_dark_tokens.dart';
import 'app_buttons.dart';

/// ErrorState: Unified failure and error feedback state.
/// Specifications:
/// - Soft circle with warning/danger icon
/// - Message (clear body text, max 2 lines with ellipsis)
/// - Retry button (height 52, standard radius)
class ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final String retryText;
  final IconData icon;

  const ErrorState({
    super.key,
    required this.message,
    required this.onRetry,
    this.retryText = 'Retry',
    this.icon = Icons.error_outline_rounded,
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
                color: AppColorsDark.danger.withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColorsDark.danger.withValues(alpha: 0.35),
                  width: 1.0,
                ),
              ),
              child: Icon(
                icon,
                size: 32,
                color: AppColorsDark.danger,
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            Text(
              'Something went wrong'.tr(context),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.section(color: AppColorsDark.danger),
            ),
            const SizedBox(height: AppSpacing.s8),
            Text(
              message.tr(context),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.body(color: AppColorsDark.textSecondary),
            ),
            const SizedBox(height: AppSpacing.s20),
            AppSecondaryButton(
              text: retryText,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}
