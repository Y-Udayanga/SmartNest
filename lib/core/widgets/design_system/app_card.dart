import 'package:flutter/material.dart';
import '../../theme/app_dark_tokens.dart';

/// AppCard: The core container card for SmartNest.
/// Uses surface color (#131C2E), radius 20, padding 16,
/// with a 1px border (#26334F) and a soft shadow.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final double radius;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.s16),
    this.margin,
    this.onTap,
    this.color,
    this.borderColor,
    this.radius = AppRadius.card,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);

    Widget inner = Padding(
      padding: padding,
      child: child,
    );

    if (onTap != null) {
      inner = InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        splashColor: AppColorsDark.primary.withValues(alpha: 0.12),
        highlightColor: AppColorsDark.primary.withValues(alpha: 0.06),
        child: inner,
      );
    }

    Widget content = Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: AppElevation.cardShadow,
      ),
      child: Material(
        color: color ?? AppColorsDark.surface,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: BorderSide(
            color: borderColor ?? AppColorsDark.border,
            width: 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: inner,
      ),
    );

    if (margin != null) {
      content = Padding(padding: margin!, child: content);
    }

    return content;
  }
}
