import 'package:flutter/material.dart';
import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/data/repositories/mock_auth_repository.dart';
import '../../../auth/presentation/screens/user_profile_screen.dart';
import '../../../auth/presentation/widgets/smartnest_brand_widget.dart';
import '../../../auth/services/role_navigation_service.dart';

class AdminAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool showBackButton;
  final List<Widget>? actions;

  const AdminAppBar({
    super.key,
    required this.title,
    this.showBackButton = false,
    this.actions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: showBackButton
          ? IconButton(
              icon: const Icon(Icons.arrow_back_rounded, color: AppColors.primaryText),
              onPressed: () => Navigator.of(context).maybePop(),
            )
          : null,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!showBackButton) ...[
            const SmartNestBrandWidget(
              compact: true,
              logoSize: 26,
              showText: false,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              title,
              style: AdminTextStyles.screenTitle(fontSize: 18),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      actions: [
        ...?actions,
        IconButton(
          key: const Key('admin_profile_button'),
          icon: const Icon(
            Icons.person_outline_rounded,
            color: AppColors.peachDark,
          ),
          tooltip: 'Admin Profile',
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const UserProfileScreen(initialRole: UserRole.admin),
              ),
            );
          },
        ),
        IconButton(
          key: const Key('admin_logout_button'),
          icon: const Icon(
            Icons.logout_rounded,
            color: AppColors.textSecondary,
          ),
          tooltip: 'Logout',
          onPressed: () async {
            await MockAuthRepository.instance.logout();
            if (context.mounted) {
              RoleNavigationService.navigateToLogin(context);
            }
          },
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          color: AppColors.cardBorder,
          height: 1,
        ),
      ),
    );
  }
}
