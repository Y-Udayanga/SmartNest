import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/features/auth/data/models/auth_state.dart';
import 'package:smartnest/features/auth/data/models/user_profile_model.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/auth/presentation/screens/login_placeholder_screen.dart';
import 'package:smartnest/features/auth/presentation/screens/onboarding_placeholder_screen.dart';
import 'package:smartnest/features/auth/presentation/screens/pending_role_screen.dart';
import 'package:smartnest/features/auth/presentation/widgets/admin_placeholder_screen.dart';
import 'package:smartnest/features/auth/services/role_navigation_service.dart';
import 'package:smartnest/features/auth/services/startup_routing_handler.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_main_scaffold.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_main_scaffold.dart';

void main() {
  setUp(() {
    MockAuthRepository.instance.resetForTesting();
  });

  group('Role Guard & Startup Navigation Tests', () {
    const unverifiedProfile = UserProfileModel(
      id: 'test_user_unverified',
      fullName: 'Unverified User',
      email: 'pending@example.com',
      role: UserRole.parent,
      isRoleVerified: false,
      accountStatus: 'Pending Verification',
      pendingRole: 'parent',
    );

    const verifiedParentProfile = UserProfileModel(
      id: 'test_parent',
      fullName: 'Verified Parent',
      email: 'parent@example.com',
      role: UserRole.parent,
      isRoleVerified: true,
      accountStatus: 'Active',
    );

    const verifiedTeacherProfile = UserProfileModel(
      id: 'test_teacher',
      fullName: 'Verified Teacher',
      email: 'teacher@example.com',
      role: UserRole.teacher,
      isRoleVerified: true,
      accountStatus: 'Active',
    );

    const verifiedAdminProfile = UserProfileModel(
      id: 'test_admin',
      fullName: 'Verified Admin',
      email: 'admin@example.com',
      role: UserRole.admin,
      isRoleVerified: true,
      accountStatus: 'Active',
    );

    test('StartupRoutingHandler routes unverified users directly to PendingRoleScreen', () {
      // 1. PendingRole state
      const pendingState = AuthState.pendingRole(
        user: unverifiedProfile,
        message: 'Awaiting claims',
      );
      final dest1 = StartupRoutingHandler.resolveDestination(pendingState);
      expect(dest1, isA<PendingRoleScreen>());

      // 2. User has isRoleVerified = false
      const stateWithUnverified = AuthState(
        status: AuthStatus.authenticated,
        currentUser: unverifiedProfile,
        hasCompletedOnboarding: true,
      );
      final dest2 = StartupRoutingHandler.resolveDestination(
        stateWithUnverified,
      );
      expect(dest2, isA<PendingRoleScreen>());
    });

    test('StartupRoutingHandler routes verified users to their respective dashboards', () {
      const parentState = AuthState.authenticated(user: verifiedParentProfile);
      expect(
        StartupRoutingHandler.resolveDestination(parentState),
        isA<ParentMainScaffold>(),
      );

      const teacherState = AuthState.authenticated(
        user: verifiedTeacherProfile,
      );
      expect(
        StartupRoutingHandler.resolveDestination(teacherState),
        isA<TeacherMainScaffold>(),
      );

      const adminState = AuthState.authenticated(user: verifiedAdminProfile);
      expect(
        StartupRoutingHandler.resolveDestination(adminState),
        isA<AdminPlaceholderScreen>(),
      );
    });

    test('StartupRoutingHandler routes unauthenticated users properly', () {
      const firstLaunch = AuthState(
        status: AuthStatus.unauthenticated,
        hasCompletedOnboarding: false,
      );
      expect(
        StartupRoutingHandler.resolveDestination(firstLaunch),
        isA<OnboardingPlaceholderScreen>(),
      );

      const returningUser = AuthState(
        status: AuthStatus.unauthenticated,
        hasCompletedOnboarding: true,
      );
      expect(
        StartupRoutingHandler.resolveDestination(returningUser),
        isA<LoginPlaceholderScreen>(),
      );
    });

    test(
      'RoleNavigationService BLOCKS protected screens when isVerified is false',
      () {
        for (final role in UserRole.values) {
          final dest = RoleNavigationService.getDestinationForRole(
            role,
            isVerified: false,
          );
          expect(dest, isA<PendingRoleScreen>());
        }
      },
    );

    test('RoleNavigationService.getDestinationForUser checks verification', () {
      expect(
        RoleNavigationService.getDestinationForUser(null),
        isA<PendingRoleScreen>(),
      );
      expect(
        RoleNavigationService.getDestinationForUser(unverifiedProfile),
        isA<PendingRoleScreen>(),
      );
      expect(
        RoleNavigationService.getDestinationForUser(verifiedParentProfile),
        isA<ParentMainScaffold>(),
      );
      expect(
        RoleNavigationService.getDestinationForUser(verifiedTeacherProfile),
        isA<TeacherMainScaffold>(),
      );
      expect(
        RoleNavigationService.getDestinationForUser(verifiedAdminProfile),
        isA<AdminPlaceholderScreen>(),
      );
    });
  });

  group('PendingRoleScreen Widget Tests', () {
    testWidgets('Renders authorization pending UI with details and actions', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));

      final mockRepo = MockAuthRepository.instance;
      mockRepo.resetForTesting(
        initialUser: const UserProfileModel(
          id: 'test_pending',
          fullName: 'Saman Kumara',
          email: 'saman@example.com',
          role: UserRole.parent,
          isRoleVerified: false,
          accountStatus: 'Pending Verification',
        ),
        status: AuthStatus.pendingRole,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: PendingRoleScreen(authRepository: mockRepo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Authorization Pending'), findsOneWidget);
      expect(find.text('Role Status: Unverified'), findsOneWidget);
      expect(find.text('Saman Kumara'), findsOneWidget);
      expect(find.text('saman@example.com'), findsOneWidget);
      expect(find.text('Check Authorization Status'), findsOneWidget);
      expect(find.text('Sign Out'), findsOneWidget);

      // Tap Check Authorization Status
      await tester.tap(find.text('Check Authorization Status'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap Sign Out
      await tester.ensureVisible(find.text('Sign Out'));
      await tester.tap(find.text('Sign Out'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(mockRepo.currentUser, isNull);
      expect(mockRepo.state.isUnauthenticated, isTrue);
    });
  });
}
