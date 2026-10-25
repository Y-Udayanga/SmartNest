import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Supported mock user roles for SmartNest.
/// Strictly defines:
/// - parent ('parent')
/// - teacher ('teacher')
/// - admin ('admin')
enum UserRole {
  parent('parent', 'Parent', Icons.family_restroom_rounded),
  teacher('teacher', 'Teacher', Icons.school_rounded),
  admin('admin', 'Administrator', Icons.admin_panel_settings_rounded);

  final String id;
  final String label;
  final IconData icon;

  const UserRole(this.id, this.label, this.icon);

  /// Safe parser from string identifier
  static UserRole fromString(String? roleStr) {
    if (roleStr == null) return UserRole.parent;
    switch (roleStr.toLowerCase().trim()) {
      case 'teacher':
        return UserRole.teacher;
      case 'admin':
      case 'administrator':
        return UserRole.admin;
      case 'parent':
      default:
        return UserRole.parent;
    }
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
        return AppColors.skyBlueLight;
      case UserRole.teacher:
        return AppColors.mintGreenLight;
      case UserRole.admin:
        return AppColors.peachLight;
    }
  }
}
