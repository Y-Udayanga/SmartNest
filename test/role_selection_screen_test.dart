import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/auth/presentation/screens/register_screen.dart';
import 'package:smartnest/features/auth/presentation/screens/role_selection_screen.dart';
import 'package:smartnest/features/auth/presentation/widgets/admin_placeholder_screen.dart';
import 'package:smartnest/features/auth/presentation/widgets/role_selection_illustration.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_main_scaffold.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_main_scaffold.dart';

Future<void> _ensureVisibleAndTap(WidgetTester tester, Finder finder, {bool settle = true}) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  final center = tester.getCenter(finder);
  final viewportHeight = tester.binding.renderViews.first.size.height;
  if (center.dy > viewportHeight - 80) {
    await tester.drag(find.byType(SingleChildScrollView).last, const Offset(0, -150));
    await tester.pump();
  }
  await tester.tap(finder);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }
}

void main() {
  setUp(() {
    MockAuthRepository.instance.resetForTesting();
  });

  group('Role Selection Screen UI & Header Tests', () {
    testWidgets('Renders header, illustration, title, subtitle, and all 3 role cards', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 950));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RoleSelectionScreen(
            mode: RoleSelectionMode.demoEntry,
            enableContinuousAnimation: false,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Header, Title and Subtitle
      expect(find.text('How Will You Use SmartNest?'), findsOneWidget);
      expect(
        find.text('Choose your place in our learning community.'),
        findsOneWidget,
      );
      expect(find.byType(RoleSelectionIllustration), findsOneWidget);

      // Parent Role Card
      expect(find.byKey(const Key('role_card_parent')), findsOneWidget);
      expect(find.text("I'm a Parent"), findsOneWidget);
      expect(
        find.text("Stay connected with your child's daily nursery experiences."),
        findsOneWidget,
      );
      expect(find.text('Daily activities'), findsOneWidget);
      expect(find.text('Attendance'), findsAtLeastNWidgets(1));
      expect(find.text('Meals'), findsOneWidget);
      expect(find.text('Events'), findsOneWidget);
      expect(find.text('Child learning summary'), findsOneWidget);

      // Teacher Role Card
      expect(find.byKey(const Key('role_card_teacher')), findsOneWidget);
      expect(find.text("I'm a Teacher"), findsOneWidget);
      expect(
        find.text("Manage your classroom and celebrate every child's learning journey."),
        findsOneWidget,
      );
      expect(find.text('Student management'), findsOneWidget);
      expect(find.text('Activities'), findsOneWidget);
      expect(find.text('Observations'), findsOneWidget);
      expect(find.text('Lesson planning'), findsOneWidget);

      // Administrator Role Card
      expect(find.byKey(const Key('role_card_admin')), findsOneWidget);
      expect(find.text("I'm an Administrator"), findsOneWidget);
      expect(
        find.text("Manage nursery operations, staff, and classroom information."),
        findsOneWidget,
      );
      expect(find.text('Nursery management'), findsOneWidget);
      expect(find.text('Staff management'), findsOneWidget);
      expect(find.text('Classroom administration'), findsOneWidget);
      expect(find.text('Reports'), findsOneWidget);

      // Continue Button
      expect(find.byKey(const Key('role_selection_continue_button')), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });
  });

  group('Registration Mode Tests', () {
    testWidgets('Allows selecting Parent and Teacher, but restricts Administrator with clear feedback', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1100));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RoleSelectionScreen(
            mode: RoleSelectionMode.registration,
            enableContinuousAnimation: false,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('REGISTRATION MODE'), findsOneWidget);
      expect(find.text('RESTRICTED'), findsOneWidget);

      // Tap Teacher card to select it
      await _ensureVisibleAndTap(tester, find.byKey(const Key('role_card_teacher')));

      // Tap Admin card - should NOT select Admin and should show restriction alert
      await _ensureVisibleAndTap(tester, find.byKey(const Key('role_card_admin')));

      expect(find.byKey(const Key('role_selection_alert_banner')), findsOneWidget);
      expect(
        find.text('Administrator accounts require authorized preschool provisioning and cannot be created via public registration.'),
        findsOneWidget,
      );
    });

    testWidgets('Tapping Continue in Registration Mode pops with selected role', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1100));

      UserRole? returnedRole;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                key: const Key('open_role_screen'),
                onPressed: () async {
                  final result = await Navigator.of(context).push<UserRole>(
                    MaterialPageRoute(
                      builder: (_) => const RoleSelectionScreen(
                        mode: RoleSelectionMode.registration,
                        enableContinuousAnimation: false,
                      ),
                    ),
                  );
                  returnedRole = result;
                },
                child: const Text('Open Roles'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_role_screen')));
      await tester.pumpAndSettle();

      // Select Teacher
      await _ensureVisibleAndTap(tester, find.byKey(const Key('role_card_teacher')));

      // Tap Continue
      await _ensureVisibleAndTap(tester, find.byKey(const Key('role_selection_continue_button')));

      // Should have returned Teacher role to caller
      expect(returnedRole, UserRole.teacher);
      expect(find.byKey(const Key('open_role_screen')), findsOneWidget);
    });
  });

  group('Demo Entry Mode & Role-Based Navigation Tests', () {
    testWidgets('Demo Entry allows selecting Admin and navigates to AdminPlaceholderScreen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RoleSelectionScreen(
            mode: RoleSelectionMode.demoEntry,
            enableContinuousAnimation: false,
            demoLoginDelay: Duration.zero,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('DEMO EXPLORATION MODE'), findsOneWidget);

      // Select Administrator
      await _ensureVisibleAndTap(tester, find.byKey(const Key('role_card_admin')));

      // Tap Continue
      await _ensureVisibleAndTap(tester, find.byKey(const Key('role_selection_continue_button')));

      // Admin screen is reached
      expect(find.byType(AdminPlaceholderScreen), findsOneWidget);
      expect(MockAuthRepository.instance.currentUser?.role, UserRole.admin);
    });

    testWidgets('Demo Entry allows selecting Teacher and navigates to TeacherMainScaffold', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RoleSelectionScreen(
            mode: RoleSelectionMode.demoEntry,
            enableContinuousAnimation: false,
            demoLoginDelay: Duration.zero,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Select Teacher
      await _ensureVisibleAndTap(tester, find.byKey(const Key('role_card_teacher')));

      // Tap Continue
      await _ensureVisibleAndTap(tester, find.byKey(const Key('role_selection_continue_button')), settle: false);

      // Teacher dashboard is reached
      expect(find.byType(TeacherMainScaffold), findsOneWidget);
      expect(MockAuthRepository.instance.currentUser?.role, UserRole.teacher);
    });

    testWidgets('Demo Entry allows selecting Parent and navigates to ParentMainScaffold', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RoleSelectionScreen(
            mode: RoleSelectionMode.demoEntry,
            enableContinuousAnimation: false,
            demoLoginDelay: Duration.zero,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Select Parent (default)
      await _ensureVisibleAndTap(tester, find.byKey(const Key('role_card_parent')));

      // Tap Continue
      await _ensureVisibleAndTap(tester, find.byKey(const Key('role_selection_continue_button')), settle: false);

      // Parent dashboard is reached
      expect(find.byType(ParentMainScaffold), findsOneWidget);
      expect(MockAuthRepository.instance.currentUser?.role, UserRole.parent);
    });
  });

  group('Authenticated Mode & Prevention of Self-Elevation Tests', () {
    testWidgets('Authenticated user role is locked and cannot self-elevate to Teacher or Admin', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));

      // Set logged-in parent
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RoleSelectionScreen(
            mode: RoleSelectionMode.authenticated,
            enableContinuousAnimation: false,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('ACTIVE PROFILE: Parent'), findsOneWidget);
      expect(find.textContaining('Kasuni Perera'), findsOneWidget);

      // Attempt to tap Teacher card
      await _ensureVisibleAndTap(tester, find.byKey(const Key('role_card_teacher')));

      // Security notice is displayed
      expect(find.byKey(const Key('role_selection_alert_banner')), findsOneWidget);
      expect(
        find.text('Role assignment is fixed to your authenticated profile. Ordinary selection cannot elevate or alter account privileges.'),
        findsOneWidget,
      );

      // Attempt to tap Admin card
      await _ensureVisibleAndTap(tester, find.byKey(const Key('role_card_admin')));

      expect(find.byKey(const Key('role_selection_alert_banner')), findsOneWidget);

      // Tap Continue -> strictly routes to ParentMainScaffold (no self-elevation!)
      await _ensureVisibleAndTap(tester, find.byKey(const Key('role_selection_continue_button')), settle: false);

      expect(find.byType(ParentMainScaffold), findsOneWidget);
      expect(MockAuthRepository.instance.currentUser?.role, UserRole.parent);
    });
  });

  group('Integration with RegisterScreen Tests', () {
    testWidgets('Tapping Explore Roles on RegisterScreen opens RoleSelectionScreen and updates chosen role', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Find and tap explore_roles_button
      final exploreBtn = find.byKey(const Key('explore_roles_button'));
      await _ensureVisibleAndTap(tester, exploreBtn);

      // RoleSelectionScreen is open
      expect(find.byType(RoleSelectionScreen), findsOneWidget);

      // Select Teacher
      await _ensureVisibleAndTap(tester, find.byKey(const Key('role_card_teacher')));

      // Tap Continue to return to RegisterScreen
      await _ensureVisibleAndTap(tester, find.byKey(const Key('role_selection_continue_button')));

      // Back on RegisterScreen with Teacher fields displayed
      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(find.byKey(const Key('school_ref_field')), findsOneWidget);
    });
  });

  group('Small Screen Responsiveness Tests', () {
    testWidgets('Renders properly without overflow on compact 320x568 screen in all modes', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));

      // Test in Registration Mode
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RoleSelectionScreen(
            mode: RoleSelectionMode.registration,
            enableContinuousAnimation: false,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);

      // Scroll through content
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Test in Demo Entry Mode
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RoleSelectionScreen(
            mode: RoleSelectionMode.demoEntry,
            enableContinuousAnimation: false,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    });
  });
}
