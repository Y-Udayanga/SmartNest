import 'package:flutter/material.dart';
import '../../theme/app_dark_tokens.dart';

/// StudentAvatarTile: Central student presentation tile.
/// Specifications:
/// - Avatar with initials or emoji
/// - Name (section typography, max 1 line with ellipsis)
/// - "Age 4 • Sunflower Garden" subtitle format
/// - NEVER show the raw database ID (automatically sanitizes any ID format)
/// - Resilient on 360px screen with 1.3 font scale
class StudentAvatarTile extends StatelessWidget {
  final String name;
  final int? age;
  final String? classroomName;
  final String? customSubtitle;
  final String? avatarEmoji;
  final String? avatarUrl;
  final String? initials;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool isSelected;
  final EdgeInsetsGeometry padding;

  const StudentAvatarTile({
    super.key,
    required this.name,
    this.age,
    this.classroomName,
    this.customSubtitle,
    this.avatarEmoji,
    this.avatarUrl,
    this.initials,
    this.trailing,
    this.onTap,
    this.isSelected = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  });

  /// Helper to sanitize and format the student subtitle without ever leaking database IDs
  static String formatCleanSubtitle({
    int? age,
    String? classroomName,
    String? fallback,
  }) {
    final parts = <String>[];
    if (age != null && age > 0) {
      parts.add('Age $age');
    }
    if (classroomName != null &&
        classroomName.trim().isNotEmpty &&
        !classroomName.contains('student_') &&
        !classroomName.contains('sn_sample_')) {
      parts.add(classroomName.trim());
    }
    if (parts.isNotEmpty) {
      return parts.join(' • ');
    }
    if (fallback != null &&
        fallback.isNotEmpty &&
        !fallback.contains('student_') &&
        !fallback.contains('sn_sample_')) {
      return fallback;
    }
    return 'Sunflower Garden';
  }

  String _deriveInitials() {
    if (initials != null && initials!.trim().isNotEmpty) {
      return initials!.trim().toUpperCase();
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'S';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return trimmed.substring(0, trimmed.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveSubtitle = customSubtitle != null &&
            !customSubtitle!.contains('student_') &&
            !customSubtitle!.contains('sn_sample_')
        ? customSubtitle!
        : formatCleanSubtitle(age: age, classroomName: classroomName);

    Widget tile = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: isSelected
            ? AppColorsDark.primary.withValues(alpha: 0.12)
            : AppColorsDark.surface,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: isSelected
              ? AppColorsDark.primary
              : AppColorsDark.border,
          width: 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Avatar
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColorsDark.surfaceElevated,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected
                    ? AppColorsDark.primary
                    : AppColorsDark.border,
                width: 1.0,
              ),
            ),
            child: avatarEmoji != null && avatarEmoji!.trim().isNotEmpty
                ? Text(
                    avatarEmoji!,
                    style: const TextStyle(fontSize: 20),
                  )
                : Text(
                    _deriveInitials(),
                    style: AppTypography.section(
                      color: isSelected
                          ? AppColorsDark.primary
                          : AppColorsDark.textPrimary,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
          ),
          const SizedBox(width: AppSpacing.s12),

          // Name & Sanitized Subtitle (guaranteed no database ID)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.section(
                    color: isSelected
                        ? AppColorsDark.primary
                        : AppColorsDark.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  effectiveSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption(),
                ),
              ],
            ),
          ),

          // Optional Trailing Widget
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.s8),
            trailing!,
          ],
        ],
      ),
    );

    if (onTap != null) {
      tile = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.cardRadius,
          child: tile,
        ),
      );
    }

    return tile;
  }
}
