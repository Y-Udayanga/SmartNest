import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';
import '../../data/models/auth_exception.dart';
import '../../data/models/user_profile_model.dart';
import '../../data/models/user_role.dart';
import '../../data/repositories/auth_repository.dart';
import '../../services/role_navigation_service.dart';
import '../widgets/registration_illustration.dart';
import 'role_selection_screen.dart';

/// Comprehensive, accessible, and beautiful Registration Screen for SmartNest.
/// Provides demonstration mock registration with:
/// - Interactive Role Selection (Parent and Teacher only; Admin restricted)
/// - Required and role-specific form fields with user-friendly validation
/// - Live animated password strength & matching checklist
/// - Non-plaintext session credential handling
/// - Duplicate email rejection
/// - Demonstration confirmation dialog with direct Login or Dashboard routing
class RegisterScreen extends StatefulWidget {
  final bool enableContinuousAnimation;
  final UserRole initialRole;
  final AuthRepository? authRepository;

  const RegisterScreen({
    super.key,
    this.enableContinuousAnimation = true,
    this.initialRole = UserRole.parent,
    this.authRepository,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  // Text Controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _childNameController = TextEditingController();
  final _schoolRefController = TextEditingController();

  // State flags
  UserRole _selectedRole = UserRole.parent;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _acceptedTerms = false;
  bool _isLoading = false;
  AutovalidateMode _autoValidateMode = AutovalidateMode.disabled;
  String? _generalErrorMessage;
  String? _termsErrorMessage;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.initialRole == UserRole.admin
        ? UserRole.parent
        : widget.initialRole;
    _passwordController.addListener(_onPasswordChanged);
    _confirmPasswordController.addListener(_onPasswordChanged);
  }

  void _onPasswordChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _passwordController.removeListener(_onPasswordChanged);
    _confirmPasswordController.removeListener(_onPasswordChanged);
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _childNameController.dispose();
    _schoolRefController.dispose();
    super.dispose();
  }

  // --- Password Strength Checklist Evaluators ---
  bool get _hasMinLength => _passwordController.text.length >= 8;
  bool get _hasLetter => RegExp(r'[a-zA-Z]').hasMatch(_passwordController.text);
  bool get _hasNumber => RegExp(r'[0-9]').hasMatch(_passwordController.text);
  bool get _passwordsMatch =>
      _passwordController.text.isNotEmpty &&
      _passwordController.text == _confirmPasswordController.text;

  bool get _areAllPasswordRequirementsSatisfied =>
      _hasMinLength && _hasLetter && _hasNumber && _passwordsMatch;

  int get _satisfiedCount {
    int count = 0;
    if (_hasMinLength) count++;
    if (_hasLetter) count++;
    if (_hasNumber) count++;
    if (_passwordsMatch) count++;
    return count;
  }

  // --- Registration Submission Flow ---
  Future<void> _handleRegister() async {
    // Dismiss keyboard
    FocusScope.of(context).unfocus();

    setState(() {
      _generalErrorMessage = null;
      _termsErrorMessage = null;
      _autoValidateMode = AutovalidateMode.onUserInteraction;
    });

    // Validate form inputs
    final isFormValid = _formKey.currentState?.validate() ?? false;

    // Validate password checklist
    if (!_areAllPasswordRequirementsSatisfied) {
      setState(() {
        _generalErrorMessage =
            'Please fulfill all password checklist requirements.';
      });
      return;
    }

    // Validate Terms acknowledgement
    if (!_acceptedTerms) {
      setState(() {
        _termsErrorMessage = 'You must accept the Terms and Privacy Policy to create an account.';
      });
      return;
    }

    if (!isFormValid) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final repo = widget.authRepository ?? AuthRepositoryProvider.instance;
      final newUser = await repo.register(
        fullName: _nameController.text.trim(),
        email: _emailController.text.trim(),
        requestedRole: _selectedRole,
        phoneNumber: _phoneController.text.trim(),
        password: _passwordController.text,
        childName: _selectedRole == UserRole.parent
            ? _childNameController.text.trim()
            : null,
        schoolOrInvitationCode: _selectedRole == UserRole.teacher
            ? _schoolRefController.text.trim()
            : null,
        autoSignIn: true,
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      // Show attractive confirmation dialog
      _showSuccessDialog(newUser);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _generalErrorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _generalErrorMessage = 'An unexpected error occurred during registration. Please try again.';
      });
    }
  }

  /// Attractive confirmation dialog matching Prompt 4 requirements
  void _showSuccessDialog(UserProfileModel user) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: AppColors.cardShadow.withValues(alpha: 0.15),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Friendly confirmation badge
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.mintGreenLight,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.secondaryMintGreen,
                        width: 2,
                      ),
                    ),
                    child: const Center(
                      child: Text('🎉', style: TextStyle(fontSize: 34)),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Title & Subtitle
                  Text(
                    'Welcome to SmartNest!',
                    textAlign: TextAlign.center,
                    style: AuthTextStyles.screenHeading(
                      fontSize: 22,
                      color: AppColors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Your account has been created.',
                    textAlign: TextAlign.center,
                    style: AuthTextStyles.description(
                      fontSize: 14.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Demonstration disclaimer badge
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.yellowLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.softYellow,
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: AppColors.yellowDark,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Your account is saved securely. Your preschool administrator must verify your role and link your child or classroom before you can access nursery records.',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              color: AppColors.yellowDark,
                              fontWeight: FontWeight.w500,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Account Summary Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundCream,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Column(
                      children: [
                        _buildSummaryRow('Name', user.fullName),
                        const SizedBox(height: 6),
                        _buildSummaryRow('Email', user.email),
                        const SizedBox(height: 6),
                        _buildSummaryRow('Role', user.role.label),
                        if (user.role == UserRole.parent &&
                            user.linkedChildren.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          _buildSummaryRow('Child', user.linkedChildren.first),
                        ],
                        if (user.role == UserRole.teacher &&
                            user.assignedClassroom != null) ...[
                          const SizedBox(height: 6),
                          _buildSummaryRow(
                            'Classroom',
                            user.assignedClassroom!,
                          ),
                        ],
                        const SizedBox(height: 6),
                        _buildSummaryRow('Status', user.accountStatus),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Action: Go to Dashboard
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.skyBlueDark,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        RoleNavigationService.navigateToRoleDashboard(
                          context,
                          user.role,
                          isVerified: user.isRoleVerified,
                        );
                      },
                      child: Text(
                        user.isRoleVerified
                            ? 'Go to Dashboard'
                            : 'View Verification Status',
                        style: AuthTextStyles.button(
                          color: Colors.white,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Action: Sign In with New Account
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.skyBlueDark,
                        side: const BorderSide(
                          color: AppColors.skyBlueDark,
                          width: 1.4,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () async {
                        await (widget.authRepository ??
                                AuthRepositoryProvider.instance)
                            .logout();
                        if (!mounted || !dialogContext.mounted) return;
                        Navigator.of(dialogContext).pop();
                        RoleNavigationService.navigateToLogin(context);
                      },
                      child: Text(
                        'Sign In with New Account',
                        style: AuthTextStyles.button(
                          color: AppColors.skyBlueDark,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 12.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryText,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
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
          key: const Key('register_back_button'),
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
          child: Form(
            key: _formKey,
            autovalidateMode: _autoValidateMode,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 1. Screen Header
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Join SmartNest',
                    textAlign: TextAlign.center,
                    style: AuthTextStyles.screenHeading(fontSize: 28),
                  ),
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text(
                    "Let's begin a wonderful learning journey together!",
                    textAlign: TextAlign.center,
                    style: AuthTextStyles.description(
                      fontSize: 14.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Friendly Nursery Illustration
                RegistrationIllustration(
                  enableContinuousAnimation: widget.enableContinuousAnimation,
                ),
                const SizedBox(height: 18),

                // Error Banner (if any)
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: _generalErrorMessage != null
                      ? Padding(
                          key: const Key('registration_general_error_banner'),
                          padding: const EdgeInsets.only(bottom: 16.0),
                          child: _buildErrorBanner(_generalErrorMessage!),
                        )
                      : const SizedBox.shrink(
                          key: Key('registration_no_error_placeholder'),
                        ),
                ),

                // 2. Section: Role Selection
                _buildSectionCard(
                  title: 'Requested User Role *',
                  icon: Icons.badge_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select your account type:',
                        style: AuthTextStyles.description(fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildRoleCard(
                              role: UserRole.parent,
                              title: 'Parent',
                              subtitle: 'Family & Child',
                              emoji: '👨‍👩‍👧',
                              accentColor: AppColors.skyBlueDark,
                              lightColor: AppColors.skyBlueLight,
                              isSelected: _selectedRole == UserRole.parent,
                              onTap: () {
                                setState(() {
                                  _selectedRole = UserRole.parent;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildRoleCard(
                              role: UserRole.teacher,
                              title: 'Teacher',
                              subtitle: 'Educator & Class',
                              emoji: '👩‍🏫',
                              accentColor: AppColors.mintGreenDark,
                              lightColor: AppColors.mintGreenLight,
                              isSelected: _selectedRole == UserRole.teacher,
                              onTap: () {
                                setState(() {
                                  _selectedRole = UserRole.teacher;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Restricted Admin notice
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.cardBorder.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.lock_outline_rounded,
                              size: 14,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Administrator accounts require institutional authorization and cannot be registered publicly.',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Explore Roles & Capabilities Button
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const Key('explore_roles_button'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.skyBlueDark,
                            side: BorderSide(
                              color: AppColors.primarySkyBlue.withValues(
                                alpha: 0.45,
                              ),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                          ),
                          onPressed: () async {
                            final chosenRole = await Navigator.of(context)
                                .push<UserRole>(
                                  MaterialPageRoute(
                                    builder: (_) => RoleSelectionScreen(
                                      mode: RoleSelectionMode.registration,
                                      initialRole: _selectedRole,
                                      enableContinuousAnimation:
                                          widget.enableContinuousAnimation,
                                    ),
                                  ),
                                );
                            if (chosenRole != null &&
                                chosenRole != UserRole.admin &&
                                mounted) {
                              setState(() {
                                _selectedRole = chosenRole;
                              });
                            }
                          },
                          icon: const Icon(Icons.explore_outlined, size: 16),
                          label: const Text(
                            'Explore Roles & Capabilities',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // 3. Section: Personal Details
                _buildSectionCard(
                  title: 'Personal Information',
                  icon: Icons.person_outline_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTextField(
                        fieldKey: const Key('name_field'),
                        controller: _nameController,
                        label: 'Full Name *',
                        hint: 'e.g. Kasuni Perera',
                        icon: Icons.person_outline_rounded,
                        textCapitalization: TextCapitalization.words,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Full name is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      _buildTextField(
                        fieldKey: const Key('email_field'),
                        controller: _emailController,
                        label: 'Email Address *',
                        hint: 'e.g. kasuni.perera@example.com',
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Email address is required';
                          }
                          final emailRegex = RegExp(
                            r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
                          );
                          if (!emailRegex.hasMatch(value.trim())) {
                            return 'Please enter a valid email format';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      _buildTextField(
                        fieldKey: const Key('phone_field'),
                        controller: _phoneController,
                        label: 'Phone Number *',
                        hint: 'e.g. +94 77 123 4567',
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Phone number is required';
                          }
                          final digitsOnly = value.replaceAll(
                            RegExp(r'[^0-9]'),
                            '',
                          );
                          if (digitsOnly.length < 7) {
                            return 'Phone number must be at least 7 digits';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // 4. Section: Role-Specific Details (Conditional)
                _buildSectionCard(
                  title: _selectedRole == UserRole.parent
                      ? 'Child Information (Optional)'
                      : 'School & Classroom Reference (Optional)',
                  icon: _selectedRole == UserRole.parent
                      ? Icons.child_care_rounded
                      : Icons.school_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_selectedRole == UserRole.parent) ...[
                        _buildTextField(
                          fieldKey: const Key('child_name_field'),
                          controller: _childNameController,
                          label: "Child's Full Name",
                          hint: 'e.g. Amaya Perera',
                          icon: Icons.child_friendly_rounded,
                          textCapitalization: TextCapitalization.words,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Your administrator will verify and link your child’s student record.',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ] else ...[
                        _buildTextField(
                          fieldKey: const Key('school_ref_field'),
                          controller: _schoolRefController,
                          label: 'Classroom / Nursery Reference',
                          hint: 'e.g. Little Explorers or SN-COLOMBO-2026',
                          icon: Icons.meeting_room_outlined,
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.skyBlueLight.withValues(
                              alpha: 0.5,
                            ),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.primarySkyBlue.withValues(
                                alpha: 0.5,
                              ),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.verified_outlined,
                                size: 16,
                                color: AppColors.skyBlueDark,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'School association requires administrator verification. A self-entered school name does not establish verified teacher permissions.',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 11.5,
                                    color: AppColors.skyBlueDark,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // 5. Section: Security & Password Checklist
                _buildSectionCard(
                  title: 'Security & Password',
                  icon: Icons.lock_outline_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTextField(
                        fieldKey: const Key('password_field'),
                        controller: _passwordController,
                        label: 'Password *',
                        hint: 'Create your password',
                        icon: Icons.lock_outline_rounded,
                        obscureText: _obscurePassword,
                        suffixIcon: IconButton(
                          key: const Key('toggle_password_visibility'),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Password is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      _buildTextField(
                        fieldKey: const Key('confirm_password_field'),
                        controller: _confirmPasswordController,
                        label: 'Confirm Password *',
                        hint: 'Re-enter your password',
                        icon: Icons.lock_reset_rounded,
                        obscureText: _obscureConfirmPassword,
                        suffixIcon: IconButton(
                          key: const Key('toggle_confirm_password_visibility'),
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureConfirmPassword =
                                  !_obscureConfirmPassword;
                            });
                          },
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please confirm your password';
                          }
                          if (value != _passwordController.text) {
                            return 'Passwords do not match';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Friendly Password Strength Checklist
                      _buildPasswordChecklist(),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // 6. Section: Terms and Privacy Acknowledgement
                _buildSectionCard(
                  title: 'Terms & Privacy',
                  icon: Icons.gavel_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        key: const Key('terms_checkbox_row'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          setState(() {
                            _acceptedTerms = !_acceptedTerms;
                            if (_acceptedTerms) {
                              _termsErrorMessage = null;
                            }
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 24,
                                height: 24,
                                child: Checkbox(
                                  key: const Key('terms_checkbox'),
                                  value: _acceptedTerms,
                                  activeColor: AppColors.skyBlueDark,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  onChanged: (val) {
                                    setState(() {
                                      _acceptedTerms = val ?? false;
                                      if (_acceptedTerms) {
                                        _termsErrorMessage = null;
                                      }
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'I have read and agree to SmartNest\'s Terms of Service and Privacy Policy *',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13,
                                    color: AppColors.primaryText,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_termsErrorMessage != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _termsErrorMessage!,
                          style: AuthTextStyles.validationError(fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // 7. Primary "Create Account" Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    key: const Key('create_account_button'),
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
                    onPressed: _isLoading ? null : _handleRegister,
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
                                  Text(
                                    'Create Account',
                                    style: AuthTextStyles.button(
                                      color: Colors.white,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 18,
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 8. Back to Sign In Link
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Already have an account?',
                        style: AuthTextStyles.description(fontSize: 13.5),
                      ),
                      const SizedBox(width: 4),
                      TextButton(
                        key: const Key('sign_in_link_button'),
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
            ),
          ),
        ),
      ),
    );
  }

  // --- Password Checklist UI ---
  Widget _buildPasswordChecklist() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.backgroundCream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Password Requirements',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryText,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$_satisfiedCount / 4 satisfied',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _satisfiedCount == 4
                      ? AppColors.mintGreenDark
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _satisfiedCount / 4.0,
              backgroundColor: AppColors.cardBorder,
              valueColor: AlwaysStoppedAnimation<Color>(
                _satisfiedCount == 4
                    ? AppColors.mintGreenDark
                    : _satisfiedCount >= 2
                    ? AppColors.yellowDark
                    : AppColors.accentPeach,
              ),
              minHeight: 4,
            ),
          ),
          const SizedBox(height: 10),
          _buildChecklistItem(
            keyName: 'req_min_length',
            label: 'At least 8 characters',
            isSatisfied: _hasMinLength,
          ),
          const SizedBox(height: 4),
          _buildChecklistItem(
            keyName: 'req_letter',
            label: 'At least one letter',
            isSatisfied: _hasLetter,
          ),
          const SizedBox(height: 4),
          _buildChecklistItem(
            keyName: 'req_number',
            label: 'At least one number',
            isSatisfied: _hasNumber,
          ),
          const SizedBox(height: 4),
          _buildChecklistItem(
            keyName: 'req_match',
            label: 'Password and confirmation match',
            isSatisfied: _passwordsMatch,
          ),
        ],
      ),
    );
  }

  Widget _buildChecklistItem({
    required String keyName,
    required String label,
    required bool isSatisfied,
  }) {
    return AnimatedContainer(
      key: Key(keyName),
      duration: const Duration(milliseconds: 250),
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Icon(
              isSatisfied
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              key: ValueKey(isSatisfied),
              size: 16,
              color: isSatisfied
                  ? AppColors.mintGreenDark
                  : AppColors.textMuted,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: isSatisfied
                    ? AppColors.mintGreenDark
                    : AppColors.textSecondary,
                fontWeight: isSatisfied ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Role Card Widget ---
  Widget _buildRoleCard({
    required UserRole role,
    required String title,
    required String subtitle,
    required String emoji,
    required Color accentColor,
    required Color lightColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: Key('role_card_${role.name}'),
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? lightColor : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? accentColor : AppColors.cardBorder,
            width: isSelected ? 2.0 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? accentColor.withValues(alpha: 0.12)
                  : AppColors.cardShadow.withValues(alpha: 0.04),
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
                Text(emoji, style: const TextStyle(fontSize: 22)),
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.circle_outlined,
                  size: 18,
                  color: isSelected ? accentColor : AppColors.textMuted,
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
                  color: isSelected ? accentColor : AppColors.primaryText,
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
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Card Container Helper ---
  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                Icon(icon, size: 18, color: AppColors.skyBlueDark),
                const SizedBox(width: 8),
                Text(title, style: AuthTextStyles.formLabel(fontSize: 15)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  // --- Text Field Helper ---
  Widget _buildTextField({
    Key? fieldKey,
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.primaryText,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          key: fieldKey,
          controller: controller,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          obscureText: obscureText,
          style: AuthTextStyles.inputText(fontSize: 14.5),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AuthTextStyles.inputHint(fontSize: 14),
            prefixIcon: Icon(icon, size: 20, color: AppColors.textSecondary),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: AppColors.backgroundCream,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.cardBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.cardBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppColors.skyBlueDark,
                width: 1.6,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.error, width: 1.2),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.error, width: 1.6),
            ),
          ),
          validator: validator,
        ),
      ],
    );
  }

  // --- Error Banner Helper ---
  Widget _buildErrorBanner(String message) {
    return Container(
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
