import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';
import '../../../../data/mock/mock_parent_data.dart';
import '../../../../data/models/child_model.dart';
import '../../data/models/user_profile_model.dart';
import '../../data/models/user_role.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../../services/auth_session_controller.dart';
import '../widgets/logout_confirmation_dialog.dart';
import '../widgets/smartnest_brand_widget.dart';
import 'edit_profile_screen.dart';
import '../../../../core/theme/appearance_controls.dart';
import '../../../settings/data/models/settings_model.dart';
import 'profile_settings_screen.dart';
import 'role_selection_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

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

  const UserProfileScreen({
    super.key,
    this.initialRole,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  @override
  void initState() {
    super.initState();
    AuthSessionController.instance.addListener(_onAuthRepoChanged);
  }

  @override
  void dispose() {
    AuthSessionController.instance.removeListener(_onAuthRepoChanged);
    super.dispose();
  }

  void _onAuthRepoChanged() {
    if (mounted) setState(() {});
  }

  UserProfileModel? _resolveUser() {
    final auth = AuthSessionController.instance;
    final current = auth.currentUser;
    if (auth.isLiveSession) {
      return current;
    }
    if (current != null) return current;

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

  ChildModel? _linkedChild(String token) {
    if (AuthSessionController.instance.isLiveSession) return null;
    final needle = token.trim().toLowerCase();
    for (final child in MockParentRepository.instance.children) {
      if (child.id.toLowerCase() == needle || child.name.toLowerCase() == needle) {
        return child;
      }
    }
    return null;
  }

  String _nurseryLabel(UserProfileModel user) {
    final nursery = user.nurseryInfo?.trim();
    if (nursery != null && nursery.isNotEmpty) return nursery;
    if (AuthSessionController.instance.isLiveSession) {
      return 'Nursery details unavailable';
    }
    return 'SmartNest Early Learning Centre - Colombo';
  }

  List<Widget> _linkedChildTiles(UserProfileModel user) {
    if (AuthSessionController.instance.isLiveSession) {
      return [_buildInfoRow('Linked children', '${user.linkedStudentIds.length}')];
    }
    if (user.linkedChildren.isEmpty) {
      return  [
        Text(
          'No children are linked to this account.',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 12.5,
            color: context.palette.textSecondary,
          ),
        ),
      ];
    }

    return [
      for (final token in user.linkedChildren)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: context.palette.skyTint.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.skyBlueDark.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                Text(
                  _linkedChild(token)?.avatarEmoji ?? '👶',
                  style: const TextStyle(fontSize: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _linkedChild(token)?.name ?? token,
                        style:  TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: context.palette.textPrimary,
                        ),
                      ),
                      Text(
                        _linkedChild(token) == null
                            ? 'Linked child'
                            : '${_linkedChild(token)!.className} • ${_linkedChild(token)!.nurseryName}',
                        style:  TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.5,
                          color: context.palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    ];
  }

  Future<void> _openEditProfile(UserProfileModel user) async {
    final updated = await Navigator.of(context).push<UserProfileModel>(
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(initialProfile: user),
      ),
    );

    if (updated != null && mounted) {
      setState(() {});
    }
  }

  Future<void> _handleLogout() {
    return LogoutFlow.confirmAndSignOut(context);
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ProfileSettingsScreen()),
    );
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
          children:  [
            Text(
              'SmartNest Early Learning Platform',
              style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 14),
            ),
            SizedBox(height: 4),
            Text(
              'Version 1.0.0 (AI Powered Prototype)',
              style: TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: context.palette.textSecondary),
            ),
            SizedBox(height: 12),
            Text(
              'SmartNest connects your account to your preschool records. Your preschool administrator manages access to child and classroom information.',
              style: TextStyle(fontFamily: 'Inter', fontSize: 12, height: 1.35),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.skyBlueDark,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Close'.tr()),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _resolveUser();
    if (user == null) {
      return  Scaffold(
        backgroundColor: context.palette.background,
        body: Center(
          child: Text(
            'Sign in to view your SmartNest profile.',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'Inter', color: context.palette.textSecondary),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: context.palette.background,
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
                          color: context.palette.textMuted,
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
        color: context.palette.card,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            user.role.badgeBackground.withValues(alpha: 0.65),
            context.palette.background,
          ],
          stops: const [0.0, 1.0],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: context.palette.shadow.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        children: [
          // Top Nav Row with Back and Brand
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (canPop)
                Container(
                  decoration: BoxDecoration(
                    color: context.palette.card,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: context.palette.shadow.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: IconButton(
                    key: const Key('profile_back_button'),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                    color: context.palette.textPrimary,
                    tooltip: 'Back'.tr(),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                )
              else
                const SizedBox(width: 40),
              const SmartNestBrandWidget(compact: true, logoSize: 26, showText: false),
              IconButton(
                key: const Key('profile_edit_icon_button'),
                icon: const Icon(Icons.edit_outlined, size: 20),
                color: user.role.badgeColor,
                tooltip: 'Edit Profile'.tr(),
                onPressed: () => _openEditProfile(user),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Large Avatar with Cute Halo & Role Badge
          Align(
            alignment: Alignment.center,
            child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                key: const Key('profile_avatar'),
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: context.palette.card,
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
          ),
          const SizedBox(height: 14),

          // User Full Name
          Text(
            key: const Key('profile_display_name'),
            user.fullName,
            textAlign: TextAlign.center,
            style: AuthTextStyles.screenHeading(fontSize: 22),
          ),
          const SizedBox(height: 4),

          // Email Address
          Text(
            key: const Key('profile_email'),
            user.email,
            textAlign: TextAlign.center,
            style:  TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              color: context.palette.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),

          // Assigned Role Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                key: const Key('profile_role_badge'),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: user.role.badgeBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: user.role.badgeColor.withValues(alpha: 0.4)),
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
               Icon(Icons.school_outlined, size: 15, color: context.palette.textMuted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  _nurseryLabel(user),
                  style:  TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: context.palette.textSecondary,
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
                backgroundColor: context.palette.card,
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
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Primary Email', user.email),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Contact Phone', user.phoneNumber),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Nursery Association', _nurseryLabel(user)),
           Divider(height: 14, color: context.palette.border),
           Text(
            'Linked Children',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: context.palette.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          ..._linkedChildTiles(user),
        ];
        break;

      case UserRole.teacher:
        cardTitle = 'Educator & Classroom Information';
        cardIcon = Icons.school_rounded;
        contentChildren = [
          _buildInfoRow('Teacher Name', user.fullName),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Email', user.email),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Phone', user.phoneNumber),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Assigned Classroom', user.assignedClassroom ?? 'Not assigned'),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Nursery Association', _nurseryLabel(user)),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Teaching Scope', 'Lead Early Childhood Educator & Curriculum Mentor'),
        ];
        break;

      case UserRole.admin:
        cardTitle = 'Preschool Administration Information';
        cardIcon = Icons.admin_panel_settings_rounded;
        contentChildren = [
          _buildInfoRow("Administrator's Name", user.fullName),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Email', user.email),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Phone', user.phoneNumber),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Nursery Name', _nurseryLabel(user)),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Administrative Role', 'Preschool Administrator / Governance Director'),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Authority Scope', 'Full Operational & Staff Provisioning Access'),
        ];
        break;
    }

    return Container(
      key: const Key('profile_role_info_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: [
          BoxShadow(
            color: context.palette.shadow.withValues(alpha: 0.04),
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
                  style:  TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: context.palette.textPrimary,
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
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: [
          BoxShadow(
            color: context.palette.shadow.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children:  [
              Icon(Icons.badge_outlined, size: 18, color: AppColors.skyBlueDark),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Personal & Account Details',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: context.palette.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildInfoRow('Full Name', user.fullName),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Email Address', user.email),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Phone Number', user.phoneNumber),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('User Identifier (ID)', user.id, isLock: true),
           Divider(height: 14, color: context.palette.border),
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
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: [
          BoxShadow(
            color: context.palette.shadow.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children:  [
              Icon(Icons.school_outlined, size: 18, color: AppColors.skyBlueDark),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Nursery Information',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: context.palette.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            'Nursery Centre',
            _nurseryLabel(user),
          ),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Campus Location', AuthSessionController.instance.isLiveSession ? 'Not provided' : 'Colombo Central Campus, Sri Lanka'),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Accreditation', 'Licensed Pre-School • ECCE Certified'),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Academic Term', 'Term 3 • 2026/2027 Academic Year'),
           Divider(height: 14, color: context.palette.border),
          _buildInfoRow('Operating Hours', 'Mon – Fri • 7:30 AM – 5:30 PM'),
        ],
      ),
    );
  }

  Widget _buildPreferencesCard(UserProfileModel user) {
    return Container(
      key: const Key('profile_preferences_card'),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: [
          BoxShadow(
            color: context.palette.shadow.withValues(alpha: 0.04),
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
                children:  [
                  Icon(Icons.tune_rounded, size: 18, color: AppColors.skyBlueDark),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Preferences'.tr(context),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: context.palette.textPrimary,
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
            title: Text(
              'Push Notifications'.tr(context),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              'Instant alerts on check-in, messages, and nursery updates'.tr(context),
              style: TextStyle(fontFamily: 'Inter', fontSize: 11.5, color: context.palette.textSecondary),
            ),
            value: user.pushNotificationsEnabled,
            onChanged: (val) async {
              await AuthSessionController.instance.updateProfile(
                fullName: user.fullName,
                phoneNumber: user.phoneNumber,
                pushNotificationsEnabled: val,
              );
            },
          ),
           Divider(height: 1, color: context.palette.border),

          // Daily Activity Alerts switch
          SwitchListTile(
            key: const Key('profile_activity_alerts_switch'),
            contentPadding: EdgeInsets.zero,
            activeTrackColor: AppColors.primarySkyBlue,
            activeThumbColor: AppColors.skyBlueDark,
            title: Text(
              'Daily Activity Alerts'.tr(context),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              'Receive learning activity notifications'.tr(context),
              style: TextStyle(fontFamily: 'Inter', fontSize: 11.5, color: context.palette.textSecondary),
            ),
            value: user.activityAlertsEnabled,
            onChanged: (val) async {
              await AuthSessionController.instance.updateProfile(
                fullName: user.fullName,
                phoneNumber: user.phoneNumber,
                activityAlertsEnabled: val,
              );
            },
          ),
           Divider(height: 14, color: context.palette.border),

          const AppearanceSelector(),
           Divider(height: 14, color: context.palette.border),

          LanguageSelector(
            buttonKey: const Key('profile_language_selector'),
            onChanged: (locale) {
              AuthSessionController.instance.updateProfile(
                fullName: user.fullName,
                phoneNumber: user.phoneNumber,
                preferredLanguage: switch (locale) {
                  AppLocale.english => 'English',
                  AppLocale.sinhala => 'Sinhala',
                  AppLocale.tamil => 'Tamil',
                },
              );
            },
          ),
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
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: [
          BoxShadow(
            color: context.palette.shadow.withValues(alpha: 0.04),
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
                children:  [
                  Icon(Icons.manage_accounts_outlined, size: 18, color: AppColors.skyBlueDark),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Account Actions'.tr(context),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: context.palette.textPrimary,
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
                color: context.palette.skyTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.edit_outlined, size: 18, color: AppColors.skyBlueDark),
            ),
            title: Text(
              'Edit Profile'.tr(context),
              style: const TextStyle(fontFamily: 'Inter', fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'Update your display name, phone, and avatar'.tr(context),
              style: TextStyle(fontFamily: 'Inter', fontSize: 11.5, color: context.palette.textSecondary),
            ),
            trailing: Icon(Icons.arrow_forward_ios_rounded, size: 14, color: context.palette.textMuted),
            onTap: () => _openEditProfile(user),
          ),
           Divider(height: 1, color: context.palette.border),

          ListTile(
            key: const Key('profile_settings_button'),
            contentPadding: EdgeInsets.zero,
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: context.palette.skyTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.settings_outlined, size: 18, color: AppColors.skyBlueDark),
            ),
            title: Text(
              'Settings'.tr(context),
              style: const TextStyle(fontFamily: 'Inter', fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'Appearance, notifications, and activity alerts'.tr(context),
              style: TextStyle(fontFamily: 'Inter', fontSize: 11.5, color: context.palette.textSecondary),
            ),
            trailing: Icon(Icons.arrow_forward_ios_rounded, size: 14, color: context.palette.textMuted),
            onTap: _openSettings,
          ),
           Divider(height: 1, color: context.palette.border),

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
              child: Icon(user.role.icon, size: 18, color: user.role.badgeColor),
            ),
            title: Text(
              'View Role Information'.tr(context),
              style: const TextStyle(fontFamily: 'Inter', fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'Review permissions and role capabilities'.tr(context),
              style: TextStyle(fontFamily: 'Inter', fontSize: 11.5, color: context.palette.textSecondary),
            ),
            trailing: Icon(Icons.arrow_forward_ios_rounded, size: 14, color: context.palette.textMuted),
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
           Divider(height: 1, color: context.palette.border),

          // About SmartNest action
          ListTile(
            key: const Key('about_smartnest_button'),
            contentPadding: EdgeInsets.zero,
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: context.palette.skyTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.skyBlueDark),
            ),
            title: Text(
              'About SmartNest'.tr(context),
              style: const TextStyle(fontFamily: 'Inter', fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'Version 1.0.0 • SmartNest'.tr(context),
              style: TextStyle(fontFamily: 'Inter', fontSize: 11.5, color: context.palette.textSecondary),
            ),
            trailing: Icon(Icons.arrow_forward_ios_rounded, size: 14, color: context.palette.textMuted),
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
              onPressed: AuthSessionController.instance.isLogoutInProgress ? null : _handleLogout,
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: Text(
                'Log Out'.tr(context),
                style: const TextStyle(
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

  Widget _buildInfoRow(String label, String value, {bool isLock = false, bool isBadge = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style:  TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              color: context.palette.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: isBadge
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: context.palette.mintTint,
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
                       Icon(Icons.lock_rounded, size: 12, color: context.palette.textMuted),
                      const SizedBox(width: 4),
                    ],
                    Flexible(
                      child: Text(
                        value,
                        style:  TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: context.palette.textPrimary,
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
