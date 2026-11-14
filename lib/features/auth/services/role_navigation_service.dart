import 'package:flutter/material.dart';
import '../../../../core/config/dashboard_data_policy.dart';
import '../../../data/mock/mock_parent_data.dart';

import '../../parent/presentation/screens/parent_main_scaffold.dart';
import '../../teacher/presentation/screens/teacher_main_scaffold.dart';
import '../data/models/user_profile_model.dart';
import '../data/models/user_role.dart';
import '../presentation/screens/login_screen.dart';
import '../presentation/screens/pending_role_screen.dart';
import '../presentation/widgets/admin_placeholder_screen.dart';

/// Centralized role-based navigation service.
/// Resolves authenticated destinations and ensures clean stack replacement.
/// Strictly blocks access to protected screens if role verification is incomplete.
class RoleNavigationService {
  static final Map<String, Object?> _sessionState = {};
  static void rememberSessionValue(String key, Object? value) => _sessionState[key] = value;
  static Object? sessionValue(String key) => _sessionState[key];
  static void clearSessionNavigationState() {
    _sessionState.clear();
    if (DashboardDataPolicy.useFixtures) {
      final children = MockParentRepository.instance.children;
      if (children.isNotEmpty) MockParentRepository.instance.selectChild(children.first.id);
    }
  }
  /// Build destination widget based on user role and verification status.
  /// If [isVerified] is false, protected screens are completely BLOCKED and
  /// [PendingRoleScreen] is returned.
  static Widget getDestinationForRole(UserRole role, {bool isVerified = true}) {
    if (!isVerified) {
      return const PendingRoleScreen();
    }
    switch (role) {
      case UserRole.parent:
        return const ParentMainScaffold();
      case UserRole.teacher:
        return const TeacherMainScaffold();
      case UserRole.admin:
        return const AdminPlaceholderScreen();
    }
  }

  /// Build destination widget directly from a [UserProfileModel].
  static Widget getDestinationForUser(UserProfileModel? user) {
    if (user == null || !user.isRoleVerified) {
      return const PendingRoleScreen();
    }
    return getDestinationForRole(user.role, isVerified: true);
  }

  /// Navigate to role dashboard and replace stack.
  /// If [isVerified] is false, redirects to [PendingRoleScreen].
  static void navigateToRoleDashboard(
    BuildContext context,
    UserRole role, {
    bool isVerified = true,
  }) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => getDestinationForRole(role, isVerified: isVerified),
      ),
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

  /// Navigate directly to pending approval quarantine screen
  static void navigateToPendingApproval(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const PendingRoleScreen()),
      (route) => false,
    );
  }
}
