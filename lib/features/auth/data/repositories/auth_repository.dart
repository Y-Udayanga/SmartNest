import '../../../../core/config/dashboard_data_policy.dart';

import 'package:flutter/foundation.dart';

import '../models/auth_state.dart';
import '../models/user_profile_model.dart';
import '../models/user_role.dart';
import 'mock_auth_repository.dart';

/// Contract for SmartNest Authentication Repositories.
/// Implemented by both:
/// - [MockAuthRepository] (for local offline UI previews & deterministic widget tests)
/// - [FirebaseAuthRepository] (for live Firebase Authentication, Custom Claims, and Firestore sync)
abstract class AuthRepository implements Listenable {
  /// Current authentication state
  AuthState get state;

  /// Current authenticated user profile, or null if unauthenticated
  UserProfileModel? get currentUser;

  /// True if current user has a valid verified role session
  bool get isLoggedIn;

  /// Whether onboarding was completed on this device
  bool get hasCompletedOnboarding;

  /// Stream of authentication state transitions:
  /// initializing, unauthenticated, authenticating, authenticated, pendingRole, error.
  Stream<AuthState> get authStateStream;

  /// Stream of user profile changes
  Stream<UserProfileModel?> get userProfileStream;

  /// Stream of decoded token custom claims
  Stream<Map<String, dynamic>?> get tokenClaimsStream;

  /// Initialize authentication session on startup
  Future<AuthState> initialize({
    bool simulateError = false,
    Duration delay = const Duration(milliseconds: 1400),
  });

  /// Mark onboarding completed
  void completeOnboarding();

  /// Sign in with email and password
  Future<UserProfileModel> login(
    String email,
    String password, {
    Duration delay = const Duration(milliseconds: 800),
  });

  /// Quick sign-in as a specific demo role
  Future<UserProfileModel> demoLoginAsRole(
    UserRole role, {
    Duration delay = const Duration(milliseconds: 600),
  });

  /// Register a new account
  Future<UserProfileModel> register({
    required String fullName,
    required String email,
    required UserRole requestedRole,
    required String phoneNumber,
    required String password,
    String? childName,
    String? schoolOrInvitationCode,
    bool autoSignIn = false,
    Duration delay = const Duration(milliseconds: 800),
  });

  /// Refresh token claims, reload user session, and detect disabled/expired sessions
  Future<AuthState> refreshSession();

  /// Update active user profile details
  Future<UserProfileModel> updateProfile({
    required String fullName,
    required String phoneNumber,
    String? email,
    String? avatarEmoji,
    String? profilePicUrl,
    String? preferredLanguage,
    bool? pushNotificationsEnabled,
    bool? activityAlertsEnabled,
  });

  /// Send password recovery email
  Future<void> sendPasswordReset(
    String email, {
    bool simulateError = false,
    Duration delay = const Duration(milliseconds: 600),
  });

  /// Sign out and clear active session
  Future<void> logout();
}

/// Service provider for accessing the active [AuthRepository] instance.
/// Requires configured live authentication in the app. Fixtures are available
/// only when the test policy is explicitly enabled.
class AuthRepositoryProvider {
  static AuthRepository? _override;
  static bool useFirebase = false;

  /// Returns the active repository instance.
  static AuthRepository get instance {
    if (_override != null) return _override!;
    if (DashboardDataPolicy.useFixtures) return MockAuthRepository.instance;
    throw StateError('Live authentication has not been initialized.');
  }

  /// Sets an explicit repository instance (useful for dependency injection in tests).
  static void setInstance(AuthRepository repository) {
    _override = repository;
  }

  /// Resets to default configuration.
  static void reset() {
    _override = null;
    useFirebase = false;
  }
}
