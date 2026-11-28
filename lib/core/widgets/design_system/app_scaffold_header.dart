import 'package:flutter/material.dart';
import '../../localization/app_strings.dart';
import '../../theme/app_dark_tokens.dart';
import '../../theme/smart_nest_palette.dart';

/// AppScaffoldHeader: Standard header for all screens.
/// Features:
/// - Back button (optional / conditional, pops Navigator by default)
/// - Title (never truncates, shrinks via FittedBox, strictly 1 line)
/// - Optional subtitle (styled with caption typography)
/// - Optional actions (Row of buttons / chips)
/// - Immune to overflows on 360px width and 1.3 font scale.
class AppScaffoldHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool showBackButton;
  final VoidCallback? onBack;
  final List<Widget>? actions;
  final Widget? leading;
  final EdgeInsetsGeometry padding;

  const AppScaffoldHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showBackButton = true,
    this.onBack,
    this.actions,
    this.leading,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.screenHorizontal,
      vertical: AppSpacing.s12,
    ),
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final canPop = Navigator.canPop(context);
    final hasBack = showBackButton && (canPop || onBack != null);

    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: AppSpacing.s12),
          ] else if (hasBack) ...[
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.card,
                borderRadius: AppRadius.inputRadius,
                border: Border.all(color: palette.border, width: 1.0),
              ),
              child: BackButton(
                color: palette.textPrimary,
                onPressed: onBack ?? () => Navigator.maybePop(context),
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
          ],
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
                    style: AppTypography.title(color: palette.textPrimary),
                  ),
                ),
                if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!.tr(context),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption(color: palette.textSecondary),
                  ),
                ],
              ],
            ),
          ),
          if (actions != null && actions!.isNotEmpty) ...[
            const SizedBox(width: AppSpacing.s8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: actions!,
            ),
          ],
        ],
      ),
    );
  }
}
