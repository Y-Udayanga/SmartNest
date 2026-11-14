import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/auth_text_styles.dart';
import '../../features/auth/data/models/user_profile_model.dart';
import '../../features/auth/data/models/user_role.dart';
import '../../features/auth/data/repositories/mock_auth_repository.dart';
import '../../features/auth/presentation/screens/user_profile_screen.dart';
import '../../features/auth/presentation/widgets/smartnest_brand_widget.dart';
import '../../features/auth/services/firebase_auth_service.dart';
import '../../features/auth/services/role_navigation_service.dart';

/// Unified, responsive dashboard header shared across Parent, Teacher, and Admin portals.
///
/// Implements Material 3 design specifications with:
/// - SmartNest branding nest emblem
/// - Current screen title and role/user subtitle
/// - Rounded user profile avatar
/// - Direct profile navigation to [UserProfileScreen]
/// - Active authentication logout with optional confirmation
/// - Optional notification action with unread badge counter
/// - Overflow-safe responsive layout suitable for compact screens (320px+)
class SmartNestDashboardAppBar extends StatefulWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final UserRole role;
  final UserProfileModel? user;
  final bool showBranding;
  final bool showProfile;
  final bool showLogout;
  final bool showNotification;
  final int unreadNotifications;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onProfileTap;
  final VoidCallback? onLogoutTap;
  final bool confirmLogout;
  final List<Widget>? actions;
  final Key? profileButtonKey;
  final Key? logoutButtonKey;
  final Key? notificationButtonKey;
  final Color backgroundColor;
  final double elevation;
  final double height;

  const SmartNestDashboardAppBar({
    super.key,
    required this.role,
    this.title = '',
    this.subtitle,
    this.user,
    this.showBranding = true,
    this.showProfile = true,
    this.showLogout = true,
    this.showNotification = false,
    this.unreadNotifications = 0,
    this.onNotificationTap,
    this.onProfileTap,
    this.onLogoutTap,
    this.confirmLogout = false,
    this.actions,
    this.profileButtonKey,
    this.logoutButtonKey,
    this.notificationButtonKey,
    this.backgroundColor = Colors.white,
    this.elevation = 0,
    this.height = kToolbarHeight,
  });

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  State<SmartNestDashboardAppBar> createState() => _SmartNestDashboardAppBarState();
}

class _SmartNestDashboardAppBarState extends State<SmartNestDashboardAppBar> {
  @override
  void initState() {
    super.initState();
    MockAuthRepository.instance.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    MockAuthRepository.instance.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    if (mounted) setState(() {});
  }

  UserProfileModel _resolveUser() {
    if (widget.user != null) return widget.user!;
    final current = MockAuthRepository.instance.currentUser;
    if (current != null) return current;

    switch (widget.role) {
      case UserRole.parent:
        return MockAuthRepository.demoParent;
      case UserRole.teacher:
        return MockAuthRepository.demoTeacher;
      case UserRole.admin:
        return MockAuthRepository.demoAdmin;
    }
  }

  String _defaultTitleForRole(UserRole role) {
    switch (role) {
      case UserRole.parent:
        return 'Parent Portal';
      case UserRole.teacher:
        return 'Teacher Portal';
      case UserRole.admin:
        return 'Admin Portal';
    }
  }

  Future<void> _handleLogout(BuildContext context) async {
    if (widget.confirmLogout) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          key: const Key('dashboard_logout_dialog'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Row(
            children: const [
              Icon(Icons.logout_rounded, color: AppColors.error, size: 22),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Log Out of SmartNest?',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: const Text(
            'Are you sure you want to end your current session? You will be returned to the Sign In screen.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13.5,
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
          actions: [
            TextButton(
              key: const Key('cancel_logout_button'),
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancel'),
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
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Log Out'),
            ),
          ],
        ),
      );

      if (confirm != true || !mounted) return;
    }

    await FirebaseAuthService.instance.logout();
    if (context.mounted) {
      RoleNavigationService.navigateToLogin(context);
    }
  }

  void _openProfile(BuildContext context, UserProfileModel user) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => UserProfileScreen(initialRole: widget.role),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _resolveUser();
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompactScreen = screenWidth < 360;

    final resolvedTitle = widget.title.isNotEmpty
        ? widget.title
        : _defaultTitleForRole(widget.role);

    final resolvedSubtitle = widget.subtitle ??
        '${user.fullName} • ${widget.role.label}';

    return AppBar(
      backgroundColor: widget.backgroundColor,
      elevation: widget.elevation,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      shape: const Border(
        bottom: BorderSide(
          color: AppColors.cardBorder,
          width: 1.0,
        ),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showBranding) ...[
            const SmartNestBrandWidget(
              compact: true,
              logoSize: 26,
              showText: false,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  resolvedTitle,
                  style: AuthTextStyles.sectionTitle(
                    fontSize: isCompactScreen ? 15 : 16.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                if (resolvedSubtitle.isNotEmpty && !isCompactScreen)
                  Text(
                    resolvedSubtitle,
                    style: AppTextStyles.caption(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        if (widget.actions != null) ...widget.actions!,
        if (widget.showNotification)
          IconButton(
            key: widget.notificationButtonKey ?? const Key('dashboard_notification_button'),
            tooltip: 'Notifications',
            padding: const EdgeInsets.symmetric(horizontal: 6),
            constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.primaryText,
                  size: 22,
                ),
                if (widget.unreadNotifications > 0)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      width: 8.5,
                      height: 8.5,
                      decoration: const BoxDecoration(
                        color: AppColors.peachDark,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: widget.onNotificationTap,
          ),
        if (widget.showProfile)
          Tooltip(
            message: 'My Profile',
            child: InkWell(
              key: widget.profileButtonKey ?? const Key('dashboard_profile_button'),
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                if (widget.onProfileTap != null) {
                  widget.onProfileTap!();
                } else {
                  _openProfile(context, user);
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.peachLight,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.accentPeach.withValues(alpha: 0.7),
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    user.avatarEmoji.isNotEmpty ? user.avatarEmoji : '👤',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ),
          ),
        if (widget.showLogout)
          IconButton(
            key: widget.logoutButtonKey ?? const Key('dashboard_logout_button'),
            tooltip: 'Logout',
            padding: const EdgeInsets.symmetric(horizontal: 6),
            constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
            icon: const Icon(
              Icons.logout_rounded,
              color: AppColors.textSecondary,
              size: 21,
            ),
            onPressed: () {
              if (widget.onLogoutTap != null) {
                widget.onLogoutTap!();
              } else {
                _handleLogout(context);
              }
            },
          ),
        const SizedBox(width: 8),
      ],
    );
  }
}
