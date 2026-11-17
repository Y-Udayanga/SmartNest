import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/appearance_controls.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';
import '../../data/models/auth_exception.dart';
import '../../data/models/user_role.dart';
import '../../data/repositories/auth_repository.dart';
import '../../services/role_navigation_service.dart';
import '../widgets/auth_story_scaffold.dart';
import 'forgot_password_screen.dart';
import 'onboarding_screen.dart';
import 'register_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Email/password sign-in with public Parent and Teacher account choices.
class LoginScreen extends StatefulWidget {
  final bool enableContinuousAnimation;
  final AuthRepository? authRepository;

  const LoginScreen({
    super.key,
    this.enableContinuousAnimation = true,
    this.authRepository,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isPasswordObscured = true;
  bool _isLoading = false;
  String? _errorMessage;
  UserRole _selectedRole = UserRole.parent;
  AutovalidateMode _autoValidateMode = AutovalidateMode.disabled;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Primary Sign In submission
  Future<void> _handleSignIn() async {
    // Dismiss keyboard
    FocusScope.of(context).unfocus();

    // Enable validation after user has actively attempted to submit
    setState(() {
      _autoValidateMode = AutovalidateMode.onUserInteraction;
      _errorMessage = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repo = widget.authRepository ?? AuthRepositoryProvider.instance;
      final user = await repo.login(
        _emailController.text,
        _passwordController.text,
      );

      if (!mounted) return;

      // Navigate based on resolved role and prevent back-navigation to Login
      RoleNavigationService.navigateToRoleDashboard(
        context,
        user.role,
        isVerified: user.isRoleVerified,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Unable to sign in. Please check your connection and try again.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthStoryScaffold(
      enableContinuousAnimation: widget.enableContinuousAnimation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const ThemeModeButton(),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => OnboardingScreen(
                          enableContinuousAnimation: widget.enableContinuousAnimation,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.auto_awesome_outlined, size: 16),
                    label: Text(
                      'Revisit Onboarding Tour'.tr(context),
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ),
              ),
            ],
          ),
          AuthPageBadge(text: 'SmartNest Portal'.tr(context)),
          const SizedBox(height: 16),
          // Title & Subtitle
          Text(
            'Welcome Back!'.tr(context),
            textAlign: TextAlign.left,
            style: AuthTextStyles.screenHeading(
              fontSize: 30,
              color: context.palette.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Sign in to continue your SmartNest journey.'.tr(context),
            textAlign: TextAlign.left,
            style: AuthTextStyles.description(
              fontSize: 14.5,
              color: context.palette.textSecondary,
            ),
          ),
          const SizedBox(height: 20),

        _buildAccountTypeSelector(),
        const SizedBox(height: 20),

        // Inline Error Feedback Banner
        if (_errorMessage != null) ...[
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFDE8E8),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFF87171).withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 18,
                  color: Color(0xFFDC2626),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFB91C1C),
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Login Form
        Form(
          key: _formKey,
          autovalidateMode: _autoValidateMode,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Email Field
              Text(
                'Email Address'.tr(context),
                style: AuthTextStyles.formLabel(fontSize: 13.5),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                style: TextStyle(color: context.palette.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Enter your email address'.tr(context),
                  hintStyle: TextStyle(color: context.palette.textSecondary),
                  prefixIcon: Icon(
                    Icons.mail_outline_rounded,
                    color: context.palette.textSecondary,
                    size: 20,
                  ),
                  filled: true,
                  fillColor: context.palette.isDark
                      ? context.palette.card
                      : const Color(0xFFF5F8FC),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: context.palette.isDark
                          ? context.palette.border
                          : const Color(0xFFDDE7F2),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: context.palette.isDark
                          ? context.palette.border
                          : const Color(0xFFDDE7F2),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: AppColors.skyBlueDark,
                      width: 1.6,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: Color(0xFFEF4444),
                      width: 1.4,
                    ),
                  ),
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return 'Please enter your email address'.tr(context);
                  }
                  // Basic email format validation
                  final emailRegex = RegExp(
                    r'^[\w\.\-]+@[\w\-]+\.[a-zA-Z]{2,}$',
                  );
                  if (!emailRegex.hasMatch(trimmed)) {
                    return 'Please enter a valid email address'.tr(context);
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Password Field
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Password'.tr(context),
                      style: AuthTextStyles.formLabel(fontSize: 13.5),
                    ),
                    const SizedBox(width: 24),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ForgotPasswordScreen(),
                          ),
                        );
                      },
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Forgot Password?'.tr(context),
                        style: AuthTextStyles.formLabel(
                          color: AppColors.skyBlueDark,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _passwordController,
                obscureText: _isPasswordObscured,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _handleSignIn(),
                style: TextStyle(color: context.palette.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Enter your password'.tr(context),
                  hintStyle: TextStyle(color: context.palette.textSecondary),
                  prefixIcon: Icon(
                    Icons.lock_outline_rounded,
                    color: context.palette.textSecondary,
                    size: 20,
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _isPasswordObscured
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: context.palette.textSecondary,
                      size: 20,
                    ),
                    tooltip: _isPasswordObscured
                        ? ('Show password'.tr(context))
                        : ('Hide password'.tr(context)),
                    onPressed: () {
                      setState(() {
                        _isPasswordObscured = !_isPasswordObscured;
                      });
                    },
                  ),
                  filled: true,
                  fillColor: context.palette.isDark
                      ? context.palette.card
                      : const Color(0xFFF5F8FC),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: context.palette.isDark
                          ? context.palette.border
                          : const Color(0xFFDDE7F2),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: context.palette.isDark
                          ? context.palette.border
                          : const Color(0xFFDDE7F2),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: AppColors.skyBlueDark,
                      width: 1.6,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: Color(0xFFEF4444),
                      width: 1.4,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your password'.tr(context);
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Primary Sign In Button
        SizedBox(
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.skyBlueDark,
              foregroundColor: Colors.white,
              elevation: 0,
              disabledBackgroundColor: AppColors.skyBlueDark.withValues(
                alpha: 0.6,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: _isLoading ? null : _handleSignIn,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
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
                          'Sign In'.tr(context),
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
          ),
        ),
        const SizedBox(height: 18),

        // Additional Action: Create Account
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Don\'t have an account?'.tr(context),
                style: AuthTextStyles.description(fontSize: 13.5),
              ),
              const SizedBox(width: 4),
              TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => RegisterScreen(
                        initialRole: _selectedRole,
                        enableContinuousAnimation:
                            widget.enableContinuousAnimation,
                      ),
                    ),
                  );
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Create Account'.tr(context),
                  style: AuthTextStyles.formLabel(
                    color: AppColors.skyBlueDark,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Privacy Assurance Notice
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            'By signing in, you agree to SmartNest\'s Terms of Service and Privacy Policy.'.tr(context),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              color: context.palette.textSecondary.withValues(alpha: 0.8),
              height: 1.35,
            ),
          ),
        ),
      ],
    ),
  );
}

  /// Public account choices preserve the authenticated role authority.
  Widget _buildAccountTypeSelector() {
    final palette = context.palette;
    return Row(
      children: [
        Expanded(
          child: _buildRoleCard(
            role: UserRole.parent,
            title: 'Parent'.tr(context),
            subtitle: 'Family & Child'.tr(context),
            accentColor: AppColors.skyBlueDark,
            lightColor: palette.skyTint,
            isSelected: _selectedRole == UserRole.parent,
            onTap: _isLoading
                ? () {}
                : () {
                    setState(() => _selectedRole = UserRole.parent);
                  },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildRoleCard(
            role: UserRole.teacher,
            title: 'Teacher'.tr(context),
            subtitle: 'Educator & Class'.tr(context),
            accentColor: AppColors.mintGreenDark,
            lightColor: palette.mintTint,
            isSelected: _selectedRole == UserRole.teacher,
            onTap: _isLoading
                ? () {}
                : () {
                    setState(() => _selectedRole = UserRole.teacher);
                  },
          ),
        ),
      ],
    );
  }

  Widget _buildRoleCard({
    required UserRole role,
    required String title,
    required String subtitle,
    required Color accentColor,
    required Color lightColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final palette = context.palette;
    return InkWell(
      key: Key('login_role_${role.id}'),
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? (palette.isDark ? accentColor.withValues(alpha: 0.2) : lightColor)
              : (palette.isDark ? palette.card : Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? accentColor : palette.border,
            width: isSelected ? 2.0 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? accentColor.withValues(alpha: 0.12)
                  : palette.shadow.withValues(alpha: 0.04),
              blurRadius: isSelected ? 10 : 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  role == UserRole.parent
                      ? Icons.family_restroom_rounded
                      : Icons.school_rounded,
                  size: 24,
                  color: accentColor,
                ),
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.circle_outlined,
                  size: 18,
                  color: isSelected ? accentColor : palette.textMuted,
                ),
              ],
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? accentColor : palette.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                subtitle,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  color: palette.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
