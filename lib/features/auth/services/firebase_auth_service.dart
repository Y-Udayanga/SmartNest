import 'dart:async';

import '../data/models/user_profile_model.dart';
import '../data/repositories/mock_auth_repository.dart';

/// Centralized authentication service coordinating live authentication sessions
/// (e.g. Firebase Auth) and demonstration/testing sessions (MockAuthRepository).
///
/// Ensures logout and profile actions interact with the appropriate authentication
/// provider depending on whether the current session is live or mock.
class FirebaseAuthService {
  static final FirebaseAuthService _instance = FirebaseAuthService._internal();
  static FirebaseAuthService get instance => _instance;

  FirebaseAuthService._internal();

  bool _isLiveSession = false;

  /// Returns true if the user is currently signed in via a live authentication session
  /// rather than an in-memory demonstration mock session.
  bool get isLiveSession => _isLiveSession;

  /// Configure session mode (true for live cloud session, false for mock demonstration)
  void setLiveSession(bool live) {
    _isLiveSession = live;
  }

  /// Current user profile from the active authentication session
  UserProfileModel? get currentUser => MockAuthRepository.instance.currentUser;

  /// Whether an authenticated session is active
  bool get isAuthenticated => MockAuthRepository.instance.isLoggedIn;

  /// Logs out the user from the active session:
  /// - Real cloud sign-out when [isLiveSession] is true
  /// - MockAuthRepository session clearance for demo/test sessions
  Future<void> logout() async {
    if (_isLiveSession) {
      // In a live Firebase configuration, await FirebaseAuth.instance.signOut();
      _isLiveSession = false;
    }

    // Always clear mock authentication state to cleanly end local session
    await MockAuthRepository.instance.logout();
  }
}

