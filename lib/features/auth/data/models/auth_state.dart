import 'user_profile_model.dart';

/// Authentication state status enum with explicit states:
/// - initializing: checking session and onboarding state at startup
/// - unauthenticated: no active session (login/onboarding required)
/// - authenticating: active asynchronous network call (loading)
/// - authenticated: valid verified session with current user profile
/// - pendingRole: signed in but claims/role are missing, malformed or unverified
/// - error: initialization, network, or authentication error state
enum AuthStatus {
  initializing,
  unauthenticated,
  authenticating,
  authenticated,
  pendingRole,
  error,
}

class AuthState {
  final AuthStatus status;
  final UserProfileModel? currentUser;
  final String? errorMessage;
  final bool hasCompletedOnboarding;
  final Map<String, dynamic>? customClaims;

  const AuthState({
    required this.status,
    this.currentUser,
    this.errorMessage,
    this.hasCompletedOnboarding = false,
    this.customClaims,
  });

  const AuthState.initial()
    : status = AuthStatus.initializing,
      currentUser = null,
      errorMessage = null,
      hasCompletedOnboarding = false,
      customClaims = null;

  const AuthState.unauthenticated({this.hasCompletedOnboarding = false})
    : status = AuthStatus.unauthenticated,
      currentUser = null,
      errorMessage = null,
      customClaims = null;

  const AuthState.authenticating({UserProfileModel? previousUser})
    : status = AuthStatus.authenticating,
      currentUser = previousUser,
      errorMessage = null,
      hasCompletedOnboarding = true,
      customClaims = null;

  const AuthState.authenticated({
    required UserProfileModel user,
    Map<String, dynamic>? claims,
    this.hasCompletedOnboarding = true,
  }) : status = AuthStatus.authenticated,
       currentUser = user,
       errorMessage = null,
       customClaims = claims;

  const AuthState.pendingRole({
    required UserProfileModel user,
    String? message,
    Map<String, dynamic>? claims,
    this.hasCompletedOnboarding = true,
  }) : status = AuthStatus.pendingRole,
       currentUser = user,
       errorMessage = message,
       customClaims = claims;

  const AuthState.error(
    String message, {
    UserProfileModel? user,
    this.hasCompletedOnboarding = false,
  }) : status = AuthStatus.error,
       currentUser = user,
       errorMessage = message,
       customClaims = null;

  bool get isInitializing => status == AuthStatus.initializing;
  bool get isAuthenticated =>
      status == AuthStatus.authenticated &&
      currentUser != null &&
      currentUser!.isRoleVerified;
  bool get isPendingRole =>
      status == AuthStatus.pendingRole ||
      (currentUser != null && !currentUser!.isRoleVerified);
  bool get isUnauthenticated => status == AuthStatus.unauthenticated;
  bool get isAuthenticating => status == AuthStatus.authenticating;
  bool get hasError => status == AuthStatus.error;

  AuthState copyWith({
    AuthStatus? status,
    UserProfileModel? currentUser,
    bool clearCurrentUser = false,
    String? errorMessage,
    bool? hasCompletedOnboarding,
    Map<String, dynamic>? customClaims,
  }) {
    return AuthState(
      status: status ?? this.status,
      currentUser: clearCurrentUser ? null : (currentUser ?? this.currentUser),
      errorMessage: errorMessage ?? this.errorMessage,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      customClaims: customClaims ?? this.customClaims,
    );
  }
}
