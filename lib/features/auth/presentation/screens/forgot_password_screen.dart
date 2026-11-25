import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/models/auth_exception.dart';
import '../../data/repositories/auth_repository.dart';
import '../widgets/forgot_password_illustration.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Polished Password Recovery Screen for SmartNest.
/// Demonstrates a safe, complete password recovery workflow:
/// - Screen Header with friendly illustration and title "Forgot Password?"
/// - Email validation with required and format checks
/// - Rate limiting and simulated request handling
/// - Generic confirmation screen avoiding account existence disclosure
/// - Responsive, accessible, pastel-accented design with keyboard-aware scrolling
class ForgotPasswordScreen extends StatefulWidget {
  final bool enableContinuousAnimation;
  final bool simulateErrorOnSubmit;
  final AuthRepository? authRepository;

  const ForgotPasswordScreen({
    super.key,
    this.enableContinuousAnimation = true,
    this.simulateErrorOnSubmit = false,
    this.authRepository,
  });

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  // State flags
  AutovalidateMode _autoValidateMode = AutovalidateMode.disabled;
  bool _isLoading = false;
  bool _isSubmitted = false;
  String? _submittedEmail;
  String? _generalErrorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  // --- Submit Reset Instructions Request ---
  Future<void> _handleSendResetInstructions() async {
    FocusScope.of(context).unfocus();

    setState(() {
      _generalErrorMessage = null;
      _autoValidateMode = AutovalidateMode.onUserInteraction;
    });

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    setState(() => _isLoading = true);

    try {
      final email = _emailController.text.trim();
      final repo = widget.authRepository ?? AuthRepositoryProvider.instance;
      await repo.sendPasswordReset(
        email,
        simulateError: widget.simulateErrorOnSubmit,
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _isSubmitted = true;
        _submittedEmail = email;
        _generalErrorMessage = null;
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _generalErrorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _generalErrorMessage = 'An unexpected error occurred. Please verify your connection and try again.';
      });
    }
  }

  void _resetFormForAnotherRequest() {
    setState(() {
      _isSubmitted = false;
      _submittedEmail = null;
      _generalErrorMessage = null;
      _autoValidateMode = AutovalidateMode.disabled;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          key: const Key('forgot_password_back_button'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: context.palette.textPrimary,
          tooltip: 'Back to Login'.tr(),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: _isSubmitted
                ? _buildConfirmationView(
                    key: const ValueKey('confirmation_view'),
                  )
                : _buildEntryFormView(key: const ValueKey('entry_form_view')),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 1. Initial State: Email Entry Form View
  // ===========================================================================
  Widget _buildEntryFormView({required Key key}) {
    final l10n = AppLocalizations.of(context);
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Screen Header
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            l10n?.forgotPassword ?? 'Forgot Password?',
            textAlign: TextAlign.center,
            style: AuthTextStyles.screenHeading(fontSize: 28),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            "Don't worry! We'll help you find your way back.",
            textAlign: TextAlign.center,
            style: AuthTextStyles.description(
              fontSize: 14.5,
              color: context.palette.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Friendly Recovery Illustration
        ForgotPasswordIllustration(
          enableContinuousAnimation: widget.enableContinuousAnimation,
          isConfirmed: false,
        ),
        const SizedBox(height: 20),

        // Error Feedback Banner
        if (_generalErrorMessage != null) ...[
          _buildErrorBanner(_generalErrorMessage!),
          const SizedBox(height: 18),
        ],

        // Email Entry Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: context.palette.border),
            boxShadow: [
              BoxShadow(
                color: context.palette.shadow.withValues(alpha: 0.04),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Form(
            key: _formKey,
            autovalidateMode: _autoValidateMode,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n?.emailLabel ?? 'Email Address',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  key: const Key('forgot_password_email_field'),
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  style: AuthTextStyles.inputText(fontSize: 14.5),
                  decoration: InputDecoration(
                    hintText: l10n?.emailHint ?? 'Enter your email address',
                    hintStyle: AuthTextStyles.inputHint(fontSize: 14),
                    prefixIcon:  Icon(
                      Icons.mail_outline_rounded,
                      color: context.palette.textSecondary,
                      size: 20,
                    ),
                    filled: true,
                    fillColor: context.palette.background,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide:  BorderSide(color: context.palette.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide:  BorderSide(color: context.palette.border),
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
                        color: AppColors.error,
                        width: 1.2,
                      ),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: AppColors.error,
                        width: 1.6,
                      ),
                    ),
                  ),
                  validator: (value) {
                    final trimmed = value?.trim() ?? '';
                    if (trimmed.isEmpty) {
                      return 'Please enter your email address';
                    }
                    final emailRegex = RegExp(
                      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
                    );
                    if (!emailRegex.hasMatch(trimmed)) {
                      return 'Please enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  'Enter the email address registered with your SmartNest account.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: context.palette.textSecondary,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 20),

                // Submit Button: "Send Reset Instructions"
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    key: const Key('send_reset_instructions_button'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.skyBlueDark,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _isLoading ? null : _handleSendResetInstructions,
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
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.send_rounded,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    l10n?.sendResetLink ?? 'Send Reset Instructions',
                                    style: AuthTextStyles.button(
                                      color: Colors.white,
                                      fontSize: 15.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Navigation back to Login link
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Remember your password?',
                style: AuthTextStyles.description(fontSize: 13.5),
              ),
              const SizedBox(width: 4),
              TextButton(
                key: const Key('back_to_login_link_button'),
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Sign In',
                  style: AuthTextStyles.formLabel(
                    color: AppColors.skyBlueDark,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // ===========================================================================
  // 2. Secondary State: Confirmation View
  // ===========================================================================
  Widget _buildConfirmationView({required Key key}) {
    final l10n = AppLocalizations.of(context);
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Title & Subtitle
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Request Received!',
            textAlign: TextAlign.center,
            style: AuthTextStyles.screenHeading(fontSize: 28),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            'Password recovery instructions are on their way.',
            textAlign: TextAlign.center,
            style: AuthTextStyles.description(
              fontSize: 14.5,
              color: context.palette.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Friendly Envelope Illustration
        ForgotPasswordIllustration(
          enableContinuousAnimation: widget.enableContinuousAnimation,
          isConfirmed: true,
        ),
        const SizedBox(height: 20),

        // Confirmation Card with Suggested Demonstration Disclaimer
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: context.palette.border),
            boxShadow: [
              BoxShadow(
                color: context.palette.shadow.withValues(alpha: 0.04),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Target email badge
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: context.palette.mintTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.mintGreenDark,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Destination Email',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11.5,
                            color: context.palette.textSecondary,
                          ),
                        ),
                        Text(
                          _submittedEmail ?? 'your registered email',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.palette.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
               Divider(height: 1, color: context.palette.border),
              const SizedBox(height: 14),

              // Required Demonstration Message
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.palette.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.palette.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: AppColors.skyBlueDark,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'If an account exists for this email address, password reset instructions will be sent to it.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          color: context.palette.textPrimary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Explanation that no actual email was sent
              Text(
                'Check your inbox and spam folder. Use the secure link in the email to choose a new password.',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  color: context.palette.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Primary Action: Return to Login
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            key: const Key('return_to_login_button'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.skyBlueDark,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.arrow_back_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n?.backToLogin ?? 'Return to Login',
                    style: AuthTextStyles.button(
                      color: Colors.white,
                      fontSize: 15.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Secondary Action: Send to another email
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton(
            key: const Key('reset_another_email_button'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.skyBlueDark,
              side: const BorderSide(color: AppColors.skyBlueDark, width: 1.4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: _resetFormForAnotherRequest,
            child: Text(
              'Request for Another Email',
              style: AuthTextStyles.button(
                color: AppColors.skyBlueDark,
                fontSize: 14,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Optional Demo Reset Flow: Accordion / Panel
        const SizedBox(height: 20),
      ],
    );
  }

  // ===========================================================================
  // 3. Optional Demo-Only Password Reset Flow
  // ===========================================================================
  Widget _buildErrorBanner(String message) {
    return Container(
      key: const Key('forgot_password_error_banner'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFEF4444),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                color: Color(0xFFB91C1C),
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
