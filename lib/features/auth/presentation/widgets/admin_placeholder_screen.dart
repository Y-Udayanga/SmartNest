import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';
import '../../data/models/user_role.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../../services/role_navigation_service.dart';
import '../screens/user_profile_screen.dart';
import 'smartnest_brand_widget.dart';

/// Polished destination shown when an Administrator logs in,
/// providing admin overview and entry points to User Profile & Edit Profile.
class AdminPlaceholderScreen extends StatefulWidget {
  const AdminPlaceholderScreen({super.key});

  @override
  State<AdminPlaceholderScreen> createState() => _AdminPlaceholderScreenState();
}

class _AdminPlaceholderScreenState extends State<AdminPlaceholderScreen> {
  @override
  void initState() {
    super.initState();
    MockAuthRepository.instance.addListener(_onAuthRepoChanged);
  }

  @override
  void dispose() {
    MockAuthRepository.instance.removeListener(_onAuthRepoChanged);
    super.dispose();
  }

  void _onAuthRepoChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final user =
        MockAuthRepository.instance.currentUser ?? MockAuthRepository.demoAdmin;

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SmartNestBrandWidget(
              compact: true,
              logoSize: 26,
              showText: false,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Admin Portal',
                style: AuthTextStyles.sectionTitle(fontSize: 17),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('admin_profile_button'),
            icon: const Icon(
              Icons.person_outline_rounded,
              color: AppColors.peachDark,
            ),
            tooltip: 'My Profile',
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
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Container(
              padding: const EdgeInsets.all(28.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.cardShadow,
                    blurRadius: 20,
                    offset: Offset(0, 8),
                  ),
                ],
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.peachLight,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.accentPeach.withValues(alpha: 0.5),
                        width: 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Center(
                      child: Text(
                        user.avatarEmoji,
                        style: const TextStyle(fontSize: 38),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Welcome, ${user.fullName}',
                    textAlign: TextAlign.center,
                    style: AuthTextStyles.screenHeading(fontSize: 22),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.peachLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Administrator Access',
                      style: AuthTextStyles.formLabel(
                        color: AppColors.peachDark,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'The Administrator Dashboard module is currently under development. You can manage classrooms, staff, and overall nursery operations here once released.',
                    textAlign: TextAlign.center,
                    style: AuthTextStyles.description(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      key: const Key('admin_view_profile_button'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.peachDark,
                        side: const BorderSide(color: AppColors.peachDark, width: 1.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const UserProfileScreen(initialRole: UserRole.admin),
                          ),
                        );
                      },
                      icon: const Icon(Icons.person_outline_rounded),
                      label: Text(
                        'View & Edit Profile',
                        style: AuthTextStyles.button(
                          color: AppColors.peachDark,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primarySkyBlue,
                        foregroundColor: AppColors.primaryText,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () async {
                        await MockAuthRepository.instance.logout();
                        if (context.mounted) {
                          RoleNavigationService.navigateToLogin(context);
                        }
                      },
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: Text(
                        'Return to Login',
                        style: AuthTextStyles.button(
                          color: AppColors.primaryText,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
