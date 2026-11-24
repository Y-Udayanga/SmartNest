import 'dashboard_notification_button.dart';

import 'package:flutter/material.dart';

import '../localization/app_strings.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/appearance_controls.dart';
import '../theme/smart_nest_palette.dart';
import '../theme/auth_text_styles.dart';
import '../../l10n/app_localizations.dart';
import '../../features/auth/data/models/user_profile_model.dart';
import '../../features/auth/data/models/user_role.dart';
import '../../features/auth/data/repositories/mock_auth_repository.dart';
import '../../features/auth/presentation/screens/user_profile_screen.dart';
import '../../features/auth/presentation/widgets/logout_confirmation_dialog.dart';
import '../../features/auth/presentation/widgets/smartnest_brand_widget.dart';
import '../../features/auth/services/auth_session_controller.dart';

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
class SmartNestDashboardAppBar extends StatefulWidget
    implements PreferredSizeWidget {
  final Widget? leading;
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
  final Color? backgroundColor;
  final double elevation;
  final double height;

  const SmartNestDashboardAppBar({
    super.key,
    this.leading,
    required this.role,
    this.title = '',
    this.subtitle,
    this.user,
    this.showBranding = true,
    this.showProfile = true,
    this.showLogout = true,
    this.showNotification = true,
    this.unreadNotifications = 0,
    this.onNotificationTap,
    this.onProfileTap,
    this.onLogoutTap,
    this.confirmLogout = true,
    this.actions,
    this.profileButtonKey,
    this.logoutButtonKey,
    this.notificationButtonKey,
    this.backgroundColor,
    this.elevation = 0,
    this.height = kToolbarHeight,
  });

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  State<SmartNestDashboardAppBar> createState() =>
      _SmartNestDashboardAppBarState();
}

class _SmartNestDashboardAppBarState extends State<SmartNestDashboardAppBar> {
  @override
  void initState() {
    super.initState();
    AuthSessionController.instance.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    AuthSessionController.instance.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    if (mounted) setState(() {});
  }

  UserProfileModel _resolveUser() {
    if (widget.user != null) return widget.user!;
    final auth = AuthSessionController.instance;
    final current = auth.currentUser;
    if (current != null) return current;
    if (auth.isLiveSession) {
      return UserProfileModel(
        id: 'signed_out',
        fullName: 'Account',
        email: '',
        role: widget.role,
        avatarEmoji: '👤',
      );
    }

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

  Future<void> _handleLogout(BuildContext context) {
    if (widget.confirmLogout) {
      return LogoutFlow.confirmAndSignOut(context);
    }
    return LogoutFlow.signOut(context);
  }

  void _openProfile(BuildContext context) {
    final sessionRole =
        AuthSessionController.instance.currentUser?.role ?? widget.role;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => UserProfileScreen(initialRole: sessionRole),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = _resolveUser();
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompactScreen = screenWidth < 360;

    final resolvedTitle = widget.title.isNotEmpty
        ? widget.title
        : _defaultTitleForRole(widget.role);

    final resolvedSubtitle =
        widget.subtitle ?? '${user.fullName} • ${widget.role.label}';

    final palette = context.palette;
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    final hasLeading = widget.leading != null || canPop;
    final showBranding = widget.showBranding && !hasLeading;

    return AppBar(
      backgroundColor: widget.backgroundColor ?? palette.card,
      foregroundColor: palette.textPrimary,
      elevation: widget.elevation,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      leading: widget.leading ??
          (canPop
              ? IconButton(
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 20,
                    color: palette.textPrimary,
                  ),
                  onPressed: () => Navigator.maybePop(context),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                )
              : null),
      titleSpacing: hasLeading ? 0 : 16,
      shape: Border(
        bottom: BorderSide(
          color: palette.border,
          width: 1.0,
        ),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showBranding) ...[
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
                  resolvedTitle.tr(context),
                  style: AuthTextStyles.sectionTitle(
                    fontSize: isCompactScreen ? 15 : 16.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                if (resolvedSubtitle.isNotEmpty && !isCompactScreen)
                  Text(
                    resolvedSubtitle.tr(context),
                    style: AppTextStyles.caption(fontSize: 11),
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
          DashboardNotificationButton(
            key:
                widget.notificationButtonKey ??
                const Key('dashboard_notification_button'),
            unreadCounts:
                widget.onNotificationTap != null ||
                    widget.unreadNotifications > 0
                ? Stream.value(widget.unreadNotifications)
                : null,
            onOpen: widget.onNotificationTap,
          ),
        const ThemeModeButton(),
        if (widget.showProfile)
          Tooltip(
            message: l10n?.navProfile ?? 'My Profile',
            child: InkWell(
              key:
                  widget.profileButtonKey ??
                  const Key('dashboard_profile_button'),
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                if (widget.onProfileTap != null) {
                  widget.onProfileTap!();
                } else {
                  _openProfile(context);
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: palette.peachTint,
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
            tooltip: l10n?.signOut ?? 'Logout',
            padding: const EdgeInsets.symmetric(horizontal: 6),
            constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
            icon: Icon(
              Icons.logout_rounded,
              color: palette.textSecondary,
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
