import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';
import '../../data/models/user_role.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../../services/role_navigation_service.dart';
import '../widgets/smartnest_brand_widget.dart';
import 'onboarding_screen.dart';

/// Clean initial Login screen for unauthenticated state.
/// Full form UI and validation will be implemented in Prompt 3.
class LoginPlaceholderScreen extends StatefulWidget {
  const LoginPlaceholderScreen({super.key});

  @override
  State<LoginPlaceholderScreen> createState() => _LoginPlaceholderScreenState();
}

class _LoginPlaceholderScreenState extends State<LoginPlaceholderScreen> {
  bool _isLoading = false;

  Future<void> _loginAs(UserRole role) async {
    setState(() => _isLoading = true);
    await MockAuthRepository.instance.demoLoginAsRole(role);
    if (!mounted) return;
    setState(() => _isLoading = false);
    RoleNavigationService.navigateToRoleDashboard(context, role);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 20.0,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SmartNestBrandWidget(logoSize: 64),
                const SizedBox(height: 20),
                Text('Welcome Back', style: AuthTextStyles.screenHeading()),
                const SizedBox(height: 8),
                Text(
                  'Sign in to your SmartNest account',
                  style: AuthTextStyles.description(),
                ),
                const SizedBox(height: 32),
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.all(24.0),
                    child: CircularProgressIndicator(
                      color: AppColors.skyBlueDark,
                    ),
                  )
                else ...[
                  _DemoLoginButton(
                    title: 'Login as Demo Parent',
                    subtitle: 'Kasuni Perera (Amaya\'s Mother)',
                    role: UserRole.parent,
                    color: AppColors.primarySkyBlue,
                    onTap: () => _loginAs(UserRole.parent),
                  ),
                  const SizedBox(height: 12),
                  _DemoLoginButton(
                    title: 'Login as Demo Teacher',
                    subtitle: 'Dushmanthi Nanayakkara (Little Explorers)',
                    role: UserRole.teacher,
                    color: AppColors.secondaryMintGreen,
                    onTap: () => _loginAs(UserRole.teacher),
                  ),
                  const SizedBox(height: 12),
                  _DemoLoginButton(
                    title: 'Login as Demo Admin',
                    subtitle: 'Dr. Sarah Jenkins (Administrator)',
                    role: UserRole.admin,
                    color: AppColors.accentPeach,
                    onTap: () => _loginAs(UserRole.admin),
                  ),
                  const SizedBox(height: 24),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
                      );
                    },
                    icon: const Icon(Icons.help_outline_rounded, size: 16, color: AppColors.skyBlueDark),
                    label: Text(
                      'Revisit Onboarding Tour',
                      style: AuthTextStyles.formLabel(color: AppColors.skyBlueDark, fontSize: 13.5),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DemoLoginButton extends StatelessWidget {
  final String title;
  final String subtitle;
  final UserRole role;
  final Color color;
  final VoidCallback onTap;

  const _DemoLoginButton({
    required this.title,
    required this.subtitle,
    required this.role,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(role.icon, color: AppColors.primaryText),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AuthTextStyles.formLabel(fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: AuthTextStyles.profileDetail(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
