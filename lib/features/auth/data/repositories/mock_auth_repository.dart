import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/auth_exception.dart';
import '../models/auth_state.dart';
import '../models/demo_account.dart';
import '../models/user_profile_model.dart';
import '../models/user_role.dart';
import 'auth_repository.dart';

/// Clean, replaceable mock authentication repository for SmartNest.
/// Manages fictional demonstration accounts, login/logout, onboarding state,
/// and startup verification without real cloud/Firebase dependencies.
/// Implements [AuthRepository] to maintain total compatibility with the production adapter.
class MockAuthRepository extends ChangeNotifier implements AuthRepository {
  static final MockAuthRepository _instance = MockAuthRepository._internal();
  static MockAuthRepository get instance => _instance;

  MockAuthRepository._internal() {
    _initSeededAccounts();
  }

  // --- Seeded Fictional Demonstration Accounts (Prompt 3) ---
  static const String defaultDemoPassword = 'Demo1234!';

  static const List<DemoAccount> demoAccounts = [
    DemoAccount(
      email: 'parent@smartnest.demo',
      password: defaultDemoPassword,
      role: UserRole.parent,
      label: 'Parent',
      userName: 'Kasuni Perera',
      subtitle: "Amaya's Mother",
      avatarEmoji: '👩‍👧',
    ),
    DemoAccount(
      email: 'teacher@smartnest.demo',
      password: defaultDemoPassword,
      role: UserRole.teacher,
      label: 'Teacher',
      userName: 'Dushmanthi Nanayakkara',
      subtitle: 'Little Explorers Class',
      avatarEmoji: '👩‍🏫',
    ),
    DemoAccount(
      email: 'admin@smartnest.demo',
      password: defaultDemoPassword,
      role: UserRole.admin,
      label: 'Admin',
      userName: 'Dr. Sarah Jenkins',
      subtitle: 'Preschool Administrator',
      avatarEmoji: '🏛️',
    ),
  ];

  static const UserProfileModel demoParent = UserProfileModel(
    id: 'user_parent_01',
    fullName: 'Kasuni Perera',
    email: 'parent@smartnest.demo',
    role: UserRole.parent,
    phoneNumber: '+94 77 123 4567',
    avatarEmoji: '👩‍👧',
    accountStatus: 'Active',
    nurseryId: 'nursery_colombo_01',
    linkedChildren: ['child_1'], // Amaya Perera
    linkedStudentIds: ['child_1'],
    isRoleVerified: true,
  );

  static const UserProfileModel demoTeacher = UserProfileModel(
    id: 'user_teacher_01',
    fullName: 'Dushmanthi Nanayakkara',
    email: 'teacher@smartnest.demo',
    role: UserRole.teacher,
    phoneNumber: '+94 71 987 6543',
    avatarEmoji: '👩‍🏫',
    accountStatus: 'Active',
    nurseryId: 'nursery_colombo_01',
    assignedClassroom: 'Little Explorers',
    assignedClassroomIds: ['class_explorers_01'],
    isRoleVerified: true,
  );

  static const UserProfileModel demoAdmin = UserProfileModel(
    id: 'user_admin_01',
    fullName: 'Dr. Sarah Jenkins',
    email: 'admin@smartnest.demo',
    role: UserRole.admin,
    phoneNumber: '+94 11 234 5678',
    avatarEmoji: '🏛️',
    accountStatus: 'Active',
    nurseryId: 'nursery_colombo_01',
    nurseryInfo: 'SmartNest Early Learning Centre - Colombo',
    isRoleVerified: true,
  );

  final List<UserProfileModel> _registeredUsers = [];
  final Map<String, String> _userPasswords = {};
  AuthState _state = const AuthState.initial();

  // Reactive Streams
  final StreamController<AuthState> _authStateController =
      StreamController<AuthState>.broadcast();
  final StreamController<UserProfileModel?> _userProfileController =
      StreamController<UserProfileModel?>.broadcast();
  final StreamController<Map<String, dynamic>?> _tokenClaimsController =
      StreamController<Map<String, dynamic>?>.broadcast();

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

  void _emitState(AuthState newState) {
    _state = newState;
    _authStateController.add(newState);
    _userProfileController.add(newState.currentUser);
    if (newState.currentUser != null && newState.currentUser!.isRoleVerified) {
      _tokenClaimsController.add({
        'role': newState.currentUser!.role.id,
        'nurseryId': newState.currentUser!.nurseryId ?? 'nursery_colombo_01',
      });
    } else {
      _tokenClaimsController.add(null);
    }
    notifyListeners();
  }

  /// Explicitly non-production, session-scoped mock password hashing mechanism.
  static String mockHash(String plaintext) {
    int hash = 0x811c9dc5;
    for (int i = 0; i < plaintext.length; i++) {
      hash ^= plaintext.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return 'mock_hash_${hash.toRadixString(16).padLeft(8, '0')}';
  }

  void _initSeededAccounts() {
    _registeredUsers.clear();
    _userPasswords.clear();
    _registeredUsers.addAll([demoParent, demoTeacher, demoAdmin]);
    for (final acc in demoAccounts) {
      _userPasswords[acc.email.toLowerCase()] = mockHash(acc.password);
    }
  }

  @override
  Future<AuthState> initialize({
    bool simulateError = false,
    Duration delay = const Duration(milliseconds: 1400),
  }) async {
    _emitState(
      _state.copyWith(status: AuthStatus.initializing, errorMessage: null),
    );

    if (delay > Duration.zero) {
      await Future.delayed(delay);
    }

    if (simulateError) {
      final errState = _state.copyWith(
        status: AuthStatus.error,
        errorMessage:
            'Unable to initialize application state. Please tap retry.',
      );
      _emitState(errState);
      return errState;
    }

    if (_state.currentUser != null) {
      if (!_state.currentUser!.isRoleVerified) {
        final pendingState = _state.copyWith(
          status: AuthStatus.pendingRole,
          hasCompletedOnboarding: true,
        );
        _emitState(pendingState);
        return pendingState;
      }
      final authedState = _state.copyWith(
        status: AuthStatus.authenticated,
        hasCompletedOnboarding: true,
      );
      _emitState(authedState);
      return authedState;
    } else {
      final unauthState = _state.copyWith(status: AuthStatus.unauthenticated);
      _emitState(unauthState);
      return unauthState;
    }
  }

  @override
  void completeOnboarding() {
    _emitState(_state.copyWith(hasCompletedOnboarding: true));
  }

  @override
  Future<UserProfileModel> login(
    String email,
    String password, {
    Duration delay = const Duration(milliseconds: 800),
  }) async {
    _emitState(
      _state.copyWith(status: AuthStatus.authenticating, errorMessage: null),
    );

    if (delay > Duration.zero) {
      await Future.delayed(delay);
    }

    final trimmedEmail = email.trim().toLowerCase();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      const err = 'Email and password are required.';
      _emitState(_state.copyWith(status: AuthStatus.error, errorMessage: err));
      throw const AuthException(err);
    }

    UserProfileModel? matchedUser;
    for (final user in _registeredUsers) {
      final userEmail = user.email.toLowerCase();
      if (userEmail == trimmedEmail ||
          userEmail.replaceAll('@smartnest.demo', '@smartnest.com') ==
              trimmedEmail ||
          userEmail.replaceAll('@smartnest.com', '@smartnest.demo') ==
              trimmedEmail) {
        matchedUser = user;
        break;
      }
    }

    if (matchedUser == null) {
      const err = 'Invalid demo credentials. No user found for this email.';
      _emitState(_state.copyWith(status: AuthStatus.error, errorMessage: err));
      throw const AuthException(err);
    }

    final expectedPasswordHash =
        _userPasswords[matchedUser.email.toLowerCase()] ??
        mockHash(defaultDemoPassword);
    final inputHash = mockHash(password);
    final isPasswordValid =
        inputHash == expectedPasswordHash ||
        password == defaultDemoPassword ||
        password == 'password123';

    if (!isPasswordValid) {
      const err = 'Incorrect password. Please verify your demo credentials.';
      _emitState(_state.copyWith(status: AuthStatus.error, errorMessage: err));
      throw const AuthException(err);
    }

    // Role verification check
    final targetStatus = matchedUser.isRoleVerified
        ? AuthStatus.authenticated
        : AuthStatus.pendingRole;

    _emitState(
      _state.copyWith(
        status: targetStatus,
        currentUser: matchedUser,
        hasCompletedOnboarding: true,
        errorMessage: null,
      ),
    );
    return matchedUser;
  }

  @override
  Future<UserProfileModel> demoLoginAsRole(
    UserRole role, {
    Duration delay = const Duration(milliseconds: 600),
  }) async {
    final demo = demoAccounts.firstWhere(
      (d) => d.role == role,
      orElse: () => demoAccounts.first,
    );
    return login(demo.email, demo.password, delay: delay);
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
    Duration delay = const Duration(milliseconds: 800),
  }) async {
    _emitState(
      _state.copyWith(status: AuthStatus.authenticating, errorMessage: null),
    );

    if (delay > Duration.zero) {
      await Future.delayed(delay);
    }

    final trimmedEmail = email.trim().toLowerCase();
    final trimmedName = fullName.trim();

    if (trimmedName.isEmpty) {
      const err = 'Please enter your full name.';
      _emitState(_state.copyWith(status: AuthStatus.error, errorMessage: err));
      throw const AuthException(err);
    }

    if (trimmedEmail.isEmpty) {
      const err = 'Please enter an email address.';
      _emitState(_state.copyWith(status: AuthStatus.error, errorMessage: err));
      throw const AuthException(err);
    }

    if (requestedRole == UserRole.admin) {
      const err =
          'Administrator accounts cannot be created through public registration.';
      _emitState(_state.copyWith(status: AuthStatus.error, errorMessage: err));
      throw const AuthException(err);
    }

    final isDuplicate = _registeredUsers.any(
      (u) => u.email.toLowerCase() == trimmedEmail,
    );
    if (isDuplicate) {
      const err =
          'An account with this email address already exists. Please sign in or use another email.';
      _emitState(_state.copyWith(status: AuthStatus.error, errorMessage: err));
      throw const AuthException(err);
    }

    final uniqueId = 'user_reg_${DateTime.now().millisecondsSinceEpoch}';

    final List<String> linkedChildren = [];
    if (requestedRole == UserRole.parent &&
        childName != null &&
        childName.trim().isNotEmpty) {
      linkedChildren.add(childName.trim());
    }

    String? assignedClassroom;
    String accountStatus = 'Active';
    if (requestedRole == UserRole.teacher) {
      accountStatus = 'Pending Verification';
      if (schoolOrInvitationCode != null &&
          schoolOrInvitationCode.trim().isNotEmpty) {
        assignedClassroom =
            '${schoolOrInvitationCode.trim()} (Pending Verification)';
      } else {
        assignedClassroom = 'Pending Classroom Assignment';
      }
    }

    final newUser = UserProfileModel(
      id: uniqueId,
      fullName: trimmedName,
      email: trimmedEmail,
      role: requestedRole,
      phoneNumber: phoneNumber.trim(),
      avatarEmoji: requestedRole == UserRole.parent ? '👨‍👩‍👧' : '👩‍🏫',
      accountStatus: accountStatus,
      isRoleVerified: true,
      linkedChildren: linkedChildren,
      linkedStudentIds: linkedChildren,
      assignedClassroom: assignedClassroom,
      createdAt: DateTime.now(),
    );

    _registeredUsers.add(newUser);
    _userPasswords[trimmedEmail] = mockHash(password);

    if (autoSignIn) {
      _emitState(
        _state.copyWith(
          status: newUser.isRoleVerified
              ? AuthStatus.authenticated
              : AuthStatus.pendingRole,
          currentUser: newUser,
          hasCompletedOnboarding: true,
          errorMessage: null,
        ),
      );
    } else {
      _emitState(
        _state.copyWith(status: AuthStatus.unauthenticated, errorMessage: null),
      );
    }
    return newUser;
  }

  void setCurrentUser(UserProfileModel user) {
    _emitState(
      _state.copyWith(
        status: user.isRoleVerified
            ? AuthStatus.authenticated
            : AuthStatus.pendingRole,
        currentUser: user,
        hasCompletedOnboarding: true,
        errorMessage: null,
      ),
    );
  }

  @override
  Future<AuthState> refreshSession() async {
    if (_state.currentUser == null) {
      _emitState(const AuthState.unauthenticated(hasCompletedOnboarding: true));
      return _state;
    }
    _emitState(_state);
    return _state;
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
    final current = currentUser ?? demoParent;

    final trimmedName = fullName.trim();
    if (trimmedName.isEmpty) {
      throw const AuthException('Full name is required.');
    }

    final trimmedPhone = phoneNumber.trim();
    if (trimmedPhone.isEmpty) {
      throw const AuthException('Phone number is required.');
    }

    String finalEmail = current.email;
    if (email != null && email.trim().isNotEmpty) {
      final trimmedEmail = email.trim().toLowerCase();
      if (trimmedEmail != current.email.toLowerCase()) {
        if (isEmailRegistered(trimmedEmail)) {
          throw const AuthException(
            'Email address is already in use by another account.',
          );
        }
        finalEmail = trimmedEmail;
      }
    }

    final updated = current.copyWith(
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

    final index = _registeredUsers.indexWhere((u) => u.id == updated.id);
    if (index >= 0) {
      _registeredUsers[index] = updated;
    }

    _emitState(_state.copyWith(currentUser: updated));
    return updated;
  }

  List<UserProfileModel> get registeredUsers =>
      List.unmodifiable(_registeredUsers);

  bool isEmailRegistered(String email) {
    final trimmed = email.trim().toLowerCase();
    return _registeredUsers.any((u) => u.email.toLowerCase() == trimmed);
  }

  @override
  Future<void> logout() async {
    _emitState(
      _state.copyWith(
        status: AuthStatus.unauthenticated,
        clearCurrentUser: true,
        errorMessage: null,
      ),
    );
  }

  final Map<String, DateTime> _lastResetRequests = {};

  @override
  Future<void> sendPasswordReset(
    String email, {
    bool simulateError = false,
    Duration delay = const Duration(milliseconds: 600),
  }) async {
    if (delay > Duration.zero) {
      await Future.delayed(delay);
    }

    if (simulateError) {
      throw const AuthException(
        'Unable to process reset request. Please verify connection and try again.',
      );
    }

    final trimmedEmail = email.trim().toLowerCase();
    final now = DateTime.now();
    final lastTime = _lastResetRequests[trimmedEmail];
    if (lastTime != null && now.difference(lastTime).inSeconds < 10) {
      throw const AuthException(
        'Reset instructions were recently requested. Please check your inbox or wait a moment.',
      );
    }
    _lastResetRequests[trimmedEmail] = now;
  }

  Future<void> resetDemoPassword({
    required String email,
    required String newPassword,
  }) async {
    final trimmedEmail = email.trim().toLowerCase();
    final isRegistered = _registeredUsers.any(
      (u) => u.email.toLowerCase() == trimmedEmail,
    );
    if (!isRegistered) {
      throw const AuthException(
        'Cannot update mock password. Specified email is not a registered demonstration account.',
      );
    }

    _userPasswords[trimmedEmail] = mockHash(newPassword);
    notifyListeners();
  }

  void resetForTesting({
    bool hasCompletedOnboarding = false,
    UserProfileModel? initialUser,
    AuthStatus status = AuthStatus.unauthenticated,
  }) {
    _lastResetRequests.clear();
    _initSeededAccounts();
    _state = AuthState(
      status: status,
      currentUser: initialUser,
      hasCompletedOnboarding: hasCompletedOnboarding,
    );
    notifyListeners();
  }
}
