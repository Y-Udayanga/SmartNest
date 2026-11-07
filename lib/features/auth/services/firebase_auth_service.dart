import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../data/models/user_profile_model.dart';
import '../data/models/user_role.dart';

/// Firebase Authentication Service with support for:
/// 1. Firebase Authentication with Email & Password.
/// 2. Role-Based Access Control (RBAC) via Firebase Custom Claims (`claims['role']`).
/// 3. Automatic synchronization with Cloud Firestore (`users/{uid}` collection).
class FirebaseAuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  FirebaseAuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  /// Current Firebase User
  User? get currentUser => _auth.currentUser;

  /// Stream of raw Firebase auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Stream of loaded [UserProfileModel] with resolved role
  Stream<UserProfileModel?> get userProfileStream {
    return _auth.authStateChanges().asyncMap((user) async {
      if (user == null) return null;
      return await getUserProfile(user.uid);
    });
  }

  /// Sign In with Email and Password
  Future<UserProfileModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'No user account found.',
      );
    }

    return await getUserProfile(user.uid);
  }

  /// Register / Sign Up a new user with a specific role
  /// Saves role to Firestore `users/{uid}` and prompts for token claim sync.
  Future<UserProfileModel> signUpWithRole({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
    String? phoneNumber,
    String? assignedClassroom,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-creation-failed',
        message: 'Failed to create user account.',
      );
    }

    // Update display name
    await user.updateDisplayName(fullName.trim());

    // Prepare Firestore profile document
    final profile = UserProfileModel(
      id: user.uid,
      fullName: fullName.trim(),
      email: email.trim(),
      role: role,
      phoneNumber: phoneNumber ?? '+94 77 123 4567',
      assignedClassroom: assignedClassroom,
      createdAt: DateTime.now(),
      accountStatus: 'Active',
    );

    // Persist to Cloud Firestore `users/{uid}`
    await _firestore.collection('users').doc(user.uid).set({
      'id': user.uid,
      'fullName': fullName.trim(),
      'email': email.trim().toLowerCase(),
      'role': role.id,
      'phoneNumber': phoneNumber ?? '',
      'assignedClassroom': assignedClassroom ?? '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'accountStatus': 'Active',
    }, SetOptions(merge: true));

    return profile;
  }

  /// Retrieve the current user's role:
  /// 1. First priority: Check Firebase Auth Custom Claims (`idTokenResult.claims['role']`).
  /// 2. Second priority: Fallback to Firestore `users/{uid}` document (`data['role']`).
  /// 3. Default: Fallback to [UserRole.parent].
  Future<UserRole> resolveUserRole([String? uid]) async {
    final targetUid = uid ?? _auth.currentUser?.uid;
    if (targetUid == null) return UserRole.parent;

    // 1. Check Custom Claims from JWT token
    try {
      final user = _auth.currentUser;
      if (user != null && user.uid == targetUid) {
        final idTokenResult = await user.getIdTokenResult(true);
        final customClaimRole = idTokenResult.claims?['role'] as String?;
        if (customClaimRole != null && customClaimRole.isNotEmpty) {
          return UserRole.fromString(customClaimRole);
        }
      }
    } catch (_) {
      // Continue to Firestore check if claim check fails
    }

    // 2. Check Firestore profile document
    try {
      final doc = await _firestore.collection('users').doc(targetUid).get();
      if (doc.exists) {
        final data = doc.data();
        final roleString = data?['role'] as String?;
        if (roleString != null) {
          return UserRole.fromString(roleString);
        }
      }
    } catch (_) {
      // Fallback
    }

    return UserRole.parent;
  }

  /// Fetch full user profile combining Auth + Firestore + Custom Claims
  Future<UserProfileModel> getUserProfile(String uid) async {
    final role = await resolveUserRole(uid);

    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        final data = doc.data() ?? {};
        return UserProfileModel(
          id: uid,
          fullName: data['fullName'] as String? ??
              _auth.currentUser?.displayName ??
              'SmartNest User',
          email: data['email'] as String? ??
              _auth.currentUser?.email ??
              '',
          role: role,
          phoneNumber: data['phoneNumber'] as String? ?? '+94 77 123 4567',
          profilePicUrl: data['profilePicUrl'] as String?,
          avatarEmoji: data['avatarEmoji'] as String? ?? '👤',
          accountStatus: data['accountStatus'] as String? ?? 'Active',
          assignedClassroom: data['assignedClassroom'] as String?,
          nurseryInfo: data['nurseryInfo'] as String? ?? 'SmartNest Nursery',
          linkedChildren: (data['linkedChildren'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const [],
        );
      }
    } catch (_) {
      // Ignore and use fallback
    }

    // Fallback if firestore document doesn't exist yet
    final user = _auth.currentUser;
    return UserProfileModel(
      id: uid,
      fullName: user?.displayName ?? 'SmartNest User',
      email: user?.email ?? '',
      role: role,
    );
  }

  /// Force refresh custom claims on current user
  Future<IdTokenResult?> refreshClaims() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return await user.getIdTokenResult(true);
  }

  /// Send Password Reset Email
  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  /// Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }
}

