import 'user_profile_model.dart';

/// Authentication state model as required by the SmartNest specification:
/// - Initializing: checking session and onboarding state at startup
/// - Unauthenticated: no active session (login/onboarding required)
/// - Authenticating: active simulated asynchronous network call
/// - Authenticated: valid session with current user profile
/// - Error: initialization or authentication error state
enum AuthStatus {
  initializing,
  unauthenticated,
  authenticating,
  authenticated,
  error,
}

class AuthState {
  final AuthStatus status;
  final UserProfileModel? currentUser;
  final String? errorMessage;
  final bool hasCompletedOnboarding;

  const AuthState({
    required this.status,
    this.currentUser,
    this.errorMessage,
    this.hasCompletedOnboarding = false,
  });

  const AuthState.initial()
    : status = AuthStatus.initializing,
      currentUser = null,
      errorMessage = null,
      hasCompletedOnboarding = false;

  bool get isInitializing => status == AuthStatus.initializing;
  bool get isAuthenticated =>
      status == AuthStatus.authenticated && currentUser != null;
  bool get isUnauthenticated => status == AuthStatus.unauthenticated;
  bool get isAuthenticating => status == AuthStatus.authenticating;
  bool get hasError => status == AuthStatus.error;

  AuthState copyWith({
    AuthStatus? status,
    UserProfileModel? currentUser,
    bool clearCurrentUser = false,
    String? errorMessage,
    bool? hasCompletedOnboarding,
  }) {
    return AuthState(
      status: status ?? this.status,
      currentUser: clearCurrentUser ? null : (currentUser ?? this.currentUser),
      errorMessage: errorMessage ?? this.errorMessage,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
    );
  }
}
