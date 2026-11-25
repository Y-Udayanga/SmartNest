import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../data/models/auth_exception.dart';
import '../data/models/user_profile_model.dart';
import '../data/models/user_role.dart';

/// Result of server-authoritative role verification via Firebase Custom Claims.
class RoleVerificationResult {
  final UserRole? role;
  final bool isVerified;
  final bool isPending;
  final String? nurseryId;
  final String? rejectionReason;

  const RoleVerificationResult.verified(this.role, {this.nurseryId})
    : isVerified = true,
      isPending = false,
      rejectionReason = null;

  const RoleVerificationResult.pending({this.rejectionReason, this.nurseryId})
    : role = null,
      isVerified = false,
      isPending = true;

  const RoleVerificationResult.unauthenticated()
    : role = null,
      isVerified = false,
      isPending = false,
      nurseryId = null,
      rejectionReason = 'No active authenticated user session.';
}

/// Firebase Authentication Service with support for:
/// 1. Firebase Authentication with Email & Password.
/// 2. Role-Based Access Control (RBAC) via Firebase Custom Claims (`claims['role']`).
/// 3. Server-authoritative role enforcement (never defaulting unverified roles to Parent).
/// 4. Cloud Firestore integration (`users/{uid}` collection) compliant with frozen v1 schema.
class FirebaseAuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  FirebaseAuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  /// Current Firebase User
  User? get currentUser => _auth.currentUser;

  /// Stream of raw Firebase auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Stream of token id changes (fires on login, logout, and token refresh)
  Stream<User?> get idTokenChanges => _auth.idTokenChanges();

  /// Stream of decoded token claims
  Stream<Map<String, dynamic>?> get tokenClaimsStream {
    return _auth.idTokenChanges().asyncMap((user) async {
      if (user == null) return null;
      try {
        final idTokenResult = await user.getIdTokenResult();
        return idTokenResult.claims;
      } catch (_) {
        return null;
      }
    });
  }

  /// Stream of loaded [UserProfileModel] with verified role
  Stream<UserProfileModel?> get userProfileStream {
    return _auth.idTokenChanges().asyncMap((user) async {
      if (user == null) return null;
      try {
        return await getUserProfile(user.uid);
      } catch (_) {
        return null;
      }
    });
  }

  /// Sign In with Email and Password
  Future<UserProfileModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim().toLowerCase();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      throw const AuthException('Email and password are required.');
    }

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        throw const AuthException(
          'Authentication failed. No user account found.',
        );
      }

      return await getUserProfile(user.uid);
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    }
  }

  /// Register / Sign Up a new user with a requested role.
  /// Enforces security rules:
  /// - Admin accounts cannot be created via public self-registration.
  /// - Client-provided roles are stored only as pending display mirrors in Firestore.
  /// - Trusted custom claims must be assigned by server/Admin SDK.
  Future<UserProfileModel> signUpWithRole({
    required String email,
    required String password,
    required String fullName,
    required UserRole requestedRole,
    String? phoneNumber,
    String? assignedClassroom,
    String? childName,
  }) async {
    final trimmedName = fullName.trim();
    final trimmedEmail = email.trim().toLowerCase();

    if (trimmedName.isEmpty) {
      throw const AuthException('Please enter your full name.');
    }
    if (trimmedEmail.isEmpty) {
      throw const AuthException('Please enter an email address.');
    }
    if (requestedRole == UserRole.admin) {
      throw const AuthException(
        'Administrator accounts cannot be created through public registration.',
      );
    }

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        throw const AuthException('Failed to create user account.');
      }

      // Update display name
      await user.updateDisplayName(trimmedName);

      final List<String> linkedChildren = [];
      if (requestedRole == UserRole.parent &&
          childName != null &&
          childName.trim().isNotEmpty) {
        linkedChildren.add(childName.trim());
      }

      // Save initial profile to Firestore with pending verification status
      final profileData = {
        'id': user.uid,
        'fullName': trimmedName,
        'email': trimmedEmail,
        'role': requestedRole.id, // server-controlled mirror / requested role
        'accountStatus': 'Pending Verification',
        'phoneNumber': phoneNumber ?? '',
        'assignedClassroom': assignedClassroom,
        'linkedChildren': linkedChildren,
        'linkedStudentIds': <String>[],
        'assignedClassroomIds': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      try {
        await _firestore
            .collection('users')
            .doc(user.uid)
            .set(profileData, SetOptions(merge: true));
      } catch (_) {
        // Registration succeeds only when both the identity and profile exist.
        // Roll back a new identity if its database profile cannot be saved.
        try {
          await user.delete();
        } catch (_) {
          await _auth.signOut();
        }
        throw const AuthException(
          'Your account profile could not be saved. Please check your connection and try again.',
        );
      }

      // Return profile with isRoleVerified = false (requires server claims assignment)
      return UserProfileModel(
        id: user.uid,
        fullName: trimmedName,
        email: trimmedEmail,
        role: requestedRole,
        phoneNumber: phoneNumber ?? '',
        assignedClassroom: assignedClassroom,
        linkedChildren: linkedChildren,
        createdAt: DateTime.now(),
        accountStatus: 'Pending Verification',
        isRoleVerified: false,
        pendingRole: requestedRole.id,
      );
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    }
  }

  /// Resolves the authenticated user's role from trusted Firebase Custom Claims.
  /// Strictly enforces:
  /// 1. Custom Claims from JWT token are the SOLE authority for role and tenant scope.
  /// 2. Firestore profile 'role' is only a server-maintained mirror, NEVER an authority.
  /// 3. Missing, malformed, or unverified claims NEVER default to [UserRole.parent];
  ///    they are treated as pending and block protected screens.
  Future<RoleVerificationResult> resolveVerifiedRole([String? uid]) async {
    final user = _auth.currentUser;
    if (user == null || (uid != null && user.uid != uid)) {
      return const RoleVerificationResult.unauthenticated();
    }

    try {
      final idTokenResult = await user.getIdTokenResult(true);
      final claims = idTokenResult.claims;
      final claimRoleStr = claims?['role'] as String?;
      final nurseryId = claims?['nurseryId'] as String?;

      if (claimRoleStr == null || claimRoleStr.trim().isEmpty) {
        return RoleVerificationResult.pending(
          rejectionReason: 'Missing role in token custom claims.',
          nurseryId: nurseryId,
        );
      }

      final parsed = UserRole.tryParse(claimRoleStr);
      if (parsed == null) {
        return RoleVerificationResult.pending(
          rejectionReason:
              'Malformed or unrecognized role claim: "$claimRoleStr".',
          nurseryId: nurseryId,
        );
      }

      return RoleVerificationResult.verified(parsed, nurseryId: nurseryId);
    } catch (e) {
      return RoleVerificationResult.pending(
        rejectionReason: 'Failed to retrieve or verify token claims: $e',
      );
    }
  }

  /// Backward-compatible role resolver. Returns null if unverified or pending.
  /// NEVER defaults to [UserRole.parent]!
  Future<UserRole?> resolveUserRole([String? uid]) async {
    final result = await resolveVerifiedRole(uid);
    return result.role;
  }

  /// Fetch full user profile combining Auth + Firestore + Custom Claims.
  /// Never defaults an unverified account to authorized Parent.
  Future<UserProfileModel> getUserProfile(String uid) async {
    Map<String, dynamic> data = {};
    final doc = await _firestore.collection('users').doc(uid).get();
    if (doc.exists && doc.data() != null) {
      data = doc.data()!;
    }

    final user = _auth.currentUser;
    return UserProfileModel.fromFirestore(
      uid: uid,
      data: data,
      claims: await _safeGetClaims(user),
      fallbackEmail: user?.email,
      fallbackDisplayName: user?.displayName,
    );
  }

  /// Safely get claims without throwing
  Future<Map<String, dynamic>?> _safeGetClaims(User? user) async {
    if (user == null) return null;
    try {
      final token = await user.getIdTokenResult();
      return token.claims;
    } catch (_) {
      return null;
    }
  }

  /// Force refresh custom claims on current user
  Future<IdTokenResult?> refreshClaims() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return await user.getIdTokenResult(true);
  }

  /// Reload current user session to detect account disabling or deletion
  Future<void> reloadUser() async {
    final user = _auth.currentUser;
    if (user != null) {
      await user.reload();
    }
  }

  /// Safely update user profile fields, strictly enforcing that client payloads
  /// cannot modify server-controlled authorization fields (`role`, `nurseryId`,
  /// `linkedStudentIds`, `assignedClassroomIds`, `accountStatus`).
  Future<UserProfileModel> updateUserProfile({
    required String uid,
    required Map<String, dynamic> rawUpdates,
  }) async {
    final sanitized = UserProfileModel.sanitizeProfileUpdate(rawUpdates);
    try {
      await _firestore
          .collection('users')
          .doc(uid)
          .set(sanitized, SetOptions(merge: true));

      final user = _auth.currentUser;
      if (user != null && sanitized.containsKey('fullName')) {
        await user.updateDisplayName(sanitized['fullName'] as String);
      }

      return await getUserProfile(uid);
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Failed to update profile: $e');
    }
  }

  /// Send Password Reset Email.
  /// Anti-Enumeration Rule: If user-not-found is returned, swallow it so callers
  /// receive uniform generic confirmation, preventing email enumeration attacks.
  Future<void> sendPasswordResetEmail(String email) async {
    final trimmed = email.trim().toLowerCase();
    if (trimmed.isEmpty) {
      throw const AuthException('Please enter an email address.');
    }
    try {
      await _auth.sendPasswordResetEmail(email: trimmed);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        // Uniform generic response to prevent account enumeration
        return;
      }
      throw _mapFirebaseAuthException(e);
    }
  }

  /// Sends email verification to current authenticated user.
  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('No authenticated user session to verify.');
    }
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    }
  }

  /// Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Maps [FirebaseAuthException] to user-friendly, security-conscious [AuthException].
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
          'This account has been disabled. Please contact support.',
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
}
