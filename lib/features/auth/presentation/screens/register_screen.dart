import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';
import '../widgets/smartnest_brand_widget.dart';

/// Registration / Create Account Screen placeholder for SmartNest.
/// Will be expanded with full multi-role registration flow in Prompt 4.
class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: AppColors.primaryText,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SmartNestBrandWidget(compact: true, logoSize: 42, showText: false),
              const SizedBox(height: 16),
              Text(
                'Create an Account',
                textAlign: TextAlign.center,
                style: AuthTextStyles.screenHeading(fontSize: 26),
              ),
              const SizedBox(height: 8),
              Text(
                'Join SmartNest to connect families, teachers, and nursery schools.',
                textAlign: TextAlign.center,
                style: AuthTextStyles.description(fontSize: 14.5),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.cardShadow.withValues(alpha: 0.05),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text('🌱', style: TextStyle(fontSize: 40)),
                    const SizedBox(height: 12),
                    Text(
                      'Registration Experience',
                      style: AuthTextStyles.formLabel(fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Multi-role onboarding for Parents and Teachers will be available in the upcoming Prompt 4 module.',
                      textAlign: TextAlign.center,
                      style: AuthTextStyles.description(fontSize: 13.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.skyBlueDark,
                    side: const BorderSide(color: AppColors.skyBlueDark),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('Already have an account? Sign In', style: AuthTextStyles.button(color: AppColors.skyBlueDark)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
