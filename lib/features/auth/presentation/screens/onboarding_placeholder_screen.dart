import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../widgets/smartnest_brand_widget.dart';
import 'login_placeholder_screen.dart';

/// Introductory Onboarding screen presented on first launch.
/// Will be expanded in Prompt 2.
class OnboardingPlaceholderScreen extends StatelessWidget {
  const OnboardingPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              const SmartNestBrandWidget(logoSize: 72),
              const SizedBox(height: 24),
              Text(
                'Welcome to SmartNest',
                textAlign: TextAlign.center,
                style: AuthTextStyles.onboardingTitle(),
              ),
              const SizedBox(height: 12),
              Text(
                'Your AI-powered nursery and preschool companion for tracking development, attendance, and daily moments.',
                textAlign: TextAlign.center,
                style: AuthTextStyles.description(),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primarySkyBlue,
                    foregroundColor: AppColors.primaryText,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () {
                    MockAuthRepository.instance.completeOnboarding();
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => const LoginPlaceholderScreen(),
                      ),
                    );
                  },
                  child: Text(
                    'Get Started',
                    style: AuthTextStyles.button(color: AppColors.primaryText),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  MockAuthRepository.instance.completeOnboarding();
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => const LoginPlaceholderScreen(),
                    ),
                  );
                },
                child: Text(
                  'Skip to Login',
                  style: AuthTextStyles.formLabel(color: AppColors.skyBlueDark),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
