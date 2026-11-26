import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/user_role.dart';
import '../../data/repositories/auth_repository.dart';
import '../screens/pending_role_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Client-side Role Guard for conditional rendering and navigation protection.
///
/// IMPORTANT ARCHITECTURAL RULE:
/// Role guards are UX-convenience controls to present appropriate navigation flows.
/// They are NEVER a security boundary. True security and tenant isolation are
/// strictly enforced by Firebase Firestore Security Rules and Cloud Functions.
class RoleGuard extends StatelessWidget {
  final Set<UserRole> allowedRoles;
  final bool requireVerifiedClaims;
  final Widget child;
  final Widget? fallback;
  final AuthRepository? authRepository;

  const RoleGuard({
    super.key,
    required this.allowedRoles,
    required this.child,
    this.requireVerifiedClaims = true,
    this.fallback,
    this.authRepository,
  });

  @override
  Widget build(BuildContext context) {
    final repo = authRepository ?? AuthRepositoryProvider.instance;
    final user = repo.currentUser;

    // 1. Not signed in
    if (user == null) {
      return fallback ?? _buildUnauthorizedView('Sign In Required');
    }

    // 2. Unverified or missing custom claims quarantine
    if (requireVerifiedClaims && !user.isRoleVerified) {
      return fallback ?? PendingRoleScreen(authRepository: repo);
    }

    // 3. Role authorization check
    if (!allowedRoles.contains(user.role)) {
      return fallback ??
          _buildUnauthorizedView(
            'Access Restricted: ${user.role.label}s cannot access this area.',
          );
    }

    // 4. Authorized
    return child;
  }

  Widget _buildUnauthorizedView(String message) {
    return Scaffold(
      backgroundColor: SmartNestPalette.active.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.gpp_bad_rounded,
                size: 54,
                color: AppColors.error,
              ),
              const SizedBox(height: 16),
               Text(
                'Access Denied'.tr(),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: SmartNestPalette.active.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style:  TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  color: SmartNestPalette.active.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
