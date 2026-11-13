import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';
import '../../data/models/user_profile_model.dart';
import '../../data/models/user_role.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../../services/role_navigation_service.dart';
import '../widgets/smartnest_brand_widget.dart';
import 'edit_profile_screen.dart';
import 'role_selection_screen.dart';

/// Comprehensive, accessible, and unified User Profile Screen for SmartNest.
/// Reusable across Parent, Teacher, and Administrator roles with:
/// - Rich pastel gradient header and decorative illustrations
/// - Role-specific information cards (Linked children, Assigned classroom, Nursery administration)
/// - Personal account info, preferences toggles, and security attributes
/// - Direct navigation to Edit Profile
/// - Safe authenticated role explorer navigation
/// - Mock Logout with confirmation dialog and stack replacement.
class UserProfileScreen extends StatefulWidget {
  final UserRole? initialRole;
  final AuthRepository? authRepository;

  const UserProfileScreen({super.key, this.initialRole, this.authRepository});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  AuthRepository get _repo =>
      widget.authRepository ?? AuthRepositoryProvider.instance;

  @override
  void initState() {
    super.initState();
    _repo.addListener(_onAuthRepoChanged);
  }

  @override
  void dispose() {
    _repo.removeListener(_onAuthRepoChanged);
    super.dispose();
  }

  void _onAuthRepoChanged() {
    if (mounted) setState(() {});
  }

  UserProfileModel _resolveUser() {
    final current = _repo.currentUser;
    if (current != null) return current;

    // Fallback based on optional initialRole parameter
    if (widget.initialRole != null) {
      switch (widget.initialRole!) {
        case UserRole.parent:
          return MockAuthRepository.demoParent;
        case UserRole.teacher:
          return MockAuthRepository.demoTeacher;
        case UserRole.admin:
          return MockAuthRepository.demoAdmin;
      }
    }

    return MockAuthRepository.demoParent;
  }

  Future<void> _openEditProfile(UserProfileModel user) async {
    final updated = await Navigator.of(context).push<UserProfileModel>(
      MaterialPageRoute(
        builder: (_) =>
            EditProfileScreen(initialProfile: user, authRepository: _repo),
      ),
    );

    if (updated != null && mounted) {
      setState(() {});
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        key: const Key('logout_confirmation_dialog'),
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
          'Are you sure you want to end your current mock session? You will be returned to the Sign In screen.',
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

    if (confirm == true && mounted) {
      await _repo.logout();
      if (!mounted) return;
      RoleNavigationService.navigateToLogin(context);
    }
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: const [
            SmartNestBrandWidget(compact: true, logoSize: 24, showText: false),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'About SmartNest',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'SmartNest Early Learning Platform',
              style: TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Version 1.0.0 (AI Powered Prototype)',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: 12),
            Text(
              'This application operates purely in demonstration mode with non-production mock accounts and in-memory session states. No real-world emails or external credentials are altered.',
              style: TextStyle(fontFamily: 'Inter', fontSize: 12, height: 1.35),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.skyBlueDark,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _resolveUser();

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Profile Header
              _buildProfileHeader(user),
              const SizedBox(height: 16),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 2. Role-Specific Information Card
                    _buildRoleSpecificCard(user),
                    const SizedBox(height: 16),

                    // 3. Personal Information Card
                    _buildPersonalInfoCard(user),
                    const SizedBox(height: 16),

                    // 4. Nursery Information Card
                    _buildNurseryInfoCard(user),
                    const SizedBox(height: 16),

                    // 5. Preferences Card
                    _buildPreferencesCard(user),
                    const SizedBox(height: 16),

                    // 6. Account Actions Card
                    _buildAccountActionsCard(user),
                    const SizedBox(height: 24),

                    // Footer branding
                    Center(
                      child: Text(
                        'SmartNest Early Learning • v1.0.0',
                        style: AuthTextStyles.description(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader(UserProfileModel user) {
    final canPop = Navigator.canPop(context);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            user.role.badgeBackground.withValues(alpha: 0.65),
            AppColors.backgroundCream,
          ],
          stops: const [0.0, 1.0],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        children: [
          // Top Nav Row with Back and Brand
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (canPop)
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.cardShadow.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: IconButton(
                    key: const Key('profile_back_button'),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                    ),
                    color: AppColors.primaryText,
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                )
              else
                const SizedBox(width: 40),
              const SmartNestBrandWidget(
                compact: true,
                logoSize: 26,
                showText: false,
              ),
              IconButton(
                key: const Key('profile_edit_icon_button'),
                icon: const Icon(Icons.edit_outlined, size: 20),
                color: user.role.badgeColor,
                tooltip: 'Edit Profile',
                onPressed: () => _openEditProfile(user),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Large Avatar with Cute Halo & Role Badge
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: user.role.badgeColor, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: user.role.badgeColor.withValues(alpha: 0.2),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    user.avatarEmoji,
                    style: const TextStyle(fontSize: 44),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 2,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: user.role.badgeColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Icon(user.role.icon, size: 14, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // User Full Name
          Text(
            user.fullName,
            textAlign: TextAlign.center,
            style: AuthTextStyles.screenHeading(fontSize: 22),
          ),
          const SizedBox(height: 4),

          // Email Address
          Text(
            user.email,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),

          // Assigned Role Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: user.role.badgeBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: user.role.badgeColor.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(user.role.icon, size: 14, color: user.role.badgeColor),
                    const SizedBox(width: 5),
                    Text(
                      user.role.label,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: user.role.badgeColor,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Nursery Association
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.school_outlined,
                size: 15,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  user.nurseryInfo ??
                      'SmartNest Early Learning Centre - Colombo',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Primary Edit Profile Button
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton.icon(
              key: const Key('profile_edit_button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: user.role.badgeColor,
                elevation: 0,
                side: BorderSide(color: user.role.badgeColor, width: 1.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () => _openEditProfile(user),
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text(
                'Edit Profile Details',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleSpecificCard(UserProfileModel user) {
    String cardTitle;
    IconData cardIcon;
    Color accentColor = user.role.badgeColor;

    List<Widget> contentChildren = [];

    switch (user.role) {
      case UserRole.parent:
        cardTitle = 'Parent & Family Information';
        cardIcon = Icons.family_restroom_rounded;
        contentChildren = [
          _buildInfoRow('Guardian Name', user.fullName),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow('Primary Email', user.email),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow('Contact Phone', user.phoneNumber),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow(
            'Nursery Association',
            user.nurseryInfo ?? 'SmartNest Early Learning Centre - Colombo',
          ),
          const Divider(height: 14, color: AppColors.cardBorder),
          const Text(
            'Linked Children',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.skyBlueLight.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.skyBlueDark.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: const [
                Text('👧', style: TextStyle(fontSize: 22)),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Amaya Perera',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryText,
                        ),
                      ),
                      Text(
                        'Pre-K Explorers • Little Explorers Class',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ];
        break;

      case UserRole.teacher:
        cardTitle = 'Educator & Classroom Information';
        cardIcon = Icons.school_rounded;
        contentChildren = [
          _buildInfoRow('Teacher Name', user.fullName),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow('Email', user.email),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow('Phone', user.phoneNumber),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow(
            'Assigned Classroom',
            user.assignedClassroom ?? 'Little Explorers Class',
          ),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow(
            'Nursery Association',
            user.nurseryInfo ?? 'SmartNest Early Learning Centre - Colombo',
          ),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow(
            'Teaching Scope',
            'Lead Early Childhood Educator & Curriculum Mentor',
          ),
        ];
        break;

      case UserRole.admin:
        cardTitle = 'Preschool Administration Information';
        cardIcon = Icons.admin_panel_settings_rounded;
        contentChildren = [
          _buildInfoRow("Administrator's Name", user.fullName),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow('Email', user.email),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow('Phone', user.phoneNumber),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow(
            'Nursery Name',
            user.nurseryInfo ?? 'SmartNest Early Learning Centre - Colombo',
          ),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow(
            'Administrative Role',
            'Preschool Administrator / Governance Director',
          ),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow(
            'Authority Scope',
            'Full Operational & Staff Provisioning Access',
          ),
        ];
        break;
    }

    return Container(
      key: const Key('profile_role_info_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(cardIcon, size: 18, color: accentColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  cardTitle,
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...contentChildren,
        ],
      ),
    );
  }

  Widget _buildPersonalInfoCard(UserProfileModel user) {
    return Container(
      key: const Key('profile_personal_info_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(
                Icons.badge_outlined,
                size: 18,
                color: AppColors.skyBlueDark,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Personal & Account Details',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildInfoRow('Full Name', user.fullName),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow('Email Address', user.email),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow('Phone Number', user.phoneNumber),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow('User Identifier (ID)', user.id, isLock: true),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow('Account Status', user.accountStatus, isBadge: true),
        ],
      ),
    );
  }

  Widget _buildNurseryInfoCard(UserProfileModel user) {
    return Container(
      key: const Key('profile_nursery_info_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(
                Icons.school_outlined,
                size: 18,
                color: AppColors.skyBlueDark,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Nursery Information',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            'Nursery Centre',
            user.nurseryInfo ?? 'SmartNest Early Learning Centre - Colombo',
          ),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow('Campus Location', 'Colombo Central Campus, Sri Lanka'),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow(
            'Accreditation',
            'Licensed Pre-School • ECCE Certified',
          ),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow('Academic Term', 'Term 3 • 2026/2027 Academic Year'),
          const Divider(height: 14, color: AppColors.cardBorder),
          _buildInfoRow('Operating Hours', 'Mon – Fri • 7:30 AM – 5:30 PM'),
        ],
      ),
    );
  }

  Widget _buildPreferencesCard(UserProfileModel user) {
    return Container(
      key: const Key('profile_preferences_card'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(
                    Icons.tune_rounded,
                    size: 18,
                    color: AppColors.skyBlueDark,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Preferences',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Push notifications switch
              SwitchListTile(
                key: const Key('profile_push_notifications_switch'),
                contentPadding: EdgeInsets.zero,
                activeTrackColor: AppColors.primarySkyBlue,
                activeThumbColor: AppColors.skyBlueDark,
                title: const Text(
                  'Push Notifications',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'Instant alerts on check-in, messages, and nursery updates',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                value: user.pushNotificationsEnabled,
                onChanged: (val) async {
                  await MockAuthRepository.instance.updateProfile(
                    fullName: user.fullName,
                    phoneNumber: user.phoneNumber,
                    pushNotificationsEnabled: val,
                  );
                },
              ),
              const Divider(height: 1, color: AppColors.cardBorder),

              // Daily Activity Alerts switch
              SwitchListTile(
                key: const Key('profile_activity_alerts_switch'),
                contentPadding: EdgeInsets.zero,
                activeTrackColor: AppColors.primarySkyBlue,
                activeThumbColor: AppColors.skyBlueDark,
                title: const Text(
                  'Daily Activity Alerts',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'Receive simulated tailored learning recommendations',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                value: user.activityAlertsEnabled,
                onChanged: (val) async {
                  await MockAuthRepository.instance.updateProfile(
                    fullName: user.fullName,
                    phoneNumber: user.phoneNumber,
                    activityAlertsEnabled: val,
                  );
                },
              ),
              const Divider(height: 14, color: AppColors.cardBorder),

              // App Theme
              _buildInfoRow(
                'App Theme',
                'Light (Preschool Pastel Palette)',
                isBadge: true,
              ),
              const Divider(height: 14, color: AppColors.cardBorder),

              // Preferred Language
              _buildInfoRow('Language', user.preferredLanguage),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccountActionsCard(UserProfileModel user) {
    return Container(
      key: const Key('profile_account_actions_card'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(
                    Icons.manage_accounts_outlined,
                    size: 18,
                    color: AppColors.skyBlueDark,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Account Actions',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Edit Profile action
              ListTile(
                key: const Key('account_action_edit_profile'),
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.skyBlueLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: AppColors.skyBlueDark,
                  ),
                ),
                title: const Text(
                  'Edit Profile',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'Update your display name, phone, and avatar',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppColors.textMuted,
                ),
                onTap: () => _openEditProfile(user),
              ),
              const Divider(height: 1, color: AppColors.cardBorder),

              // View Role Information action
              ListTile(
                key: const Key('view_role_details_button'),
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: user.role.badgeBackground,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    user.role.icon,
                    size: 18,
                    color: user.role.badgeColor,
                  ),
                ),
                title: const Text(
                  'View Role Information',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'Review permissions and role capabilities',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppColors.textMuted,
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const RoleSelectionScreen(
                        mode: RoleSelectionMode.authenticated,
                      ),
                    ),
                  );
                },
              ),
              const Divider(height: 1, color: AppColors.cardBorder),

              // About SmartNest action
              ListTile(
                key: const Key('about_smartnest_button'),
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.skyBlueLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: AppColors.skyBlueDark,
                  ),
                ),
                title: const Text(
                  'About SmartNest',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'Version 1.0.0 • Demonstration Architecture',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppColors.textMuted,
                ),
                onTap: () => _showAboutDialog(context),
              ),
              const SizedBox(height: 16),

              // Log Out Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  key: const Key('profile_logout_button'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error, width: 1.2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _handleLogout,
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text(
                    'Log Out',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    String label,
    String value, {
    bool isLock = false,
    bool isBadge = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: isBadge
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.mintGreenLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mintGreenDark,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isLock) ...[
                      const Icon(
                        Icons.lock_rounded,
                        size: 12,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Flexible(
                      child: Text(
                        value,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryText,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
