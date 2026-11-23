import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/auth_exception.dart';
import '../models/auth_state.dart';
import '../models/user_profile_model.dart';
import '../models/user_role.dart';
import '../../services/firebase_auth_service.dart';
import 'auth_repository.dart';

/// Production Firebase Authentication Adapter for SmartNest.
/// Implements [AuthRepository] using Firebase Auth, Custom Claims, and Cloud Firestore.
///
/// Security and RBAC rules enforced:
/// 1. Sole privilege authority is Firebase Auth Custom Claims (`claims['role']`).
/// 2. Firestore profile `role` is only a server-maintained mirror, NEVER an authority.
/// 3. Missing, malformed, or unverified claims NEVER default to [UserRole.parent];
///    they are assigned [AuthStatus.pendingRole] to block protected screens.
/// 4. Caller-provided privileged role/tenant elevation on registration is strictly blocked.
class FirebaseAuthRepository extends ChangeNotifier implements AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseAuthService _service;

  static FirebaseAuthRepository? _instance;
  static FirebaseAuthRepository get instance =>
      _instance ??= FirebaseAuthRepository();

  // Broadcast stream controllers for reactive state emission
  final StreamController<AuthState> _authStateController =
      StreamController<AuthState>.broadcast();
  final StreamController<UserProfileModel?> _userProfileController =
      StreamController<UserProfileModel?>.broadcast();
  final StreamController<Map<String, dynamic>?> _tokenClaimsController =
      StreamController<Map<String, dynamic>?>.broadcast();

  AuthState _state = const AuthState.initial();
  StreamSubscription<User?>? _idTokenSub;
  bool _isDisposed = false;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileSub;
  String? _profileUid;

  void _watchProfile(User? user) {
    if (_profileUid == user?.uid) return;
    _profileUid = user?.uid;
    unawaited(_profileSub?.cancel());
    _profileSub = null;
    if (user == null) return;
    _profileSub = _firestore
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .skip(1)
        .listen(
          (doc) async {
            if (_isDisposed || _auth.currentUser?.uid != user.uid) return;
            final data = doc.data();
            if (data == null) {
              await logout();
              return;
            }
            try {
              // A changed authorization mirror prompts a fresh server-issued token;
              // the profile itself can never grant a role.
              final claims = _state.customClaims;
              if (data['role'] != claims?['role'] ||
                  data['nurseryId'] != claims?['nurseryId']) {
                await user.getIdTokenResult(true);
              }
              if (!_isDisposed && _auth.currentUser?.uid == user.uid) {
                await _resolveAndEmitUserSession(user);
              }
            } catch (_) {
              if (!_isDisposed && _auth.currentUser?.uid == user.uid) {
                _updateState(
                  AuthState.error(
                    'Unable to synchronize your account. Please sign in again.',
                    hasCompletedOnboarding: true,
                  ),
                );
              }
            }
          },
          onError: (Object error) {
            if (!_isDisposed && _auth.currentUser?.uid == user.uid) {
              _updateState(
                AuthState.error(
                  'Unable to synchronize your account. Please sign in again.',
                  hasCompletedOnboarding: true,
                ),
              );
            }
          },
        );
  }

  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseAuthService? service,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _service =
           service ??
           FirebaseAuthService(
             auth: auth ?? FirebaseAuth.instance,
             firestore: firestore ?? FirebaseFirestore.instance,
           ) {
    _listenToAuthChanges();
  }

  void _listenToAuthChanges() {
    _idTokenSub = _auth.idTokenChanges().listen((user) async {
      if (_isDisposed) return;
      _watchProfile(user);
      if (user == null) {
        _updateState(
          const AuthState.unauthenticated(hasCompletedOnboarding: true),
        );
        _safeEmitProfile(null);
        _safeEmitClaims(null);
      } else {
        await _resolveAndEmitUserSession(user);
      }
    });
  }

  @override
  AuthState get state => _state;

  @override
  UserProfileModel? get currentUser => _state.currentUser;

  @override
  bool get isLoggedIn => _state.isAuthenticated;

  @override
  bool get hasCompletedOnboarding => _state.hasCompletedOnboarding;

  @override
  Stream<AuthState> get authStateStream => _authStateController.stream;

  @override
  Stream<UserProfileModel?> get userProfileStream =>
      _userProfileController.stream;

  @override
  Stream<Map<String, dynamic>?> get tokenClaimsStream =>
      _tokenClaimsController.stream;

  void _updateState(AuthState newState) {
    if (_isDisposed) return;
    _state = newState;
    if (!_authStateController.isClosed) {
      _authStateController.add(newState);
    }
    notifyListeners();
  }

  void _safeEmitProfile(UserProfileModel? profile) {
    if (!_isDisposed && !_userProfileController.isClosed) {
      _userProfileController.add(profile);
    }
  }

  void _safeEmitClaims(Map<String, dynamic>? claims) {
    if (!_isDisposed && !_tokenClaimsController.isClosed) {
      _tokenClaimsController.add(claims);
    }
  }

  @override
  void completeOnboarding() {
    _updateState(_state.copyWith(hasCompletedOnboarding: true));
  }

  @override
  Future<AuthState> initialize({
    bool simulateError = false,
    Duration delay = Duration.zero,
  }) async {
    _updateState(
      const AuthState(
        status: AuthStatus.initializing,
        hasCompletedOnboarding: true,
      ),
    );

    if (delay > Duration.zero) {
      await Future.delayed(delay);
    }

    if (simulateError) {
      final errState = AuthState.error(
        'Unable to initialize authentication session. Please retry.',
        hasCompletedOnboarding: true,
      );
      _updateState(errState);
      return errState;
    }

    final user = _auth.currentUser;
    if (user == null) {
      const unauthState = AuthState.unauthenticated(
        hasCompletedOnboarding: true,
      );
      _updateState(unauthState);
      return unauthState;
    }

    try {
      // Reload user to verify account has not been disabled or deleted
      await user.reload();
      // Resolve grants issued while the app was closed, once at startup.
      await user.getIdTokenResult(true);
      return await _resolveAndEmitUserSession(user);
    } on FirebaseAuthException catch (e) {
      final err = _mapFirebaseAuthException(e);
      final errState = AuthState.error(
        err.message,
        hasCompletedOnboarding: true,
      );
      _updateState(errState);
      return errState;
    } catch (e) {
      final errState = AuthState.error(
        'Failed to verify existing session: $e',
        hasCompletedOnboarding: true,
      );
      _updateState(errState);
      return errState;
    }
  }

  /// Evaluates claims and Firestore profile for the current user and emits appropriate AuthState
  Future<AuthState> _resolveAndEmitUserSession(User user) async {
    if (_isDisposed) return _state;
    try {
      final idTokenResult = await user.getIdTokenResult();
      final claims = idTokenResult.claims;
      _safeEmitClaims(claims);

      final claimRoleStr = claims?['role'] as String?;
      final nurseryId = claims?['nurseryId'] as String?;
      final verifiedRole = UserRole.tryParse(claimRoleStr);

      final profile = await _service.getUserProfile(user.uid);
      if (_isDisposed || _auth.currentUser?.uid != user.uid) return _state;
      _safeEmitProfile(profile);

      // CRITICAL RULE: If role claim is missing, malformed or unverified,
      // NEVER default to Parent. Put into pendingRole quarantine state.
      if (verifiedRole == null) {
        final pendingState = AuthState.pendingRole(
          user: profile,
          claims: claims,
          message: claimRoleStr == null
              ? 'Role claim is pending preschool administrator assignment.'
              : 'Unrecognized role claim "$claimRoleStr". Awaiting verification.',
          hasCompletedOnboarding: true,
        );
        _updateState(pendingState);
        return pendingState;
      }

      // Valid verified claim role
      final authProfile = profile.copyWith(
        role: verifiedRole,
        isRoleVerified: true,
        nurseryId: nurseryId ?? profile.nurseryId,
        accountStatus: 'Active',
      );

      final authedState = AuthState.authenticated(
        user: authProfile,
        claims: claims,
        hasCompletedOnboarding: true,
      );
      _updateState(authedState);
      return authedState;
    } catch (e) {
      final errState = AuthState.error(
        'Failed to load session credentials: $e',
        hasCompletedOnboarding: true,
      );
      _updateState(errState);
      return errState;
    }
  }

  @override
  Future<UserProfileModel> login(
    String email,
    String password, {
    Duration delay = Duration.zero,
  }) async {
    final trimmedEmail = email.trim().toLowerCase();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      const err = 'Email and password are required.';
      _updateState(AuthState.error(err, hasCompletedOnboarding: true));
      throw const AuthException(err);
    }

    _updateState(AuthState.authenticating(previousUser: _state.currentUser));

    if (delay > Duration.zero) {
      await Future.delayed(delay);
    }

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        const err = 'Authentication failed. No user found.';
        _updateState(AuthState.error(err, hasCompletedOnboarding: true));
        throw const AuthException(err);
      }

      final resolvedState = await _resolveAndEmitUserSession(user);
      if (resolvedState.currentUser != null) {
        return resolvedState.currentUser!;
      }
      throw const AuthException('Could not load user profile after sign in.');
    } on FirebaseAuthException catch (e) {
      final mapped = _mapFirebaseAuthException(e);
      _updateState(
        AuthState.error(mapped.message, hasCompletedOnboarding: true),
      );
      throw mapped;
    } catch (e) {
      if (e is AuthException) rethrow;
      final msg = 'Login failed: $e';
      _updateState(AuthState.error(msg, hasCompletedOnboarding: true));
      throw AuthException(msg);
    }
  }

  @override
  Future<UserProfileModel> demoLoginAsRole(
    UserRole role, {
    Duration delay = Duration.zero,
  }) async {
    throw const AuthException(
      'Please sign in with your email address and password.',
    );
  }

  @override
  Future<UserProfileModel> register({
    required String fullName,
    required String email,
    required UserRole requestedRole,
    required String phoneNumber,
    required String password,
    String? childName,
    String? schoolOrInvitationCode,
    bool autoSignIn = false,
    Duration delay = Duration.zero,
  }) async {
    final trimmedName = fullName.trim();
    final trimmedEmail = email.trim().toLowerCase();

    if (trimmedName.isEmpty) {
      const err = 'Please enter your full name.';
      _updateState(AuthState.error(err, hasCompletedOnboarding: true));
      throw const AuthException(err);
    }
    if (trimmedEmail.isEmpty) {
      const err = 'Please enter an email address.';
      _updateState(AuthState.error(err, hasCompletedOnboarding: true));
      throw const AuthException(err);
    }

    // CRITICAL: Public registration CANNOT grant administrator role
    if (requestedRole == UserRole.admin) {
      const err =
          'Administrator accounts cannot be created through public registration.';
      _updateState(AuthState.error(err, hasCompletedOnboarding: true));
      throw const AuthException(err);
    }

    _updateState(AuthState.authenticating(previousUser: _state.currentUser));

    if (delay > Duration.zero) {
      await Future.delayed(delay);
    }

    try {
      final newUser = await _service.signUpWithRole(
        email: trimmedEmail,
        password: password,
        fullName: trimmedName,
        requestedRole: requestedRole,
        phoneNumber: phoneNumber.trim(),
        childName: childName,
        assignedClassroom: schoolOrInvitationCode,
      );

      if (autoSignIn) {
        // Since claims are not granted yet, status is pendingRole
        final pendingState = AuthState.pendingRole(
          user: newUser,
          message:
              'Account registered. Verification pending from administrator.',
          hasCompletedOnboarding: true,
        );
        _updateState(pendingState);
      } else {
        await _auth.signOut();
        _updateState(
          const AuthState.unauthenticated(hasCompletedOnboarding: true),
        );
      }

      return newUser;
    } on FirebaseAuthException catch (e) {
      final mapped = _mapFirebaseAuthException(e);
      _updateState(
        AuthState.error(mapped.message, hasCompletedOnboarding: true),
      );
      throw mapped;
    } catch (e) {
      if (e is AuthException) rethrow;
      final msg = 'Registration failed: $e';
      _updateState(AuthState.error(msg, hasCompletedOnboarding: true));
      throw AuthException(msg);
    }
  }

  @override
  Future<AuthState> refreshSession() async {
    final user = _auth.currentUser;
    if (user == null) {
      const unauth = AuthState.unauthenticated(hasCompletedOnboarding: true);
      _updateState(unauth);
      return unauth;
    }

    try {
      // 1. Reload to catch disabled or deleted account
      await user.reload();

      // 2. Force token refresh to get newly issued custom claims
      await user.getIdTokenResult(true);
      return await _resolveAndEmitUserSession(user);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-disabled' || e.code == 'user-not-found') {
        await _auth.signOut();
        final errState = AuthState.error(
          'This account has been disabled. Please contact your preschool administrator.',
          hasCompletedOnboarding: true,
        );
        _updateState(errState);
        return errState;
      }
      final mapped = _mapFirebaseAuthException(e);
      final errState = AuthState.error(
        mapped.message,
        hasCompletedOnboarding: true,
      );
      _updateState(errState);
      return errState;
    } catch (e) {
      final errState = AuthState.error(
        'Session refresh failed: $e',
        hasCompletedOnboarding: true,
      );
      _updateState(errState);
      return errState;
    }
  }

  @override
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
    final current = currentUser;
    if (current == null) {
      throw const AuthException('No active user session to update.');
    }

    final trimmedName = fullName.trim();
    if (trimmedName.isEmpty) {
      throw const AuthException('Full name is required.');
    }

    final trimmedPhone = phoneNumber.trim();
    if (trimmedPhone.isEmpty) {
      throw const AuthException('Phone number is required.');
    }

    final updated = current.copyWith(
      fullName: trimmedName,
      phoneNumber: trimmedPhone,
      avatarEmoji: avatarEmoji ?? current.avatarEmoji,
      profilePicUrl: profilePicUrl ?? current.profilePicUrl,
      preferredLanguage: preferredLanguage ?? current.preferredLanguage,
      pushNotificationsEnabled:
          pushNotificationsEnabled ?? current.pushNotificationsEnabled,
      activityAlertsEnabled:
          activityAlertsEnabled ?? current.activityAlertsEnabled,
    );

    try {
      // Save to Cloud Firestore users/{uid}
      await _firestore.collection('users').doc(updated.id).set({
        'fullName': updated.fullName,
        'phoneNumber': updated.phoneNumber,
        'avatarEmoji': updated.avatarEmoji,
        'profilePicUrl': updated.profilePicUrl,
        'preferredLanguage': updated.preferredLanguage,
        'pushNotificationsEnabled': updated.pushNotificationsEnabled,
        'activityAlertsEnabled': updated.activityAlertsEnabled,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Update auth display name
      final user = _auth.currentUser;
      if (user != null && trimmedName != user.displayName) {
        await user.updateDisplayName(trimmedName);
      }

      _updateState(_state.copyWith(currentUser: updated));
      _safeEmitProfile(updated);
      return updated;
    } catch (e) {
      throw AuthException('Failed to update profile: $e');
    }
  }

  final Map<String, DateTime> _lastResetRequests = {};

  @override
  Future<void> sendPasswordReset(
    String email, {
    bool simulateError = false,
    Duration delay = Duration.zero,
  }) async {
    if (delay > Duration.zero) {
      await Future.delayed(delay);
    }
    if (simulateError) {
      throw const AuthException('Connection error. Please try again.');
    }

    final trimmed = email.trim().toLowerCase();
    if (trimmed.isEmpty) {
      throw const AuthException('Please enter an email address.');
    }

    final now = DateTime.now();
    final lastTime = _lastResetRequests[trimmed];
    if (lastTime != null && now.difference(lastTime).inSeconds < 10) {
      throw const AuthException(
        'Reset instructions were recently requested. Please check your inbox or wait a moment.',
      );
    }
    _lastResetRequests[trimmed] = now;

    try {
      await _service.sendPasswordResetEmail(trimmed);
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _auth.signOut();
    } finally {
      _updateState(
        const AuthState.unauthenticated(hasCompletedOnboarding: true),
      );
      _safeEmitProfile(null);
      _safeEmitClaims(null);
    }
  }

  AuthException _mapFirebaseAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return const AuthException(
          'Invalid email or password. Please verify your credentials.',
        );
      case 'user-disabled':
        return const AuthException(
          'This account has been disabled. Please contact your administrator.',
        );
      case 'email-already-in-use':
        return const AuthException(
          'An account with this email address already exists.',
        );
      case 'invalid-email':
        return const AuthException('Please enter a valid email address.');
      case 'weak-password':
        return const AuthException(
          'Password is too weak. Please use at least 6 characters.',
        );
      case 'network-request-failed':
        return const AuthException(
          'Network connection failed. Please check your internet connection.',
        );
      case 'too-many-requests':
        return const AuthException(
          'Too many attempts. Please try again later.',
        );
      default:
        return AuthException(
          e.message ?? 'An unexpected authentication error occurred.',
        );
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _idTokenSub?.cancel();
    _profileSub?.cancel();
    _authStateController.close();
    _userProfileController.close();
    _tokenClaimsController.close();
    super.dispose();
  }
}
