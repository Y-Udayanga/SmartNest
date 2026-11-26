import 'package:flutter/foundation.dart';

import '../data/models/auth_exception.dart';
import '../data/models/user_profile_model.dart';
import '../data/repositories/auth_repository.dart';
import '../../../../core/config/dashboard_data_policy.dart';
import 'role_navigation_service.dart';

/// Active authentication coordinator for SmartNest.
///
/// Live sessions (Firebase Authentication) keep their own server-issued profile
/// delegate to the configured AuthRepository. Explicit widget fixtures may
/// use a synthetic profile without initializing the Firebase SDK.
///
/// The client does not assign roles and does not modify custom claims. The role
/// on a live profile is the one already present on the server-issued profile.
class AuthSessionController extends ChangeNotifier {
  static final AuthSessionController _instance =
      AuthSessionController._internal();
  static AuthSessionController get instance => _instance;

  AuthSessionController._internal();

  AuthRepository? _boundRepository;
  void _bindRepository() {
    final repository = AuthRepositoryProvider.instance;
    if (identical(repository, _boundRepository)) return;
    _boundRepository?.removeListener(_relayMockChanges);
    _boundRepository = repository;
    repository.addListener(_relayMockChanges);
  }

  @override
  void addListener(VoidCallback listener) {
    _bindRepository();
    super.addListener(listener);
  }

  bool _isLiveSession = false;
  UserProfileModel? _liveUser;
  bool _logoutInProgress = false;
  bool _failNextLogout = false;

  /// Optional sign-out callback for explicitly enabled synthetic test sessions.
  /// Production always signs out through AuthRepositoryProvider.
  Future<void> Function()? liveSignOut;

  bool get isLiveSession => _isLiveSession || !DashboardDataPolicy.useFixtures;
  bool get isLogoutInProgress => _logoutInProgress;

  /// Profile for the active provider. Live mode never falls back to mock data.
  UserProfileModel? get currentUser {
    _bindRepository();
    return _isLiveSession ? _liveUser : _boundRepository!.currentUser;
  }

  bool get isAuthenticated => _isLiveSession
      ? _liveUser != null
      : AuthRepositoryProvider.instance.isLoggedIn;

  void _relayMockChanges() {
    if (!_isLiveSession) {
      notifyListeners();
    }
  }

  /// Starts a live session from a profile issued by the authentication backend.
  /// [serverProfile.role] is trusted as already authorized. This method does
  /// not accept a separately chosen role and does not write custom claims.
  @visibleForTesting
  void establishLiveSession(UserProfileModel serverProfile) {
    if (!DashboardDataPolicy.useFixtures) {
      throw StateError('Synthetic sessions are only available in tests.');
    }
    _isLiveSession = true;
    _liveUser = serverProfile;
    notifyListeners();
  }

  /// Test hook: the next [logout] fails before any session is cleared.
  void debugFailNextLogout() {
    _failNextLogout = true;
  }

  /// Signs out of whichever provider is active.
  ///
  /// A second call while a logout is already running is ignored so confirm
  /// actions cannot fire duplicate sign-out requests.
  Future<void> logout() async {
    if (_logoutInProgress) return;
    _logoutInProgress = true;
    notifyListeners();
    try {
      if (_failNextLogout) {
        _failNextLogout = false;
        throw const AuthException(
          'Unable to log out of SmartNest. Please try again.',
        );
      }

      if (_isLiveSession) {
        final signOut = liveSignOut;
        if (signOut != null) {
          try {
            await signOut();
          } on AuthException {
            rethrow;
          } catch (_) {
            throw const AuthException(
              'Unable to log out of SmartNest. Please try again.',
            );
          }
        }
        _liveUser = null;
        _isLiveSession = false;
      } else {
        await AuthRepositoryProvider.instance.logout();
      }

      RoleNavigationService.clearSessionNavigationState();
    } finally {
      _logoutInProgress = false;
      notifyListeners();
    }
  }

  /// Updates editable profile fields on the active provider.
  /// Role, id, and authorization claims are left unchanged.
  Future<UserProfileModel> updateProfile({
    required String fullName,
    required String phoneNumber,
    String? email,
    String? avatarEmoji,
    String? profilePicUrl,
    String? preferredLanguage,
    bool? pushNotificationsEnabled,
    bool? activityAlertsEnabled,
  }) async {
    if (_isLiveSession) {
      final current = _liveUser;
      if (current == null) {
        throw const AuthException('No active session.');
      }

      final trimmedName = fullName.trim();
      if (trimmedName.isEmpty) {
        throw const AuthException('Full name is required.');
      }
      final trimmedPhone = phoneNumber.trim();
      if (trimmedPhone.isEmpty) {
        throw const AuthException('Phone number is required.');
      }

      var finalEmail = current.email;
      if (email != null && email.trim().isNotEmpty) {
        finalEmail = email.trim().toLowerCase();
      }

      _liveUser = current.copyWith(
        fullName: trimmedName,
        phoneNumber: trimmedPhone,
        email: finalEmail,
        avatarEmoji: avatarEmoji ?? current.avatarEmoji,
        profilePicUrl: profilePicUrl ?? current.profilePicUrl,
        preferredLanguage: preferredLanguage ?? current.preferredLanguage,
        pushNotificationsEnabled:
            pushNotificationsEnabled ?? current.pushNotificationsEnabled,
        activityAlertsEnabled:
            activityAlertsEnabled ?? current.activityAlertsEnabled,
      );
      notifyListeners();
      return _liveUser!;
    }

    return AuthRepositoryProvider.instance.updateProfile(
      fullName: fullName,
      phoneNumber: phoneNumber,
      email: email,
      avatarEmoji: avatarEmoji,
      profilePicUrl: profilePicUrl,
      preferredLanguage: preferredLanguage,
      pushNotificationsEnabled: pushNotificationsEnabled,
      activityAlertsEnabled: activityAlertsEnabled,
    );
  }

  void resetForTesting() {
    _isLiveSession = false;
    _liveUser = null;
    _logoutInProgress = false;
    _failNextLogout = false;
    liveSignOut = null;
    notifyListeners();
  }
}
