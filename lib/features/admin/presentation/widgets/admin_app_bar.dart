import 'package:flutter/material.dart';

import '../../../../core/widgets/smartnest_dashboard_app_bar.dart';
import '../../../auth/data/models/user_profile_model.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/presentation/widgets/logout_confirmation_dialog.dart';
import '../screens/admin_profile_screen.dart';
import 'admin_scope.dart';

/// Shared header that preserves the account owned by the admin route scope.
class AdminAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final bool showBackButton;
  final VoidCallback? onProfileTap;
  final VoidCallback? onLogoutTap;
  final bool confirmLogout;
  final List<Widget>? actions;

  const AdminAppBar({
    super.key,
    this.title = 'Admin Portal',
    this.subtitle,
    this.showBackButton = false,
    this.onProfileTap,
    this.onLogoutTap,
    this.confirmLogout = true,
    this.actions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final scope = AdminScope.maybeOf(context);
    Widget header() {
      final identity = scope?.account.identity;
      return SmartNestDashboardAppBar(
        role: UserRole.admin,
        title: title,
        subtitle: subtitle,
        showBranding: !showBackButton,
        leading: showBackButton
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : null,
        user: scope == null
            ? null
            : UserProfileModel(
                id: identity?.uid ?? '',
                fullName: identity?.fullName ?? 'Account',
                email: identity?.email ?? '',
                role: UserRole.admin,
                avatarEmoji: identity?.avatarEmoji ?? '👤',
              ),
        profileButtonKey: const Key('admin_profile_button'),
        logoutButtonKey: const Key('admin_logout_button'),
        onProfileTap:
            onProfileTap ??
            (scope == null
                ? null
                : () => AdminScope.push(context, const AdminProfileScreen())),
        onLogoutTap:
            onLogoutTap ??
            (scope == null
                ? null
                : () async {
                    if (confirmLogout &&
                        !await LogoutConfirmationDialog.show(context))
                      return;
                    if (context.mounted) await AdminScope.signOut(context);
                  }),
        confirmLogout: confirmLogout,
        actions: actions,
      );
    }

    return scope == null
        ? header()
        : ListenableBuilder(
            listenable: scope.account,
            builder: (_, _) => header(),
          );
  }
}
