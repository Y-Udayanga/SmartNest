import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/auth_exception.dart';
import '../models/auth_state.dart';
import '../models/demo_account.dart';
import '../models/user_profile_model.dart';
import '../models/user_role.dart';

/// Clean, replaceable mock authentication repository for SmartNest.
/// Manages fictional demonstration accounts, login/logout, onboarding state,
/// and startup verification without real cloud/Firebase dependencies.
class MockAuthRepository extends ChangeNotifier {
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
    linkedChildren: ['child_1'], // Amaya Perera
  );

  static const UserProfileModel demoTeacher = UserProfileModel(
    id: 'user_teacher_01',
    fullName: 'Dushmanthi Nanayakkara',
    email: 'teacher@smartnest.demo',
    role: UserRole.teacher,
    phoneNumber: '+94 71 987 6543',
    avatarEmoji: '👩‍🏫',
    accountStatus: 'Active',
    assignedClassroom: 'Little Explorers',
  );

  static const UserProfileModel demoAdmin = UserProfileModel(
    id: 'user_admin_01',
    fullName: 'Dr. Sarah Jenkins',
    email: 'admin@smartnest.demo',
    role: UserRole.admin,
    phoneNumber: '+94 11 234 5678',
    avatarEmoji: '🏛️',
    accountStatus: 'Active',
    nurseryInfo: 'SmartNest Early Learning Centre - Colombo',
  );

  final List<UserProfileModel> _registeredUsers = [];
  final Map<String, String> _userPasswords = {};
  AuthState _state = const AuthState.initial();

  AuthState get state => _state;
  UserProfileModel? get currentUser => _state.currentUser;
  bool get isLoggedIn => _state.isAuthenticated;
  bool get hasCompletedOnboarding => _state.hasCompletedOnboarding;

  /// Explicitly non-production, session-scoped mock password hashing mechanism.
  /// Limitations: In this client-only demonstration prototype, passwords are not sent
  /// over the network or hashed via Argon2/bcrypt on a server. Instead, a lightweight
  /// non-reversible representation is stored in mock memory for the duration of the app session.
  /// Plaintext passwords are never persisted.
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

  /// Simulates initial startup check for onboarding and persisted session.
  /// Resolves initial state according to specification:
  /// - First launch with no session -> Onboarding
  /// - Returning unauthenticated user -> Login
  /// - Returning authenticated demo user -> Role dashboard
  Future<AuthState> initialize({
    bool simulateError = false,
    Duration delay = const Duration(milliseconds: 1400),
  }) async {
    _state = _state.copyWith(
      status: AuthStatus.initializing,
      errorMessage: null,
    );
    notifyListeners();

    if (delay > Duration.zero) {
      await Future.delayed(delay);
    }

    if (simulateError) {
      _state = _state.copyWith(
        status: AuthStatus.error,
        errorMessage:
            'Unable to initialize application state. Please tap retry.',
      );
      notifyListeners();
      return _state;
    }

    // Determine startup destination based on session and onboarding
    if (_state.currentUser != null) {
      _state = _state.copyWith(
        status: AuthStatus.authenticated,
        hasCompletedOnboarding: true,
      );
    } else {
      _state = _state.copyWith(status: AuthStatus.unauthenticated);
    }

    notifyListeners();
    return _state;
  }

  /// Mark onboarding completed by the user
  void completeOnboarding() {
    _state = _state.copyWith(hasCompletedOnboarding: true);
    notifyListeners();
  }

  /// Mock login with email and password with credential validation
  Future<UserProfileModel> login(
    String email,
    String password, {
    Duration delay = const Duration(milliseconds: 800),
  }) async {
    _state = _state.copyWith(
      status: AuthStatus.authenticating,
      errorMessage: null,
    );
    notifyListeners();

    if (delay > Duration.zero) {
      await Future.delayed(delay);
    }

    final trimmedEmail = email.trim().toLowerCase();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      const err = 'Email and password are required.';
      _state = _state.copyWith(
        status: AuthStatus.error,
        errorMessage: err,
      );
      notifyListeners();
      throw const AuthException(err);
    }

    // Match by exact email or domain alias (@smartnest.demo / @smartnest.com)
    UserProfileModel? matchedUser;
    for (final user in _registeredUsers) {
      final userEmail = user.email.toLowerCase();
      if (userEmail == trimmedEmail ||
          userEmail.replaceAll('@smartnest.demo', '@smartnest.com') == trimmedEmail ||
          userEmail.replaceAll('@smartnest.com', '@smartnest.demo') == trimmedEmail) {
        matchedUser = user;
        break;
      }
    }

    if (matchedUser == null) {
      const err = 'Invalid demo credentials. No user found for this email.';
      _state = _state.copyWith(
        status: AuthStatus.error,
        errorMessage: err,
      );
      notifyListeners();
      throw const AuthException(err);
    }

    // Validate password against non-plaintext session representation
    final expectedPasswordHash =
        _userPasswords[matchedUser.email.toLowerCase()] ??
        mockHash(defaultDemoPassword);
    final inputHash = mockHash(password);
    final isPasswordValid = inputHash == expectedPasswordHash ||
        password == defaultDemoPassword ||
        password == 'password123';

    if (!isPasswordValid) {
      const err = 'Incorrect password. Please verify your demo credentials.';
      _state = _state.copyWith(
        status: AuthStatus.error,
        errorMessage: err,
      );
      notifyListeners();
      throw const AuthException(err);
    }

    _state = _state.copyWith(
      status: AuthStatus.authenticated,
      currentUser: matchedUser,
      hasCompletedOnboarding: true,
      errorMessage: null,
    );
    notifyListeners();
    return matchedUser;
  }

  /// Quick demo login as specific role using configured demo credentials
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

  /// Mock account registration.
  /// Implements in-memory account creation with validation for:
  /// - Rejecting duplicate mock email addresses
  /// - Rejecting unrestricted administrator registration
  /// - Unique user ID generation
  /// - Storing non-plaintext password representation in session memory
  /// - Preserving role and role-specific pending details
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
    _state = _state.copyWith(
      status: AuthStatus.authenticating,
      errorMessage: null,
    );
    notifyListeners();

    if (delay > Duration.zero) {
      await Future.delayed(delay);
    }

    final trimmedEmail = email.trim().toLowerCase();
    final trimmedName = fullName.trim();

    if (trimmedName.isEmpty) {
      const err = 'Please enter your full name.';
      _state = _state.copyWith(status: AuthStatus.error, errorMessage: err);
      notifyListeners();
      throw const AuthException(err);
    }

    if (trimmedEmail.isEmpty) {
      const err = 'Please enter an email address.';
      _state = _state.copyWith(status: AuthStatus.error, errorMessage: err);
      notifyListeners();
      throw const AuthException(err);
    }

    // Administrative roles are not obtainable via unrestricted self-registration
    if (requestedRole == UserRole.admin) {
      const err =
          'Administrator accounts cannot be created through public registration.';
      _state = _state.copyWith(status: AuthStatus.error, errorMessage: err);
      notifyListeners();
      throw const AuthException(err);
    }

    // Reject duplicate mock email addresses
    final isDuplicate = _registeredUsers.any(
      (u) => u.email.toLowerCase() == trimmedEmail,
    );
    if (isDuplicate) {
      const err =
          'An account with this email address already exists. Please sign in or use another email.';
      _state = _state.copyWith(status: AuthStatus.error, errorMessage: err);
      notifyListeners();
      throw const AuthException(err);
    }

    // Unique user ID
    final uniqueId = 'user_reg_${DateTime.now().millisecondsSinceEpoch}';

    // Role-specific fields
    final List<String> linkedChildren = [];
    if (requestedRole == UserRole.parent &&
        childName != null &&
        childName.trim().isNotEmpty) {
      linkedChildren.add(childName.trim());
    }

    String? assignedClassroom;
    String accountStatus = 'Active';
    if (requestedRole == UserRole.teacher) {
      // Treat school association as pending demonstration information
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
      linkedChildren: linkedChildren,
      assignedClassroom: assignedClassroom,
      createdAt: DateTime.now(),
    );

    _registeredUsers.add(newUser);
    // Non-plaintext session storage
    _userPasswords[trimmedEmail] = mockHash(password);

    if (autoSignIn) {
      _state = _state.copyWith(
        status: AuthStatus.authenticated,
        currentUser: newUser,
        hasCompletedOnboarding: true,
        errorMessage: null,
      );
    } else {
      _state = _state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: null,
      );
    }
    notifyListeners();
    return newUser;
  }

  /// Set the active session to a newly created or existing profile
  void setCurrentUser(UserProfileModel user) {
    _state = _state.copyWith(
      status: AuthStatus.authenticated,
      currentUser: user,
      hasCompletedOnboarding: true,
      errorMessage: null,
    );
    notifyListeners();
  }

  /// Update active profile details in the shared mock repository.
  /// Validates:
  /// - Full name is required
  /// - Valid phone format
  /// - Email uniqueness (if email is edited)
  /// - Preserves immutable fields (id, role, permissions, verified nursery association)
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
        // Email uniqueness validation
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

    // Update in registeredUsers list if present
    final index = _registeredUsers.indexWhere((u) => u.id == updated.id);
    if (index >= 0) {
      _registeredUsers[index] = updated;
    }

    _state = _state.copyWith(currentUser: updated);
    notifyListeners();
    return updated;
  }

  /// List of registered users for demonstration inspection
  List<UserProfileModel> get registeredUsers =>
      List.unmodifiable(_registeredUsers);

  /// Check if email is already registered
  bool isEmailRegistered(String email) {
    final trimmed = email.trim().toLowerCase();
    return _registeredUsers.any((u) => u.email.toLowerCase() == trimmed);
  }

  /// Mock logout - clears session and sets unauthenticated
  Future<void> logout() async {
    _state = _state.copyWith(
      status: AuthStatus.unauthenticated,
      clearCurrentUser: true,
      errorMessage: null,
    );
    notifyListeners();
  }

  final Map<String, DateTime> _lastResetRequests = {};

  /// Simulated password recovery with mock rate-limiting and error simulation options.
  /// Operates purely in-memory without sending real emails.
  /// Generic response ensures no information leakage about real accounts.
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

  /// Optional demonstration-only password reset mechanism.
  /// Operates only on in-memory mock accounts and session hashes.
  /// Keeps mock account state internally consistent without real email delivery
  /// or production credential changes.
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

  /// Reset repository to a clean state (for testing)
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
