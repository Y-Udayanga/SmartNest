import 'package:flutter/material.dart';
import '../../localization/app_strings.dart';
import '../../theme/app_dark_tokens.dart';

/// StatusChip: Pill-shaped status indicator.
/// Specifications:
/// - Colored background at 15% opacity
/// - Colored text + icon (passes WCAG AA contrast)
/// - Fixed height 32
/// - Radius 999 (pill)
class StatusChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color color;
  final VoidCallback? onTap;

  const StatusChip({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.onTap,
  });

  /// Preset for Success (e.g. Present, Published, Completed)
  factory StatusChip.success({
    required String label,
    IconData icon = Icons.check_circle_outline_rounded,
    VoidCallback? onTap,
  }) =>
      StatusChip(
        label: label,
        color: AppColorsDark.success,
        icon: icon,
        onTap: onTap,
      );

  /// Preset for Warning (e.g. Late, Draft, Partial)
  factory StatusChip.warning({
    required String label,
    IconData icon = Icons.access_time_rounded,
    VoidCallback? onTap,
  }) =>
      StatusChip(
        label: label,
        color: AppColorsDark.warning,
        icon: icon,
        onTap: onTap,
      );

  /// Preset for Danger (e.g. Absent, No Join, Overdue)
  factory StatusChip.danger({
    required String label,
    IconData icon = Icons.cancel_outlined,
    VoidCallback? onTap,
  }) =>
      StatusChip(
        label: label,
        color: AppColorsDark.danger,
        icon: icon,
        onTap: onTap,
      );

  /// Preset for Info / Primary (e.g. Planned, In Progress)
  factory StatusChip.info({
    required String label,
    IconData icon = Icons.info_outline_rounded,
    VoidCallback? onTap,
  }) =>
      StatusChip(
        label: label,
        color: AppColorsDark.info,
        icon: icon,
        onTap: onTap,
      );

  /// Preset for Skip / Neutral
  factory StatusChip.neutral({
    required String label,
    IconData icon = Icons.remove_circle_outline_rounded,
    VoidCallback? onTap,
  }) =>
      StatusChip(
        label: label,
        color: AppColorsDark.textSecondary,
        icon: icon,
        onTap: onTap,
      );

  @override
  Widget build(BuildContext context) {
    Widget content = Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: AppRadius.pillRadius,
        border: Border.all(
          color: color.withValues(alpha: 0.35),
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label.tr(context),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap != null) {
      content = InkWell(
        onTap: onTap,
        borderRadius: AppRadius.pillRadius,
        child: content,
      );
    }

    return content;
  }
}
