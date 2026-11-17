import 'package:flutter/material.dart';
import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class EmptyStateWidget extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateWidget({
    super.key,
    required this.title,
    required this.description,
    this.icon = Icons.search_off_rounded,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: context.palette.skyTint,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primarySkyBlue.withValues(alpha: 0.5),
                  width: 2,
                ),
              ),
              child: Icon(icon, size: 36, color: AppColors.skyBlueDark),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AdminTextStyles.cardTitle(fontSize: 17),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: AdminTextStyles.caption(
                color: context.palette.textSecondary,
                fontSize: 13.5,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primarySkyBlue,
                  foregroundColor: context.palette.textPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                ),
                onPressed: onAction,
                icon: const Icon(Icons.add, size: 18),
                label: Text(
                  actionLabel!,
                  style: AdminTextStyles.button(
                    color: context.palette.textPrimary,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class LoadingStateWidget extends StatelessWidget {
  final String message;

  const LoadingStateWidget({
    super.key,
    this.message = 'Loading records...',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.skyBlueDark),
              strokeWidth: 3,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: AdminTextStyles.caption(
                color: context.palette.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
