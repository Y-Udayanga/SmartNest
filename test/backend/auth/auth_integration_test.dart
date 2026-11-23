import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/auth/data/models/auth_state.dart';
import 'package:smartnest/features/auth/data/models/user_profile_model.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/auth_repository.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/auth/presentation/screens/login_screen.dart';
import 'package:smartnest/features/auth/presentation/screens/pending_role_screen.dart';
import 'package:smartnest/features/auth/presentation/widgets/role_guard.dart';

class FakeProductionAuthAdapter extends ChangeNotifier
    implements AuthRepository {
  @override
  AuthState get state => const AuthState(status: AuthStatus.unauthenticated);

  @override
  UserProfileModel? get currentUser => null;

  @override
  bool get hasCompletedOnboarding => true;

  @override
  bool get isLoggedIn => false;

  @override
  Stream<AuthState> get authStateStream => Stream.value(state);

  @override
  Stream<Map<String, dynamic>?> get tokenClaimsStream => Stream.value(null);

  @override
  Stream<UserProfileModel?> get userProfileStream => Stream.value(null);

  @override
  void completeOnboarding() {}

  @override
  Future<UserProfileModel> demoLoginAsRole(
    UserRole role, {
    Duration delay = Duration.zero,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<AuthState> initialize({
    bool simulateError = false,
    Duration delay = Duration.zero,
  }) async {
    return state;
  }

  @override
  Future<UserProfileModel> login(
    String email,
    String password, {
    Duration delay = Duration.zero,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> logout() async {}

  @override
  Future<AuthState> refreshSession() async => state;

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
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> sendPasswordReset(
    String email, {
    bool simulateError = false,
    Duration delay = Duration.zero,
  }) async {}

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
  }) {
    throw UnimplementedError();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Prompt 8 — Auth Emulator Integration & Module Regression Tests', () {
    late MockAuthRepository mockRepo;

    setUp(() {
      mockRepo = MockAuthRepository.instance;
      mockRepo.resetForTesting();
    });

    test('AuthRepositoryProvider allows runtime override for testing and live switching', () {
      final customRepo = MockAuthRepository.instance;
      AuthRepositoryProvider.setInstance(customRepo);
      expect(identical(AuthRepositoryProvider.instance, customRepo), isTrue);

      AuthRepositoryProvider.reset();
      expect(AuthRepositoryProvider.instance, isA<AuthRepository>());
    });

    testWidgets(
      'LoginScreen never exposes demo shortcuts or a public Admin option',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // 1. In Mock Mode (default): Demo shortcuts should be visible
        await tester.pumpWidget(
          MaterialApp(
            home: LoginScreen(
              enableContinuousAnimation: false,
              authRepository: mockRepo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('DEMO ACCOUNTS'), findsNothing);
        expect(find.text('Admin'), findsNothing);
        expect(find.text('Parent'), findsOneWidget);
        expect(find.text('Teacher'), findsOneWidget);

        // 2. In Live Mode: Demo shortcuts must be hidden
        final liveRepo = FakeProductionAuthAdapter();
        await tester.pumpWidget(
          MaterialApp(
            home: LoginScreen(
              enableContinuousAnimation: false,
              authRepository: liveRepo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('DEMO ACCOUNTS'), findsNothing);
      },
    );

    testWidgets(
      'Full regression: unverified user is blocked, verified user is admitted',
      (tester) async {
        // 1. Unverified user
        final unverified = UserProfileModel(
          id: 'unverified_reg_1',
          fullName: 'Pending Applicant',
          email: 'pending@smartnest.demo',
          role: UserRole.teacher,
          isRoleVerified: false,
          accountStatus: 'Pending Verification',
        );

        mockRepo.resetForTesting(
          status: AuthStatus.pendingRole,
          initialUser: unverified,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: RoleGuard(
              allowedRoles: const {UserRole.teacher},
              authRepository: mockRepo,
              child: const Text('Teacher Classroom Dashboard'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Teacher Classroom Dashboard'), findsNothing);
        expect(find.byType(PendingRoleScreen), findsOneWidget);

        // 2. Administrator provisions claims -> user becomes verified
        final verified = unverified.copyWith(
          isRoleVerified: true,
          nurseryId: 'nursery_colombo_01',
          assignedClassroomIds: ['class_01'],
          accountStatus: 'Active',
        );

        mockRepo.resetForTesting(
          status: AuthStatus.authenticated,
          initialUser: verified,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: RoleGuard(
              allowedRoles: const {UserRole.teacher},
              authRepository: mockRepo,
              child: const Text('Teacher Classroom Dashboard'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Teacher Classroom Dashboard'), findsOneWidget);
      },
    );
  });
}
