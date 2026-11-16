import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/core/widgets/dashboard_footer.dart';
import 'package:smartnest/features/admin/presentation/widgets/admin_bottom_navigation.dart';
import 'package:smartnest/features/auth/data/models/auth_state.dart';
import 'package:smartnest/features/auth/data/models/user_profile_model.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/auth_repository.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/auth/presentation/screens/login_screen.dart';
import 'package:smartnest/features/auth/presentation/screens/pending_role_screen.dart';
import 'package:smartnest/features/auth/presentation/screens/splash_screen.dart';
import 'package:smartnest/features/admin/presentation/screens/admin_main_scaffold.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_main_scaffold.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_main_scaffold.dart';

class FakeUnverifiedAuthRepo extends Fake implements AuthRepository {
  @override
  Future<UserProfileModel> login(
    String email,
    String password, {
    Duration delay = Duration.zero,
  }) async {
    return const UserProfileModel(
      id: 'unverified_01',
      fullName: 'Pending Teacher',
      email: 'pending_teacher@smartnest.demo',
      role: UserRole.teacher,
      isRoleVerified: false,
      accountStatus: 'Pending Verification',
    );
  }
}

void main() {
  late MockAuthRepository mockRepo;

  setUp(() {
    mockRepo = MockAuthRepository.instance;
    mockRepo.resetForTesting();
  });

  group('Prompt 2 — Login and Guarded Role Navigation Tests', () {
    testWidgets(
      'Parent login routes directly to ParentMainScaffold and clears back-stack',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: LoginScreen(
              enableContinuousAnimation: false,
              authRepository: mockRepo,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        await tester.enterText(
          find.byType(TextFormField).first,
          'parent@smartnest.demo',
        );
        await tester.enterText(find.byType(TextFormField).last, 'Demo1234!');

        await tester.ensureVisible(find.text('Sign In'));
        await tester.tap(find.text('Sign In'));

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(ParentMainScaffold), findsOneWidget);
        expect(find.byType(LoginScreen), findsNothing);
      },
    );

    testWidgets(
      'Teacher login routes directly to TeacherMainScaffold and clears back-stack',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: LoginScreen(
              enableContinuousAnimation: false,
              authRepository: mockRepo,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        await tester.enterText(
          find.byType(TextFormField).first,
          'teacher@smartnest.demo',
        );
        await tester.enterText(find.byType(TextFormField).last, 'Demo1234!');

        await tester.ensureVisible(find.text('Sign In'));
        await tester.tap(find.text('Sign In'));

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(TeacherMainScaffold), findsOneWidget);
        expect(find.byType(LoginScreen), findsNothing);
      },
    );

    testWidgets(
      'Admin login routes to AdminMainScaffold and clears back-stack',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: LoginScreen(
              enableContinuousAnimation: false,
              authRepository: mockRepo,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        await tester.enterText(
          find.byType(TextFormField).first,
          'admin@smartnest.demo',
        );
        await tester.enterText(find.byType(TextFormField).last, 'Demo1234!');

        await tester.ensureVisible(find.text('Sign In'));
        await tester.tap(find.text('Sign In'));

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(AdminMainScaffold), findsOneWidget);
        expect(find.byType(AdminBottomNavigation), findsOneWidget);
        expect(find.byType(DashboardFooter), findsOneWidget);
        expect(find.textContaining('currently under development'), findsNothing);
        expect(find.byType(LoginScreen), findsNothing);
      },
    );

    testWidgets(
      'Unverified account login is blocked and redirected to PendingRoleScreen',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));

        final fakeRepo = FakeUnverifiedAuthRepo();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: LoginScreen(
              enableContinuousAnimation: false,
              authRepository: fakeRepo,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        await tester.enterText(
          find.byType(TextFormField).first,
          'pending_teacher@smartnest.demo',
        );
        await tester.enterText(find.byType(TextFormField).last, 'Demo1234!');

        await tester.ensureVisible(find.text('Sign In'));
        await tester.tap(find.text('Sign In'));

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));

        // Protected screen is strictly BLOCKED; user is on PendingRoleScreen
        expect(find.byType(TeacherMainScaffold), findsNothing);
        expect(find.byType(PendingRoleScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Invalid credentials displays error banner and preserves entered email',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: LoginScreen(
              enableContinuousAnimation: false,
              authRepository: mockRepo,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        await tester.enterText(
          find.byType(TextFormField).first,
          'unknown@example.com',
        );
        await tester.enterText(
          find.byType(TextFormField).last,
          'WrongPass123!',
        );

        await tester.ensureVisible(find.text('Sign In'));
        await tester.tap(find.text('Sign In'));

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));
        await tester.pump(const Duration(milliseconds: 600));

        expect(
          find.text('Invalid demo credentials. No user found for this email.'),
          findsOneWidget,
        );
        expect(find.text('unknown@example.com'), findsOneWidget);
        expect(find.byType(LoginScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Splash screen initializes with adapter and routes to role dashboard',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));

        mockRepo.resetForTesting(
          initialUser: MockAuthRepository.demoParent,
          status: AuthStatus.authenticated,
          hasCompletedOnboarding: true,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: SplashScreen(
              enableContinuousAnimation: false,
              minDisplayDuration: const Duration(milliseconds: 200),
              initDelay: const Duration(milliseconds: 100),
              authRepository: mockRepo,
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(ParentMainScaffold), findsOneWidget);
      },
    );
  });
}
