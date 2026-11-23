import 'package:flutter/material.dart';

import '../data/models/auth_state.dart';
import '../presentation/screens/login_placeholder_screen.dart';
import '../presentation/screens/onboarding_placeholder_screen.dart';
import '../presentation/screens/pending_role_screen.dart';
import 'role_navigation_service.dart';

/// Handles the initial startup decision flow and smooth route transition.
/// Strictly implements startup and security rules:
/// 1. First launch with no session -> Onboarding
/// 2. Returning unauthenticated user -> Login
/// 3. Authenticated session with unverified/pending role -> PendingRoleScreen (protected screens blocked)
/// 4. Returning authenticated verified user -> Appropriate role dashboard
class StartupRoutingHandler {
  /// Determines the destination widget based on onboarding and auth state
  static Widget resolveDestination(AuthState state) {
    if (state.isPendingRole ||
        (state.currentUser != null && !state.currentUser!.isRoleVerified)) {
      return const PendingRoleScreen();
    } else if (state.isAuthenticated && state.currentUser != null) {
      return RoleNavigationService.getDestinationForRole(
        state.currentUser!.role,
        isVerified: state.currentUser!.isRoleVerified,
      );
    } else if (state.hasCompletedOnboarding) {
      return const LoginPlaceholderScreen();
    } else {
      return const OnboardingPlaceholderScreen();
    }
  }

  /// Executes smooth exit transition from splash screen to target destination,
  /// clearing the splash screen from backstack so back button cannot return to splash.
  static void navigateFromSplash(
    BuildContext context,
    AuthState state, {
    Duration transitionDuration = const Duration(milliseconds: 550),
  }) {
    if (!context.mounted) return;

    final destination = resolveDestination(state);

    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final fadeAnimation = CurvedAnimation(
            parent: animation,
            curve: Curves.easeInOut,
          );
          final scaleAnimation = Tween<double>(begin: 0.96, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          );

          return FadeTransition(
            opacity: fadeAnimation,
            child: ScaleTransition(scale: scaleAnimation, child: child),
          );
        },
        transitionDuration: transitionDuration,
      ),
      (route) => false,
    );
  }
}
