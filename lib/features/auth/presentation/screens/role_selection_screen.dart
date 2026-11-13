import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';
import '../../data/models/user_role.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../../services/role_navigation_service.dart';
import '../widgets/role_selection_illustration.dart';
import '../widgets/smartnest_brand_widget.dart';

/// Execution mode for Role Selection
enum RoleSelectionMode {
  /// Invoked during registration to select requested role (Parent or Teacher).
  /// Admin accounts are strictly restricted and cannot be requested.
  registration,

  /// Demonstration exploration mode: allows selecting Parent, Teacher, or Admin
  /// to log into the corresponding predefined mock account.
  demoEntry,

  /// Viewing role information when already authenticated.
  /// Locks selection to the active account's assigned role to prevent privilege self-elevation.
  authenticated,
}

/// Feature preview specification for each role card
class _RoleFeatureItem {
  final String label;
  final IconData icon;

  const _RoleFeatureItem(this.label, this.icon);
}

/// Interactive Role Selection Screen allowing users to explore and select
/// their SmartNest experience across Parent, Teacher, and Administrator roles.
class RoleSelectionScreen extends StatefulWidget {
  final RoleSelectionMode? mode;
  final UserRole? initialRole;
  final ValueChanged<UserRole>? onRoleSelected;
  final bool enableContinuousAnimation;
  final Duration demoLoginDelay;
  final AuthRepository? authRepository;

  const RoleSelectionScreen({
    super.key,
    this.mode,
    this.initialRole,
    this.onRoleSelected,
    this.enableContinuousAnimation = true,
    this.demoLoginDelay = const Duration(milliseconds: 600),
    this.authRepository,
  });

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  late RoleSelectionMode _effectiveMode;
  late UserRole _selectedRole;
  bool _isLoading = false;
  String? _infoBannerMessage;
  bool _isInfoBannerError = false;

  AuthRepository get _repo =>
      widget.authRepository ?? AuthRepositoryProvider.instance;

  @override
  void initState() {
    super.initState();
    final currentUser = _repo.currentUser;

    // Resolve mode
    if (widget.mode != null) {
      _effectiveMode = widget.mode!;
    } else if (currentUser != null) {
      _effectiveMode = RoleSelectionMode.authenticated;
    } else {
      _effectiveMode = RoleSelectionMode.demoEntry;
    }

    // Resolve initial role
    if (_effectiveMode == RoleSelectionMode.authenticated &&
        currentUser != null) {
      _selectedRole = currentUser.role;
    } else if (widget.initialRole != null) {
      // In registration, prevent initial Admin selection
      if (_effectiveMode == RoleSelectionMode.registration &&
          widget.initialRole == UserRole.admin) {
        _selectedRole = UserRole.parent;
      } else {
        _selectedRole = widget.initialRole!;
      }
    } else {
      _selectedRole = UserRole.parent;
    }
  }

  void _onRoleCardTapped(UserRole tappedRole) {
    setState(() {
      _infoBannerMessage = null;
      _isInfoBannerError = false;
    });

    switch (_effectiveMode) {
      case RoleSelectionMode.registration:
        if (tappedRole == UserRole.admin) {
          setState(() {
            _isInfoBannerError = true;
            _infoBannerMessage = 'Administrator accounts require authorized preschool provisioning and cannot be created via public registration.';
          });
          return;
        }
        setState(() {
          _selectedRole = tappedRole;
        });
        break;

      case RoleSelectionMode.authenticated:
        final currentRole =
            MockAuthRepository.instance.currentUser?.role ?? _selectedRole;
        if (tappedRole != currentRole) {
          setState(() {
            _isInfoBannerError = true;
            _infoBannerMessage = 'Role assignment is fixed to your authenticated profile. Ordinary selection cannot elevate or alter account privileges.';
          });
          return;
        }
        setState(() {
          _selectedRole = currentRole;
        });
        break;

      case RoleSelectionMode.demoEntry:
        setState(() {
          _selectedRole = tappedRole;
        });
        break;
    }
  }

  Future<void> _handleContinue() async {
    widget.onRoleSelected?.call(_selectedRole);

    switch (_effectiveMode) {
      case RoleSelectionMode.registration:
        // Return selected requested role to registration screen
        Navigator.of(context).pop(_selectedRole);
        break;

      case RoleSelectionMode.demoEntry:
        // Log in to pre-configured demo account and navigate to role dashboard
        setState(() => _isLoading = true);
        try {
          await _repo.demoLoginAsRole(
            _selectedRole,
            delay: widget.demoLoginDelay,
          );
          if (!mounted) return;
          RoleNavigationService.navigateToRoleDashboard(context, _selectedRole);
        } catch (_) {
          if (!mounted) return;
          setState(() {
            _isLoading = false;
            _isInfoBannerError = true;
            _infoBannerMessage =
                'Failed to launch demo session for ${_selectedRole.label}.';
          });
        }
        break;

      case RoleSelectionMode.authenticated:
        // Always navigate strictly according to verified assigned role stored in account
        final currentUser = _repo.currentUser;
        final verifiedRole = currentUser?.role ?? _selectedRole;
        final isVerified = currentUser?.isRoleVerified ?? true;
        RoleNavigationService.navigateToRoleDashboard(
          context,
          verifiedRole,
          isVerified: isVerified,
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.backgroundCream,
              AppColors.skyBlueLight.withValues(alpha: 0.18),
              AppColors.backgroundCream,
            ],
            stops: const [0.0, 0.40, 1.0],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 14.0,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top App Bar row with optional back button and Brand
                    _buildTopBar(),
                    const SizedBox(height: 12),

                    // Preschool Community Illustration
                    Center(
                      child: RoleSelectionIllustration(
                        size: 150,
                        enableContinuousAnimation:
                            widget.enableContinuousAnimation,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Screen Header (Title & Subtitle)
                    _buildHeaderSection(),
                    const SizedBox(height: 12),

                    // Context Mode Badge Banner
                    _buildModeContextBanner(),
                    const SizedBox(height: 14),

                    // Info / Error Banner (e.g. Admin restriction or auth lock notice)
                    if (_infoBannerMessage != null) ...[
                      _buildAlertBanner(
                        _infoBannerMessage!,
                        isError: _isInfoBannerError,
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Three Interactive Role Cards
                    _buildRoleCard(
                      role: UserRole.parent,
                      keyName: 'role_card_parent',
                      title: "I'm a Parent",
                      description: "Stay connected with your child's daily nursery experiences.",
                      icon: Icons.family_restroom_rounded,
                      accentColor: AppColors.skyBlueDark,
                      lightColor: AppColors.skyBlueLight,
                      features: const [
                        _RoleFeatureItem(
                          'Daily activities',
                          Icons.auto_stories_outlined,
                        ),
                        _RoleFeatureItem(
                          'Attendance',
                          Icons.how_to_reg_outlined,
                        ),
                        _RoleFeatureItem('Meals', Icons.restaurant_outlined),
                        _RoleFeatureItem(
                          'Events',
                          Icons.event_available_outlined,
                        ),
                        _RoleFeatureItem(
                          'Child learning summary',
                          Icons.insights_outlined,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    _buildRoleCard(
                      role: UserRole.teacher,
                      keyName: 'role_card_teacher',
                      title: "I'm a Teacher",
                      description: "Manage your classroom and celebrate every child's learning journey.",
                      icon: Icons.school_rounded,
                      accentColor: AppColors.mintGreenDark,
                      lightColor: AppColors.mintGreenLight,
                      features: const [
                        _RoleFeatureItem(
                          'Student management',
                          Icons.groups_outlined,
                        ),
                        _RoleFeatureItem(
                          'Attendance',
                          Icons.checklist_outlined,
                        ),
                        _RoleFeatureItem('Activities', Icons.palette_outlined),
                        _RoleFeatureItem(
                          'Observations',
                          Icons.visibility_outlined,
                        ),
                        _RoleFeatureItem(
                          'Lesson planning',
                          Icons.assignment_outlined,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    _buildRoleCard(
                      role: UserRole.admin,
                      keyName: 'role_card_admin',
                      title: "I'm an Administrator",
                      description: "Manage nursery operations, staff, and classroom information.",
                      icon: Icons.admin_panel_settings_rounded,
                      accentColor: AppColors.peachDark,
                      lightColor: AppColors.peachLight,
                      isRestricted:
                          _effectiveMode == RoleSelectionMode.registration,
                      features: const [
                        _RoleFeatureItem(
                          'Nursery management',
                          Icons.apartment_outlined,
                        ),
                        _RoleFeatureItem(
                          'Staff management',
                          Icons.badge_outlined,
                        ),
                        _RoleFeatureItem(
                          'Classroom administration',
                          Icons.meeting_room_outlined,
                        ),
                        _RoleFeatureItem('Reports', Icons.analytics_outlined),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // Primary Continue Button
                    _buildContinueButton(),
                    const SizedBox(height: 12),

                    // Contextual back navigation
                    _buildSecondaryAction(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    final canPop = Navigator.canPop(context);
    return Row(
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
              key: const Key('role_selection_back_button'),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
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
        const SizedBox(width: 40),
      ],
    );
  }

  Widget _buildHeaderSection() {
    return Column(
      children: [
        Text(
          'How Will You Use SmartNest?',
          textAlign: TextAlign.center,
          style: AuthTextStyles.screenHeading(fontSize: 23),
        ),
        const SizedBox(height: 6),
        Text(
          'Choose your place in our learning community.',
          textAlign: TextAlign.center,
          style: AuthTextStyles.description(fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildModeContextBanner() {
    String tag;
    String description;
    Color tagColor;
    Color tagBg;
    IconData icon;

    switch (_effectiveMode) {
      case RoleSelectionMode.registration:
        tag = 'REGISTRATION MODE';
        description = 'Select your intended account role. Teacher roles require admin verification.';
        tagColor = AppColors.skyBlueDark;
        tagBg = AppColors.skyBlueLight;
        icon = Icons.app_registration_rounded;
        break;

      case RoleSelectionMode.demoEntry:
        tag = 'DEMO EXPLORATION MODE';
        description = 'Test pre-configured mock accounts. Non-production simulation with no real credentials.';
        tagColor = AppColors.mintGreenDark;
        tagBg = AppColors.mintGreenLight;
        icon = Icons.science_outlined;
        break;

      case RoleSelectionMode.authenticated:
        final current = MockAuthRepository.instance.currentUser;
        final name = current?.fullName ?? 'Authenticated User';
        final roleLabel = current?.role.label ?? _selectedRole.label;
        tag = 'ACTIVE PROFILE: $roleLabel';
        description =
            '$name • Role assignment is locked to your authenticated mock credentials.';
        tagColor = AppColors.peachDark;
        tagBg = AppColors.peachLight;
        icon = Icons.verified_user_outlined;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tagColor.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(color: tagBg, shape: BoxShape.circle),
            child: Icon(icon, size: 16, color: tagColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tag,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: tagColor,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertBanner(String message, {bool isError = false}) {
    final bgColor = isError ? const Color(0xFFFEF2F2) : AppColors.skyBlueLight;
    final borderColor = isError
        ? const Color(0xFFFCA5A5)
        : AppColors.skyBlueDark;
    final textColor = isError ? const Color(0xFFB91C1C) : AppColors.skyBlueDark;
    final iconColor = isError ? const Color(0xFFEF4444) : AppColors.skyBlueDark;

    return Container(
      key: const Key('role_selection_alert_banner'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.lock_outline_rounded : Icons.info_outline_rounded,
            size: 18,
            color: iconColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: textColor,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleCard({
    required UserRole role,
    required String keyName,
    required String title,
    required String description,
    required IconData icon,
    required Color accentColor,
    required Color lightColor,
    required List<_RoleFeatureItem> features,
    bool isRestricted = false,
  }) {
    final isSelected = _selectedRole == role && !isRestricted;

    return InkWell(
      key: Key(keyName),
      onTap: () => _onRoleCardTapped(role),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? lightColor.withValues(alpha: 0.45) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? accentColor
                : (isRestricted
                      ? AppColors.cardBorder.withValues(alpha: 0.6)
                      : AppColors.cardBorder),
            width: isSelected ? 2.0 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? accentColor.withValues(alpha: 0.16)
                  : AppColors.cardShadow.withValues(alpha: 0.05),
              blurRadius: isSelected ? 16 : 10,
              offset: isSelected ? const Offset(0, 6) : const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Role Avatar Icon, Title & Badge, Selection Indicator
            Row(
              children: [
                // Avatar badge
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: lightColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Icon(icon, color: accentColor, size: 24),
                ),
                const SizedBox(width: 14),

                // Title and restriction badge
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryText,
                            ),
                          ),
                          if (isRestricted)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Icon(
                                    Icons.lock_rounded,
                                    size: 11,
                                    color: Color(0xFFDC2626),
                                  ),
                                  SizedBox(width: 3),
                                  Text(
                                    'RESTRICTED',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFDC2626),
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        role.label,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: accentColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                // Selection Indicator Radio / Checkmark / Lock
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? accentColor
                        : (isRestricted
                              ? const Color(0xFFF3F4F6)
                              : Colors.white),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? accentColor : AppColors.cardBorder,
                      width: 1.8,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 17,
                        )
                      : (isRestricted
                            ? const Icon(
                                Icons.lock_outline_rounded,
                                color: AppColors.textMuted,
                                size: 14,
                              )
                            : null),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Short Description
            Text(
              description,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 12),

            // Feature preview divider
            Divider(
              height: 1,
              thickness: 1,
              color: isSelected
                  ? accentColor.withValues(alpha: 0.25)
                  : AppColors.cardBorder.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 10),

            // Feature Preview header
            Text(
              'FEATURE PREVIEW',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: isSelected ? accentColor : AppColors.textMuted,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 6),

            // Feature Preview List Items
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: features.map((feature) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.9)
                        : AppColors.backgroundCream,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected
                          ? accentColor.withValues(alpha: 0.3)
                          : AppColors.cardBorder.withValues(alpha: 0.6),
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          feature.icon,
                          size: 13,
                          color: isSelected
                              ? accentColor
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          feature.label,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: isSelected
                                ? AppColors.primaryText
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

            if (isRestricted) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Administrators require authorized provisioning by nursery governance and cannot self-register.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    color: Color(0xFF991B1B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildContinueButton() {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        key: const Key('role_selection_continue_button'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.skyBlueDark,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24),
        ),
        onPressed: _isLoading ? null : _handleContinue,
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.2,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Continue',
                    style: AuthTextStyles.button(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
      ),
    );
  }

  Widget _buildSecondaryAction() {
    if (_effectiveMode == RoleSelectionMode.registration) {
      return Center(
        child: TextButton(
          key: const Key('return_to_registration_button'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Cancel and Keep Current Role',
            style: AuthTextStyles.formLabel(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ),
      );
    }

    if (_effectiveMode == RoleSelectionMode.demoEntry) {
      return Center(
        child: TextButton.icon(
          key: const Key('switch_to_login_button'),
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.login_rounded,
            size: 16,
            color: AppColors.skyBlueDark,
          ),
          label: Text(
            'Return to Sign In',
            style: AuthTextStyles.formLabel(
              color: AppColors.skyBlueDark,
              fontSize: 13.5,
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
