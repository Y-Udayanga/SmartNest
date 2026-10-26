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

  void _initSeededAccounts() {
    _registeredUsers.clear();
    _userPasswords.clear();
    _registeredUsers.addAll([demoParent, demoTeacher, demoAdmin]);
    for (final acc in demoAccounts) {
      _userPasswords[acc.email.toLowerCase()] = acc.password;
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

    // Validate password against fixture
    final expectedPassword = _userPasswords[matchedUser.email.toLowerCase()] ?? defaultDemoPassword;
    final isPasswordValid = password == expectedPassword ||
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
  Future<UserProfileModel> demoLoginAsRole(UserRole role) async {
    final demo = demoAccounts.firstWhere(
      (d) => d.role == role,
      orElse: () => demoAccounts.first,
    );
    return login(demo.email, demo.password);
  }

  /// Mock account registration
  Future<UserProfileModel> register({
    required String fullName,
    required String email,
    required UserRole requestedRole,
    String? phoneNumber,
    String? password,
  }) async {
    _state = _state.copyWith(
      status: AuthStatus.authenticating,
      errorMessage: null,
    );
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 900));

    // Administrative roles are not obtainable via unrestricted self-registration
    final finalRole = requestedRole == UserRole.admin
        ? UserRole.parent
        : requestedRole;

    final newUser = UserProfileModel(
      id: 'user_reg_${DateTime.now().millisecondsSinceEpoch}',
      fullName: fullName,
      email: email.trim().toLowerCase(),
      role: finalRole,
      phoneNumber: phoneNumber ?? '+94 77 000 0000',
      accountStatus: 'Active',
      linkedChildren: finalRole == UserRole.parent ? ['child_1'] : const [],
      assignedClassroom: finalRole == UserRole.teacher
          ? 'Little Explorers'
          : null,
    );

    _registeredUsers.add(newUser);
    _userPasswords[newUser.email.toLowerCase()] = password ?? defaultDemoPassword;
    _state = _state.copyWith(
      status: AuthStatus.authenticated,
      currentUser: newUser,
      hasCompletedOnboarding: true,
      errorMessage: null,
    );
    notifyListeners();
    return newUser;
  }

  /// Mock logout - clears session and sets unauthenticated
  Future<void> logout() async {
    _state = _state.copyWith(
      status: AuthStatus.unauthenticated,
      currentUser: null,
    );
    notifyListeners();
  }

  /// Simulated password recovery
  Future<void> sendPasswordReset(String email) async {
    await Future.delayed(const Duration(milliseconds: 600));
  }

  /// Reset repository to a clean state (for testing)
  void resetForTesting({
    bool hasCompletedOnboarding = false,
    UserProfileModel? initialUser,
    AuthStatus status = AuthStatus.unauthenticated,
  }) {
    _initSeededAccounts();
    _state = AuthState(
      status: status,
      currentUser: initialUser,
      hasCompletedOnboarding: hasCompletedOnboarding,
    );
    notifyListeners();
  }
}
