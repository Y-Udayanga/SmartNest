import 'package:flutter/material.dart';
import '../localization/app_strings.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/smart_nest_palette.dart';

class AppEmptyState extends StatelessWidget {
  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AppEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.palette.skyTint,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primarySkyBlue.withValues(alpha: 0.4),
                ),
              ),
              child: Icon(icon, size: 40, color: AppColors.skyBlueDark),
            ),
            const SizedBox(height: 16),
            Text(title.tr(context), style: AppTextStyles.cardTitle(fontSize: 17), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              message.tr(context),
              style: AppTextStyles.caption(color: context.palette.textSecondary),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.skyBlueDark,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(actionLabel!.tr(context), style: AppTextStyles.button(fontSize: 14)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class AppLoadingIndicator extends StatelessWidget {
  final String? message;

  const AppLoadingIndicator({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.skyBlueDark),
              strokeWidth: 3,
            ),
            if (message != null) ...[
              const SizedBox(height: 14),
              Text(
                message!,
                style: AppTextStyles.caption(color: context.palette.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class AppErrorState extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onRetry;

  const AppErrorState({
    super.key,
    this.title = 'Something went wrong',
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: context.palette.peachTint,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.error_outline_rounded, size: 38, color: AppColors.peachDark),
            ),
            const SizedBox(height: 16),
            Text(title.tr(context), style: AppTextStyles.cardTitle(fontSize: 17), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              message.tr(context),
              style: AppTextStyles.caption(color: context.palette.textSecondary),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text('Try Again'.tr(context)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.skyBlueDark),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
