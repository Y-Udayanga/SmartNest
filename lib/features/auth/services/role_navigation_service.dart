import 'package:flutter/material.dart';

import '../../parent/presentation/screens/parent_main_scaffold.dart';
import '../../teacher/presentation/screens/teacher_main_scaffold.dart';
import '../data/models/user_role.dart';
import '../presentation/screens/login_placeholder_screen.dart';
import '../presentation/widgets/admin_placeholder_screen.dart';

/// Centralized role-based navigation service.
/// Resolves authenticated destinations and ensures clean stack replacement
/// to prevent returning back to unauthenticated or splash screens.
class RoleNavigationService {
  /// Build destination widget based on user role
  static Widget getDestinationForRole(UserRole role) {
    switch (role) {
      case UserRole.parent:
        return const ParentMainScaffold();
      case UserRole.teacher:
        return const TeacherMainScaffold();
      case UserRole.admin:
        return const AdminPlaceholderScreen();
    }
  }

  /// Navigate to role dashboard and replace stack
  static void navigateToRoleDashboard(BuildContext context, UserRole role) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => getDestinationForRole(role)),
      (route) => false,
    );
  }

  /// Logout and redirect to login screen
  static void navigateToLogin(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPlaceholderScreen()),
      (route) => false,
    );
  }
}
