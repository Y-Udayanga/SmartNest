import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Supported user roles for SmartNest.
/// Strictly defines:
/// - parent ('parent')
/// - teacher ('teacher')
/// - admin ('admin')
///
/// NOTE: Missing, malformed, or unverified roles must NEVER default to [UserRole.parent].
/// Unverified sessions must be assigned pending status to block protected screens.
enum UserRole {
  parent('parent', 'Parent', Icons.family_restroom_rounded),
  teacher('teacher', 'Teacher', Icons.school_rounded),
  admin('admin', 'Administrator', Icons.admin_panel_settings_rounded);

  final String id;
  final String label;
  final IconData icon;

  const UserRole(this.id, this.label, this.icon);

  /// Safe parser from string identifier.
  /// Returns null if [roleStr] is null, empty, or unverified/malformed.
  /// Strictly does NOT default to [UserRole.parent].
  static UserRole? tryParse(String? roleStr) {
    if (roleStr == null) return null;
    switch (roleStr.toLowerCase().trim()) {
      case 'parent':
        return UserRole.parent;
      case 'teacher':
        return UserRole.teacher;
      case 'admin':
      case 'administrator':
        return UserRole.admin;
      default:
        return null;
    }
  }

  /// Whether the string represents a valid, recognized user role.
  static bool isValid(String? roleStr) => tryParse(roleStr) != null;

  /// Safe parser with optional explicit fallback.
  /// If [roleStr] is null, malformed or unverified and no fallback is given, returns null.
  static UserRole? fromString(String? roleStr, {UserRole? fallback}) {
    return tryParse(roleStr) ?? fallback;
  }

  Color get badgeColor {
    switch (this) {
      case UserRole.parent:
        return AppColors.skyBlueDark;
      case UserRole.teacher:
        return AppColors.mintGreenDark;
      case UserRole.admin:
        return AppColors.peachDark;
    }
  }

  Color get badgeBackground {
    switch (this) {
      case UserRole.parent:
        return SmartNestPalette.active.skyTint;
      case UserRole.teacher:
        return SmartNestPalette.active.mintTint;
      case UserRole.admin:
        return SmartNestPalette.active.peachTint;
    }
  }
}
