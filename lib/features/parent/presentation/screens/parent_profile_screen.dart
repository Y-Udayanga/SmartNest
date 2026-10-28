import 'package:flutter/material.dart';

import '../../../auth/data/models/user_role.dart';
import '../../../auth/presentation/screens/user_profile_screen.dart';

/// Reusable Parent Profile Screen delegating to the unified SmartNest UserProfileScreen.
/// Shared across Parent, Teacher, and Admin user roles with role-specific information.
class ParentProfileScreen extends StatelessWidget {
  const ParentProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const UserProfileScreen(initialRole: UserRole.parent);
  }
}
