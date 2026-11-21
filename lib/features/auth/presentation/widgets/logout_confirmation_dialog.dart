import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/auth_exception.dart';
import '../../services/auth_session_controller.dart';
import '../../services/role_navigation_service.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Shared logout confirmation used by profile screens and dashboard headers.
class LogoutConfirmationDialog extends StatelessWidget {
  const LogoutConfirmationDialog({super.key});

  static Future<bool> show(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const LogoutConfirmationDialog(),
    );
    return confirmed == true;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AlertDialog(
      key: const Key('logout_confirmation_dialog'),
      backgroundColor: palette.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(
        children: [
          const Icon(Icons.logout_rounded, color: AppColors.error, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Log Out of SmartNest?'.tr(context),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
      content: Text(
        'Are you sure you want to log out of SmartNest?'.tr(context),
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 13.5,
          color: palette.textPrimary,
          height: 1.4,
        ),
      ),
      actions: [
        TextButton(
          key: const Key('cancel_logout_button'),
          style: TextButton.styleFrom(foregroundColor: palette.sky),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text('Cancel'.tr(context)),
        ),
        ElevatedButton(
          key: const Key('confirm_logout_button'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text('Logout'.tr(context)),
        ),
      ],
    );
  }
}

/// Confirms when requested, signs out, then replaces the stack with Login.
class LogoutFlow {
  static Future<void> confirmAndSignOut(BuildContext context) {
    return _signOut(context, confirm: true);
  }

  static Future<void> signOut(BuildContext context) {
    return _signOut(context, confirm: false);
  }

  static Future<void> _signOut(
    BuildContext context, {
    required bool confirm,
  }) async {
    final auth = AuthSessionController.instance;
    if (auth.isLogoutInProgress) return;

    if (confirm) {
      final accepted = await LogoutConfirmationDialog.show(context);
      if (!accepted || !context.mounted) return;
    }

    if (auth.isLogoutInProgress) return;

    try {
      await auth.logout();
    } on AuthException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          key: const Key('logout_error_message'),
          behavior: SnackBarBehavior.floating,
          content: Text(error.message),
        ),
      );
      return;
    }

    if (!context.mounted) return;
    RoleNavigationService.navigateToLogin(context);
  }
}
