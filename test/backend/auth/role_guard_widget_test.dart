import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/auth/data/models/auth_state.dart';
import 'package:smartnest/features/auth/data/models/user_profile_model.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/auth/presentation/screens/pending_role_screen.dart';
import 'package:smartnest/features/auth/presentation/widgets/authenticated_scope.dart';
import 'package:smartnest/features/auth/presentation/widgets/role_guard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Prompt 7 — Auth Guard Widgets & Context Contract Tests', () {
    late MockAuthRepository mockRepo;

    setUp(() {
      mockRepo = MockAuthRepository.instance;
      mockRepo.resetForTesting();
    });

    testWidgets('RoleGuard blocks unauthenticated user and displays fallback', (
      tester,
    ) async {
      mockRepo.resetForTesting(
        status: AuthStatus.unauthenticated,
        initialUser: null,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: RoleGuard(
            allowedRoles: const {UserRole.teacher},
            authRepository: mockRepo,
            child: const Text('Protected Teacher Content'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Protected Teacher Content'), findsNothing);
      expect(find.text('Sign In Required'), findsOneWidget);
    });

    testWidgets(
      'RoleGuard quarantines unverified account into PendingRoleScreen',
      (tester) async {
        final unverifiedUser = UserProfileModel(
          id: 'unverified_uid_1',
          fullName: 'Pending Teacher',
          email: 'teacher.pending@smartnest.demo',
          role: UserRole.teacher,
          isRoleVerified: false,
          accountStatus: 'Pending Verification',
        );

        mockRepo.resetForTesting(
          status: AuthStatus.pendingRole,
          initialUser: unverifiedUser,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: RoleGuard(
              allowedRoles: const {UserRole.teacher},
              authRepository: mockRepo,
              child: const Text('Protected Teacher Content'),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Protected Teacher Content'), findsNothing);
        expect(find.byType(PendingRoleScreen), findsOneWidget);
        expect(find.text('Authorization Pending'), findsOneWidget);
      },
    );

    testWidgets(
      'RoleGuard denies access to unauthorized role (Parent accessing Teacher area)',
      (tester) async {
        mockRepo.resetForTesting(
          status: AuthStatus.authenticated,
          initialUser: MockAuthRepository.demoParent,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: RoleGuard(
              allowedRoles: const {UserRole.teacher, UserRole.admin},
              authRepository: mockRepo,
              child: const Text('Protected Teacher Area'),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Protected Teacher Area'), findsNothing);
        expect(find.text('Access Denied'), findsOneWidget);
        expect(
          find.textContaining('Parents cannot access this area'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'RoleGuard grants access to authorized role with verified claims',
      (tester) async {
        mockRepo.resetForTesting(
          status: AuthStatus.authenticated,
          initialUser: MockAuthRepository.demoTeacher,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: RoleGuard(
              allowedRoles: const {UserRole.teacher},
              authRepository: mockRepo,
              child: const Text('Protected Teacher Area'),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Protected Teacher Area'), findsOneWidget);
        expect(find.text('Access Denied'), findsNothing);
      },
    );

    testWidgets('AuthenticatedScope provides typed context to descendants', (
      tester,
    ) async {
      mockRepo.resetForTesting(
        status: AuthStatus.authenticated,
        initialUser: MockAuthRepository.demoParent,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AuthenticatedScope(
            authRepository: mockRepo,
            child: Builder(
              builder: (context) {
                final authContext = AuthenticatedScope.of(context);
                return Column(
                  children: [
                    Text('UID: ${authContext?.uid}'),
                    Text('Role: ${authContext?.role.id}'),
                    Text('Verified: ${authContext?.isRoleVerified}'),
                  ],
                );
              },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text('UID: ${MockAuthRepository.demoParent.id}'),
        findsOneWidget,
      );
      expect(find.text('Role: parent'), findsOneWidget);
      expect(find.text('Verified: true'), findsOneWidget);
    });
  });
}
