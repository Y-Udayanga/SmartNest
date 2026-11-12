import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';
import '../../data/models/auth_exception.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../widgets/forgot_password_illustration.dart';

/// Polished Password Recovery Screen for SmartNest.
/// Demonstrates a safe, complete password recovery workflow:
/// - Screen Header with friendly illustration and title "Forgot Password?"
/// - Email validation with required and format checks
/// - Rate limiting and simulated request handling
/// - Generic confirmation screen avoiding account existence disclosure
/// - Explicitly labeled demo-only password reset for mock testing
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

  // Optional Demo Quick Reset Flow state
  bool _showDemoResetPanel = false;
  final _demoNewPasswordController = TextEditingController();
  bool _obscureDemoPassword = true;
  bool _isDemoResetting = false;
  String? _demoResetSuccessMessage;
  String? _demoResetErrorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _demoNewPasswordController.dispose();
    super.dispose();
  }

  // --- Password Strength Evaluators for Demo Reset Flow ---
  bool get _demoPassMinLength => _demoNewPasswordController.text.length >= 8;
  bool get _demoPassHasLetter =>
      RegExp(r'[a-zA-Z]').hasMatch(_demoNewPasswordController.text);
  bool get _demoPassHasNumber =>
      RegExp(r'[0-9]').hasMatch(_demoNewPasswordController.text);
  bool get _isDemoPassValid =>
      _demoPassMinLength && _demoPassHasLetter && _demoPassHasNumber;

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

  // --- Optional Demo Reset Action ---
  Future<void> _handleExecuteDemoReset() async {
    final email = _submittedEmail ?? _emailController.text.trim();
    if (email.isEmpty) {
      setState(() {
        _demoResetErrorMessage = 'Please specify a mock account email.';
      });
      return;
    }

    if (!_isDemoPassValid) {
      setState(() {
        _demoResetErrorMessage = 'Please ensure the new password is at least 8 characters with a letter and a number.';
      });
      return;
    }

    setState(() {
      _isDemoResetting = true;
      _demoResetErrorMessage = null;
      _demoResetSuccessMessage = null;
    });

    try {
      await MockAuthRepository.instance.resetDemoPassword(
        email: email,
        newPassword: _demoNewPasswordController.text,
      );

      if (!mounted) return;

      setState(() {
        _isDemoResetting = false;
        _demoResetSuccessMessage =
            'Demo password for "$email" updated for this session! You can now sign in using your new password.';
        _demoNewPasswordController.clear();
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isDemoResetting = false;
        _demoResetErrorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isDemoResetting = false;
        _demoResetErrorMessage = 'Unable to update demo password.';
      });
    }
  }

  void _resetFormForAnotherRequest() {
    setState(() {
      _isSubmitted = false;
      _submittedEmail = null;
      _generalErrorMessage = null;
      _autoValidateMode = AutovalidateMode.disabled;
      _showDemoResetPanel = false;
      _demoResetSuccessMessage = null;
      _demoResetErrorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          key: const Key('forgot_password_back_button'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: AppColors.primaryText,
          tooltip: 'Back to Login',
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
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Screen Header
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Forgot Password?',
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
              color: AppColors.textSecondary,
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
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.cardBorder),
            boxShadow: [
              BoxShadow(
                color: AppColors.cardShadow.withValues(alpha: 0.04),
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
                  'Email Address',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryText,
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
                    hintText: 'e.g. parent@smartnest.demo',
                    hintStyle: AuthTextStyles.inputHint(fontSize: 14),
                    prefixIcon: const Icon(
                      Icons.mail_outline_rounded,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                    filled: true,
                    fillColor: AppColors.backgroundCream,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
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
                    color: AppColors.textSecondary,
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
                                    'Send Reset Instructions',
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
              color: AppColors.textSecondary,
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
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.cardBorder),
            boxShadow: [
              BoxShadow(
                color: AppColors.cardShadow.withValues(alpha: 0.04),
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
                      color: AppColors.mintGreenLight,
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
                            color: AppColors.textSecondary,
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
                            color: AppColors.primaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: AppColors.cardBorder),
              const SizedBox(height: 14),

              // Required Demonstration Message
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.backgroundCream,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorder),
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
                        'This is a SmartNest demonstration. In the full application, password reset instructions would be sent to your registered email address.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          color: AppColors.primaryText,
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
                'No real-world email was dispatched and no production credentials were altered. Demonstration security policies protect account privacy.',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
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
                    'Return to Login',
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
        _buildDemoResetAccordion(),
        const SizedBox(height: 20),
      ],
    );
  }

  // ===========================================================================
  // 3. Optional Demo-Only Password Reset Flow
  // ===========================================================================
  Widget _buildDemoResetAccordion() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _showDemoResetPanel
              ? AppColors.peachDark.withValues(alpha: 0.5)
              : AppColors.cardBorder,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            key: const Key('toggle_demo_reset_accordion'),
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              setState(() {
                _showDemoResetPanel = !_showDemoResetPanel;
              });
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  const Text('🧪', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Demo Testing: Instant Mock Password Reset',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryText,
                          ),
                        ),
                        Text(
                          'Session-only helper for verifying mock logins',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _showDemoResetPanel
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (_showDemoResetPanel) ...[
            const Divider(height: 1, color: AppColors.cardBorder),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.peachLight.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.science_outlined,
                          size: 16,
                          color: AppColors.peachDark,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Operates strictly in memory on mock accounts. Does not imply a real account password has been updated.',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11.5,
                              color: AppColors.peachDark,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  Text(
                    'Target Mock Account: ${_submittedEmail ?? _emailController.text.trim()}',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // New Mock Password
                  TextFormField(
                    key: const Key('demo_new_password_field'),
                    controller: _demoNewPasswordController,
                    obscureText: _obscureDemoPassword,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Enter new demo password',
                      hintStyle: AuthTextStyles.inputHint(fontSize: 13.5),
                      prefixIcon: const Icon(
                        Icons.lock_reset_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureDemoPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscureDemoPassword = !_obscureDemoPassword;
                          });
                        },
                      ),
                      filled: true,
                      fillColor: AppColors.backgroundCream,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.cardBorder,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Checklist mini
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _buildCheckTag('8+ chars', _demoPassMinLength),
                      _buildCheckTag('Letter', _demoPassHasLetter),
                      _buildCheckTag('Number', _demoPassHasNumber),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (_demoResetErrorMessage != null) ...[
                    Text(
                      _demoResetErrorMessage!,
                      style: AuthTextStyles.validationError(fontSize: 11.5),
                    ),
                    const SizedBox(height: 8),
                  ],

                  if (_demoResetSuccessMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.mintGreenLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _demoResetSuccessMessage!,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: AppColors.mintGreenDark,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],

                  // Button to set demo password
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton(
                      key: const Key('execute_demo_reset_button'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.peachDark,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _isDemoResetting
                          ? null
                          : _handleExecuteDemoReset,
                      child: _isDemoResetting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Update Mock Password',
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
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCheckTag(String label, bool isSatisfied) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isSatisfied
            ? AppColors.mintGreenLight
            : AppColors.cardBorder.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSatisfied ? Icons.check_circle_rounded : Icons.circle_outlined,
            size: 12,
            color: isSatisfied ? AppColors.mintGreenDark : AppColors.textMuted,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: isSatisfied
                  ? AppColors.mintGreenDark
                  : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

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
