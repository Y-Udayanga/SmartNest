import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../screens/login_placeholder_screen.dart';
import 'smartnest_brand_widget.dart';

/// Polished destination shown when an Administrator logs in,
/// gracefully explaining that the Admin module is currently under development.
class AdminPlaceholderScreen extends StatelessWidget {
  const AdminPlaceholderScreen({super.key});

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
            icon: const Icon(
              Icons.logout_rounded,
              color: AppColors.textSecondary,
            ),
            tooltip: 'Logout',
            onPressed: () async {
              await MockAuthRepository.instance.logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => const LoginPlaceholderScreen(),
                  ),
                  (route) => false,
                );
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
                    child: const Icon(
                      Icons.admin_panel_settings_rounded,
                      size: 44,
                      color: AppColors.peachDark,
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
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) => const LoginPlaceholderScreen(),
                            ),
                            (route) => false,
                          );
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
