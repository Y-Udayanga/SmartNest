import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/repositories/auth_repository.dart';
import '../../services/role_navigation_service.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Screen displayed when an authenticated user has an unverified, missing,
/// or malformed role claim.
///
/// Strictly blocks access to protected Parent, Teacher, and Admin dashboards
/// until a preschool administrator assigns server-authoritative custom claims.
class PendingRoleScreen extends StatefulWidget {
  final AuthRepository? authRepository;

  const PendingRoleScreen({super.key, this.authRepository});

  @override
  State<PendingRoleScreen> createState() => _PendingRoleScreenState();
}

class _PendingRoleScreenState extends State<PendingRoleScreen> {
  bool _isChecking = false;
  String? _statusFeedback;

  AuthRepository get _repo =>
      widget.authRepository ?? AuthRepositoryProvider.instance;

  bool _redirecting = false;

  @override
  void initState() {
    super.initState();
    _repo.addListener(_onAccountChanged);
  }

  void _onAccountChanged() {
    if (!mounted || _redirecting) return;
    if (_repo.isLoggedIn && _repo.currentUser != null) {
      final user = _repo.currentUser!;
      _redirecting = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _repo.isLoggedIn && _repo.currentUser?.id == user.id) {
          RoleNavigationService.navigateToRoleDashboard(
            context,
            user.role,
          );
        }
      });
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _repo.removeListener(_onAccountChanged);
    super.dispose();
  }

  Future<void> _checkVerificationStatus() async {
    setState(() {
      _isChecking = true;
      _statusFeedback = null;
    });

    try {
      final state = await _repo.refreshSession();
      if (!mounted) return;

      if (_redirecting) return;
      if (state.isAuthenticated && state.currentUser != null) {
        // User has been granted verified claims!
        RoleNavigationService.navigateToRoleDashboard(
          context,
          state.currentUser!.role,
          isVerified: true,
        );
        return;
      }

      setState(() {
        _isChecking = false;
        _statusFeedback = 'Account is still pending administrator authorization. Please contact your school.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isChecking = false;
        _statusFeedback =
            'Could not verify status. Please check your internet connection.';
      });
    }
  }

  Future<void> _handleSignOut() async {
    await _repo.logout();
    if (!mounted) return;
    RoleNavigationService.navigateToLogin(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = _repo.currentUser;

    return Scaffold(
      backgroundColor: context.palette.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Icon Header
                  Center(
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        color: context.palette.peachTint,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.accentPeach,
                          width: 2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x14273449),
                            blurRadius: 16,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.hourglass_empty_rounded,
                        size: 48,
                        color: AppColors.peachDark,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Title & Subtitle
                  Text(
                    l10n?.pendingApprovalTitle ?? 'Authorization Pending',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: context.palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n?.pendingApprovalMessage ??
                        'Your account has been registered, but a verified preschool role has not yet been assigned.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: context.palette.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Status details card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: context.palette.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: context.palette.border),
                      boxShadow:  [
                        BoxShadow(
                          color: context.palette.shadow,
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: context.palette.peachTint,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Role Status: Unverified',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.peachDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (user != null) ...[
                          _buildDetailRow('Account Name', user.fullName),
                          const SizedBox(height: 8),
                          _buildDetailRow('Email', user.email),
                          const SizedBox(height: 8),
                        ],
                        _buildDetailRow(
                          'Protected Access',
                          'Blocked until verified by school administrator',
                        ),
                        const Divider(height: 24),
                         Text(
                          'For child privacy and security, access to classroom feeds, attendance, and student developmental records requires administrator-verified custom claims.',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.palette.textMuted,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  if (_statusFeedback != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: context.palette.peachTint,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.accentPeach),
                      ),
                      child: Text(
                        _statusFeedback!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.peachDark,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Check Status Button
                  ElevatedButton(
                    onPressed: _isChecking ? null : _checkVerificationStatus,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.skyBlueDark,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isChecking
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            l10n?.checkApprovalStatus ?? 'Check Authorization Status',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),

                  // Sign Out Button
                  OutlinedButton(
                    onPressed: _handleSignOut,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.palette.textPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side:  BorderSide(color: context.palette.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(l10n?.signOut ?? 'Sign Out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style:  TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: context.palette.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style:  TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.palette.textPrimary,
          ),
        ),
      ],
    );
  }
}
