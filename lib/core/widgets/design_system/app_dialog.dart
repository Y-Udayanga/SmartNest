import 'package:flutter/material.dart';
import '../../localization/app_strings.dart';
import '../../theme/app_dark_tokens.dart';
import 'app_buttons.dart';

/// AppDialog: Standard modal dialog for forms and detail inspectors.
/// Specifications:
/// - Max width: 92% of screen width (max constraint 460)
/// - Radius: 28 (dialog radius token)
/// - Scrollable body content (SingleChildScrollView)
/// - Sticky footer with action buttons side-by-side: [Back] [Save Draft] [Publish]
/// - Never clips buttons or content; resilient on 360px width
class AppDialog extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget content;

  // Standard sticky footer buttons
  final String backButtonText;
  final VoidCallback? onBack;
  final String? draftButtonText;
  final VoidCallback? onSaveDraft;
  final String? publishButtonText;
  final VoidCallback? onPublish;
  final bool isPublishLoading;
  final bool isDraftLoading;

  // Custom actions override if different buttons are needed
  final List<Widget>? customActions;

  const AppDialog({
    super.key,
    required this.title,
    required this.content,
    this.subtitle,
    this.backButtonText = 'Back',
    this.onBack,
    this.draftButtonText,
    this.onSaveDraft,
    this.publishButtonText,
    this.onPublish,
    this.isPublishLoading = false,
    this.isDraftLoading = false,
    this.customActions,
  });

  /// Static helper to display this dialog centered with 92% screen max width.
  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool barrierDismissible = true,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: Colors.black.withValues(alpha: 0.70),
      builder: (ctx) => Center(
        child: builder(ctx),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final maxDialogWidth = (screenWidth * 0.92).clamp(300.0, 460.0);
    final maxDialogHeight = MediaQuery.of(context).size.height * 0.88;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: maxDialogWidth,
        constraints: BoxConstraints(maxHeight: maxDialogHeight),
        decoration: BoxDecoration(
          color: AppColorsDark.surface,
          borderRadius: AppRadius.dialogRadius,
          border: Border.all(color: AppColorsDark.border, width: 1.0),
          boxShadow: AppElevation.dialogShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            title.tr(context),
                            maxLines: 1,
                            style: AppTypography.title(height: 1.2),
                          ),
                        ),
                        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!.tr(context),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption(),
                          ),
                        ],
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: onBack ?? () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColorsDark.surfaceElevated,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColorsDark.border,
                          width: 0.8,
                        ),
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColorsDark.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: AppColorsDark.border),

            // Scrollable Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: content,
              ),
            ),

            // Sticky Footer with side-by-side buttons
            const Divider(height: 1, thickness: 1, color: AppColorsDark.border),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: AppColorsDark.surface,
              child: _buildFooterActions(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooterActions(BuildContext context) {
    if (customActions != null && customActions!.isNotEmpty) {
      return Row(
        children: customActions!
            .map((action) => Expanded(child: action))
            .toList(),
      );
    }

    final List<Widget> buttons = [];

    // [Back] button
    buttons.add(
      Expanded(
        child: AppTextButton(
          text: backButtonText,
          onPressed: onBack ?? () => Navigator.of(context).pop(),
        ),
      ),
    );

    // [Save Draft] button
    if (onSaveDraft != null || draftButtonText != null) {
      buttons.add(const SizedBox(width: AppSpacing.s8));
      buttons.add(
        Expanded(
          child: AppSecondaryButton(
            text: draftButtonText ?? 'Save Draft',
            isLoading: isDraftLoading,
            onPressed: onSaveDraft,
          ),
        ),
      );
    }

    // [Publish] button
    if (onPublish != null || publishButtonText != null) {
      buttons.add(const SizedBox(width: AppSpacing.s8));
      buttons.add(
        Expanded(
          child: AppPrimaryButton(
            text: publishButtonText ?? 'Publish',
            isLoading: isPublishLoading,
            onPressed: onPublish,
          ),
        ),
      );
    }

    return Row(children: buttons);
  }
}
