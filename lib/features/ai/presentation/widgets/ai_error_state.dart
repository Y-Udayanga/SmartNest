import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/smart_nest_palette.dart';
import '../../../../core/theme/app_text_styles.dart';

import '../../../../core/localization/app_strings.dart';
class AIErrorState extends StatelessWidget {
  final String message;
  final String title;
  final VoidCallback? onRetry;

  const AIErrorState({
    super.key,
    required this.message,
    this.title = 'Assistant paused',
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.surfaceFor(const Color(0xFFFFF1F1)),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: context.palette
              .accentFor(AppColors.error)
              .withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: context.palette.accentFor(AppColors.error),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.cardTitle(
                    fontSize: 16,
                    color: context.palette.accentFor(AppColors.error),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(message, style: AppTextStyles.body(fontSize: 14)),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('ai-retry-button'),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text('Try again'.tr()),
            ),
          ],
        ],
      ),
    );
  }
}
