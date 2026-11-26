import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';
import '../../data/models/auth_exception.dart';
import '../../data/models/user_profile_model.dart';
import '../../data/models/user_role.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../../services/auth_session_controller.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Available preset avatars for preschool community members
const List<String> kPresetAvatars = [
  '👩‍👧',
  '👨‍👦',
  '👩‍🏫',
  '👨‍🏫',
  '🏛️',
  '🌟',
  '🐻',
  '🦉',
  '🎨',
  '🌈',
  '🚀',
  '🌻',
];

/// Dedicated, accessible Edit Profile view for SmartNest mock accounts.
/// Allows editing:
/// - Full Name (with required validation)
/// - Phone Number (with phone format validation)
/// - Preset avatar selection and reset
/// - Non-sensitive personal preferences (language, notification alerts)
/// - Optional demo email update with uniqueness validation
/// Strictly locks immutable attributes (ID, Role, Permissions, Nursery).
class EditProfileScreen extends StatefulWidget {
  final UserProfileModel? initialProfile;
  final AuthRepository? authRepository;

  const EditProfileScreen({
    super.key,
    this.initialProfile,
    this.authRepository,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  AuthRepository get _repo =>
      widget.authRepository ?? AuthRepositoryProvider.instance;

  late final UserProfileModel _originalUser;
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;

  late String _selectedAvatarEmoji;
  late String _selectedLanguage;
  late bool _pushNotifications;
  late bool _activityAlerts;

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _originalUser =
        widget.initialProfile ??
        (widget.authRepository?.currentUser ??
            AuthSessionController.instance.currentUser) ??
        MockAuthRepository.demoParent;

    _nameController = TextEditingController(text: _originalUser.fullName);
    _phoneController = TextEditingController(text: _originalUser.phoneNumber);
    _emailController = TextEditingController(text: _originalUser.email);

    _selectedAvatarEmoji = _originalUser.avatarEmoji;
    _selectedLanguage = _originalUser.preferredLanguage;
    _pushNotifications = _originalUser.pushNotificationsEnabled;
    _activityAlerts = _originalUser.activityAlertsEnabled;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  bool get _hasUnsavedChanges {
    return _nameController.text.trim() != _originalUser.fullName ||
        _phoneController.text.trim() != _originalUser.phoneNumber ||
        _emailController.text.trim().toLowerCase() !=
            _originalUser.email.toLowerCase() ||
        _selectedAvatarEmoji != _originalUser.avatarEmoji ||
        _selectedLanguage != _originalUser.preferredLanguage ||
        _pushNotifications != _originalUser.pushNotificationsEnabled ||
        _activityAlerts != _originalUser.activityAlertsEnabled;
  }

  Future<bool> _confirmDiscardChanges() async {
    if (!_hasUnsavedChanges) return true;

    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('unsaved_changes_dialog'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Discard Unsaved Changes?',
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: const Text(
          'You have unsaved edits. Are you sure you want to discard your changes and leave?',
          style: TextStyle(fontFamily: 'Inter', fontSize: 13.5),
        ),
        actions: [
          TextButton(
            key: const Key('keep_editing_button'),
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Keep Editing'.tr()),
          ),
          ElevatedButton(
            key: const Key('confirm_discard_button'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Discard'.tr()),
          ),
        ],
      ),
    );

    return discard ?? false;
  }

  Future<void> _handleSave() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final updated =
          await (widget.authRepository == null
              ? AuthSessionController.instance.updateProfile
              : _repo.updateProfile)(
            fullName: _nameController.text.trim(),
            phoneNumber: _phoneController.text.trim(),
            email: _emailController.text.trim(),
            avatarEmoji: _selectedAvatarEmoji,
            preferredLanguage: _selectedLanguage,
            pushNotificationsEnabled: _pushNotifications,
            activityAlertsEnabled: _activityAlerts,
          );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.mintGreenDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Row(
            children: const [
              Icon(
                Icons.check_circle_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Profile updated successfully!',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

      Navigator.of(context).pop(updated);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            'An error occurred while saving your profile. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _confirmDiscardChanges();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: context.palette.background,
        appBar: AppBar(
          backgroundColor: context.palette.card,
          elevation: 0,
          leading: IconButton(
            key: const Key('edit_profile_back_button'),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            color: context.palette.textPrimary,
            tooltip: 'Back'.tr(),
            onPressed: () async {
              final shouldPop = await _confirmDiscardChanges();
              if (shouldPop && context.mounted) {
                Navigator.of(context).pop();
              }
            },
          ),
          title: Text(
            'Edit Profile',
            style: AuthTextStyles.sectionTitle(fontSize: 18),
          ),
          centerTitle: true,
          actions: [
            TextButton(
              key: const Key('cancel_edit_button'),
              onPressed: () async {
                final shouldPop = await _confirmDiscardChanges();
                if (shouldPop && context.mounted) {
                  Navigator.of(context).pop();
                }
              },
              child:  Text(
                'Cancel',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: context.palette.textSecondary,
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: 20.0,
              vertical: 16.0,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Avatar Customization Header
                  _buildAvatarSection(),
                  const SizedBox(height: 18),

                  if (_errorMessage != null) ...[
                    _buildErrorBanner(_errorMessage!),
                    const SizedBox(height: 16),
                  ],

                  // Editable Information Section
                  _buildEditableFieldsSection(),
                  const SizedBox(height: 18),

                  // Non-Sensitive Personal Preferences
                  _buildPreferencesSection(),
                  const SizedBox(height: 18),

                  // Immutable Account Details Section
                  _buildImmutableFieldsSection(),
                  const SizedBox(height: 24),

                  // Save Changes Action Button
                  _buildSaveButton(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarSection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: context.palette.shadow.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        children: [
          // Current Avatar Preview
          Center(
            child: Stack(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: _originalUser.role.badgeBackground,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _originalUser.role.badgeColor.withValues(
                        alpha: 0.6,
                      ),
                      width: 2.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      _selectedAvatarEmoji,
                      style: const TextStyle(fontSize: 42),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: AppColors.skyBlueDark,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.palette_outlined,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          Text(
            'Choose Preset Avatar',
            style: AuthTextStyles.formLabel(fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            'Select a friendly preschool character for your profile',
            style: AuthTextStyles.description(fontSize: 12),
          ),
          const SizedBox(height: 12),

          // Preset Avatars Grid
          Wrap(
            key: const Key('avatar_picker_grid'),
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: kPresetAvatars.map((emoji) {
              final isSelected = _selectedAvatarEmoji == emoji;
              return InkWell(
                key: Key('avatar_option_$emoji'),
                onTap: () {
                  setState(() {
                    _selectedAvatarEmoji = emoji;
                  });
                },
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? context.palette.skyTint
                        : context.palette.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.skyBlueDark
                          : context.palette.border,
                      width: isSelected ? 2.0 : 1.0,
                    ),
                  ),
                  child: Center(
                    child: Text(emoji, style: const TextStyle(fontSize: 22)),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),

          // Avatar Action Options: Reset to Default (Remove custom avatar) or Revert
          Wrap(
            spacing: 8,
            alignment: WrapAlignment.center,
            children: [
              TextButton.icon(
                key: const Key('reset_default_avatar_button'),
                onPressed: () {
                  final roleDefaultEmoji = _originalUser.role == UserRole.parent
                      ? '👩‍👧'
                      : (_originalUser.role == UserRole.teacher
                            ? '👩‍🏫'
                            : '🏛️');
                  setState(() {
                    _selectedAvatarEmoji = roleDefaultEmoji;
                  });
                },
                icon:  Icon(
                  Icons.refresh_rounded,
                  size: 15,
                  color: context.palette.textSecondary,
                ),
                label:  Text(
                  'Reset to Default Avatar',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: context.palette.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (_selectedAvatarEmoji != _originalUser.avatarEmoji)
                TextButton.icon(
                  key: const Key('reset_previous_avatar_button'),
                  onPressed: () {
                    setState(() {
                      _selectedAvatarEmoji = _originalUser.avatarEmoji;
                    });
                  },
                  icon:  Icon(
                    Icons.restart_alt_rounded,
                    size: 15,
                    color: context.palette.textSecondary,
                  ),
                  label:  Text(
                    'Revert to Saved Avatar',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: context.palette.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEditableFieldsSection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: [
          BoxShadow(
            color: context.palette.shadow.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children:  [
              Icon(
                Icons.badge_outlined,
                size: 18,
                color: AppColors.skyBlueDark,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Personal Information',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: context.palette.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Full Name
          Text('Full Name *'.tr(), style: AuthTextStyles.formLabel(fontSize: 13.5)),
          const SizedBox(height: 6),
          TextFormField(
            key: const Key('edit_name_field'),
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: 'Enter your full name',
              prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
              filled: true,
              fillColor: context.palette.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:  BorderSide(color: context.palette.border),
              ),
            ),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Full name is required';
              }
              if (val.trim().length > 50) {
                return 'Full name cannot exceed 50 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Phone Number
          Text(
            'Phone Number *'.tr(),
            style: AuthTextStyles.formLabel(fontSize: 13.5),
          ),
          const SizedBox(height: 6),
          TextFormField(
            key: const Key('edit_phone_field'),
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              hintText: 'e.g. +94 77 123 4567',
              prefixIcon: const Icon(Icons.phone_outlined, size: 20),
              filled: true,
              fillColor: context.palette.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:  BorderSide(color: context.palette.border),
              ),
            ),
            validator: (val) {
              final trimmed = val?.trim() ?? '';
              if (trimmed.isEmpty) {
                return 'Phone number is required';
              }
              final phoneDigits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
              if (phoneDigits.length < 7) {
                return 'Please enter a valid phone number (at least 7 digits)';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Email Address (clearly labeled demo editable)
          Text(
            'Email Address'.tr(),
            style: AuthTextStyles.formLabel(fontSize: 13.5),
          ),
          const SizedBox(height: 4),
          Text(
            'Contact your administrator if your sign-in email needs to change.',
            style: AuthTextStyles.description(fontSize: 11.5),
          ),
          const SizedBox(height: 6),
          TextFormField(
            key: const Key('edit_email_field'),
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              hintText: 'e.g. name@example.com',
              prefixIcon: const Icon(Icons.mail_outline_rounded, size: 20),
              filled: true,
              fillColor: context.palette.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:  BorderSide(color: context.palette.border),
              ),
            ),
            validator: (val) {
              final trimmed = val?.trim() ?? '';
              if (trimmed.isEmpty) {
                return 'Email is required';
              }
              final emailRegex = RegExp(r'^[\w\.\-]+@[\w\-]+\.[a-zA-Z]{2,}$');
              if (!emailRegex.hasMatch(trimmed)) {
                return 'Please enter a valid email address';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPreferencesSection() {
    return Container(
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: [
          BoxShadow(
            color: context.palette.shadow.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children:  [
                  Icon(
                    Icons.tune_rounded,
                    size: 18,
                    color: AppColors.skyBlueDark,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Personal Preferences',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: context.palette.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Preferred Language
              Text(
                'Preferred Language',
                style: AuthTextStyles.formLabel(fontSize: 13.5),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                key: const Key('edit_language_dropdown'),
                isExpanded: true,
                initialValue: _selectedLanguage,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: context.palette.background,
                  prefixIcon: const Icon(Icons.language_rounded, size: 20),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:  BorderSide(color: context.palette.border),
                  ),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'English',
                    child: Text('English (UK/Global)'),
                  ),
                  DropdownMenuItem(
                    value: 'Sinhala',
                    child: Text('සිංහල (Sinhala)'),
                  ),
                  DropdownMenuItem(
                    value: 'Tamil',
                    child: Text('தமிழ் (Tamil)'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedLanguage = val);
                  }
                },
              ),
              const SizedBox(height: 14),

              // Push Notifications switch
              SwitchListTile(
                key: const Key('edit_push_notifications_switch'),
                contentPadding: EdgeInsets.zero,
                activeTrackColor: AppColors.primarySkyBlue,
                activeThumbColor: AppColors.skyBlueDark,
                title: const Text(
                  'Push Notifications',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle:  Text(
                  'Receive updates regarding daily attendance, logs, and events',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: context.palette.textSecondary,
                  ),
                ),
                value: _pushNotifications,
                onChanged: (val) => setState(() => _pushNotifications = val),
              ),
               Divider(height: 1, color: context.palette.border),

              // Activity alerts switch
              SwitchListTile(
                key: const Key('edit_activity_alerts_switch'),
                contentPadding: EdgeInsets.zero,
                activeTrackColor: AppColors.primarySkyBlue,
                activeThumbColor: AppColors.skyBlueDark,
                title: const Text(
                  'Daily Activity Alerts',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle:  Text(
                  'Receive tailored nursery insights and daily progress summaries',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: context.palette.textSecondary,
                  ),
                ),
                value: _activityAlerts,
                onChanged: (val) => setState(() => _activityAlerts = val),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImmutableFieldsSection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.palette.background.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children:  [
              Icon(
                Icons.lock_outline_rounded,
                size: 16,
                color: context.palette.textMuted,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'System & Security Attributes (Immutable)',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: context.palette.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          _buildImmutableRow('User Identifier', _originalUser.id),
           Divider(height: 14, color: context.palette.border),

          _buildImmutableRow('Account Role', _originalUser.role.label),
           Divider(height: 14, color: context.palette.border),

          _buildImmutableRow(
            'Nursery Association',
            _originalUser.nurseryInfo ??
                'SmartNest Early Learning Centre - Colombo',
          ),
           Divider(height: 14, color: context.palette.border),

          _buildImmutableRow('Permissions', 'Role-Managed Access Policy'),
        ],
      ),
    );
  }

  Widget _buildImmutableRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style:  TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: context.palette.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: context.palette.card,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: context.palette.border.withValues(alpha: 0.7),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                 Icon(
                  Icons.lock_rounded,
                  size: 11,
                  color: context.palette.textMuted,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    value,
                    style:  TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.palette.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFEF4444),
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                color: Color(0xFFB91C1C),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        key: const Key('save_profile_button'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.skyBlueDark,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: _isLoading ? null : _handleSave,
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
                children: const [
                  Icon(Icons.save_outlined, size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Save Profile',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
