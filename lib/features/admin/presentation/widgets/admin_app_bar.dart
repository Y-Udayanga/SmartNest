import 'package:flutter/material.dart';

import '../../../../core/widgets/smartnest_dashboard_app_bar.dart';
import '../../../auth/data/models/user_role.dart';

/// Administrator dashboard header delegating to the unified [SmartNestDashboardAppBar].
/// Preserves legacy admin automated test identifiers (`admin_profile_button`, `admin_logout_button`)
/// while applying consistent Material 3 styling, avatar presentation, and navigation.
class AdminAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onProfileTap;
  final VoidCallback? onLogoutTap;
  final bool confirmLogout;
  final List<Widget>? actions;

  const AdminAppBar({
    super.key,
    this.title = 'Admin Portal',
    this.subtitle,
    this.onProfileTap,
    this.onLogoutTap,
    this.confirmLogout = false,
    this.actions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return SmartNestDashboardAppBar(
      role: UserRole.admin,
      title: title,
      subtitle: subtitle,
      profileButtonKey: const Key('admin_profile_button'),
      logoutButtonKey: const Key('admin_logout_button'),
      onProfileTap: onProfileTap,
      onLogoutTap: onLogoutTap,
      confirmLogout: confirmLogout,
      actions: actions,
    );
  }
}

