import 'package:flutter/material.dart';
import '../../theme/app_dark_tokens.dart';
import '../../theme/smart_nest_palette.dart';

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
    final palette = context.palette;
    final borderRadius = BorderRadius.circular(radius);

    Widget inner = Padding(
      padding: padding,
      child: child,
    );

    if (onTap != null) {
      inner = InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        splashColor: (palette.isDark ? AppColorsDark.primary : palette.sky)
            .withValues(alpha: 0.12),
        highlightColor: (palette.isDark ? AppColorsDark.primary : palette.sky)
            .withValues(alpha: 0.06),
        child: inner,
      );
    }

    Widget content = Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: palette.isDark
            ? AppElevation.cardShadow
            : const [
                BoxShadow(
                  color: Color(0x0C273449),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: color ?? palette.card,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: BorderSide(
            color: borderColor ?? palette.border,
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
