import 'package:flutter/material.dart';

import '../../../data/mock/mock_parent_data.dart';
import '../../admin/presentation/screens/admin_main_scaffold.dart';
import '../../parent/presentation/screens/parent_main_scaffold.dart';
import '../../teacher/presentation/screens/teacher_main_scaffold.dart';
import '../data/models/user_role.dart';
import '../presentation/screens/login_screen.dart';

/// Centralized role-based navigation service.
/// Resolves authenticated destinations and ensures clean stack replacement
/// to prevent returning back to unauthenticated or splash screens.
class RoleNavigationService {
  static final Map<String, Object?> _sessionState = <String, Object?>{};

  /// Session-only navigation values cleared on logout.
  static void rememberSessionValue(String key, Object? value) {
    _sessionState[key] = value;
  }

  static Object? sessionValue(String key) => _sessionState[key];

  /// Drops in-memory navigation context so the next sign-in starts clean.
  static void clearSessionNavigationState() {
    _sessionState.clear();
    final children = MockParentRepository.instance.children;
    if (children.isNotEmpty) {
      MockParentRepository.instance.selectChild(children.first.id);
    }
  }

  /// Build destination widget based on the authenticated profile role.
  static Widget getDestinationForRole(UserRole role) {
    switch (role) {
      case UserRole.parent:
        return const ParentMainScaffold();
      case UserRole.teacher:
        return const TeacherMainScaffold();
      case UserRole.admin:
        return const AdminMainScaffold();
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
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }
}
