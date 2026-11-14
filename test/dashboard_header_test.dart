import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/core/widgets/smartnest_dashboard_app_bar.dart';
import 'package:smartnest/features/admin/presentation/screens/admin_main_scaffold.dart';
import 'package:smartnest/features/admin/presentation/widgets/admin_app_bar.dart';
import 'package:smartnest/features/admin/presentation/screens/admin_profile_screen.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/auth/services/auth_session_controller.dart';
import 'package:smartnest/features/auth/presentation/screens/login_screen.dart';
import 'package:smartnest/features/auth/presentation/screens/user_profile_screen.dart';
import 'package:smartnest/features/auth/presentation/widgets/admin_placeholder_screen.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_main_scaffold.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_main_scaffold.dart';

void main() {
  setUp(() {
    AuthSessionController.instance.resetForTesting();
    MockAuthRepository.instance.resetForTesting();
  });

  group('SmartNestDashboardAppBar Component Tests', () {
    testWidgets('Renders branding, title, avatar, profile, and logout actions', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            appBar: SmartNestDashboardAppBar(
              role: UserRole.parent,
              title: 'Parent Portal',
              subtitle: 'Kasuni Perera • Parent',
              showNotification: true,
              unreadNotifications: 3,
            ),
            body: const Center(child: Text('Content')),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // SmartNest branding & title
      expect(find.byType(SmartNestDashboardAppBar), findsOneWidget);
      expect(find.text('Parent Portal'), findsOneWidget);
      expect(find.text('Kasuni Perera • Parent'), findsOneWidget);

      // Actions
      expect(find.byKey(const Key('dashboard_notification_button')), findsOneWidget);
      expect(find.byKey(const Key('dashboard_profile_button')), findsOneWidget);
      expect(find.byKey(const Key('dashboard_logout_button')), findsOneWidget);

      // Tapping profile opens UserProfileScreen
      await tester.tap(find.byKey(const Key('dashboard_profile_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(UserProfileScreen), findsOneWidget);
    });

    testWidgets('Logout action signs out and redirects to LoginScreen', (tester) async {
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);
      expect(MockAuthRepository.instance.isLoggedIn, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            appBar: const SmartNestDashboardAppBar(
              role: UserRole.parent,
              title: 'Parent Portal',
              confirmLogout: false,
            ),
            body: const Center(child: Text('Content')),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const Key('dashboard_logout_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(MockAuthRepository.instance.isLoggedIn, isFalse);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('Renders cleanly on 320x568 compact screen without overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            appBar: SmartNestDashboardAppBar(
              role: UserRole.teacher,
              title: 'Classroom Activities & Schedule',
              subtitle: 'Little Explorers • Dushmanthi Nanayakkara',
              showNotification: true,
              unreadNotifications: 2,
            ),
            body: const Center(child: Text('Content')),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
      expect(find.byType(SmartNestDashboardAppBar), findsOneWidget);
    });
  });

  group('Admin Dashboard Header Tests', () {
    testWidgets('AdminMainScaffold renders AdminAppBar with admin identifiers and profile entry', (tester) async {
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoAdmin);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminMainScaffold(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // Verify AdminAppBar and title
      expect(find.byType(AdminAppBar), findsOneWidget);
      expect(find.text('Nursery Administration'), findsOneWidget);

      // Verify legacy identifiers
      expect(find.byKey(const Key('admin_profile_button')), findsOneWidget);
      expect(find.byKey(const Key('admin_logout_button')), findsOneWidget);

      // Verify single AppBar (no duplicate)
      expect(find.byType(AppBar), findsOneWidget);

      // Profile navigation
      await tester.tap(find.byKey(const Key('admin_profile_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(AdminProfileScreen), findsOneWidget);
      expect(find.text('Dr. Sarah Jenkins'), findsWidgets);
    });

    testWidgets('Admin logout button signs out and navigates to LoginScreen', (tester) async {
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoAdmin);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminPlaceholderScreen(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      await tester.tap(find.byKey(const Key('admin_logout_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Are you sure you want to log out of SmartNest?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm_logout_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(MockAuthRepository.instance.isLoggedIn, isFalse);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('Admin header renders on 320x568 compact screen with 0 overflows', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoAdmin);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminMainScaffold(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(tester.takeException(), isNull);
    });
  });

  group('Parent Dashboard Header Tests', () {
    testWidgets('ParentMainScaffold displays shared header consistently across tabs with no duplicate app bars', (tester) async {
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoParent);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ParentMainScaffold(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // 1. Initial Home Tab
      expect(find.byType(SmartNestDashboardAppBar), findsOneWidget);
      expect(find.text('Parent Portal'), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget); // Exactly 1 AppBar

      // 2. Tap Activities Tab in BottomNavigationBar
      await tester.tap(find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.byIcon(Icons.palette_outlined),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.descendant(
        of: find.byType(SmartNestDashboardAppBar),
        matching: find.text('Daily Activities'),
      ), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);

      // 3. Tap Calendar Tab in BottomNavigationBar
      await tester.tap(find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.byIcon(Icons.calendar_month_outlined),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.descendant(
        of: find.byType(SmartNestDashboardAppBar),
        matching: find.text('Events & Calendar'),
      ), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);

      // 4. Tap Summary Tab in BottomNavigationBar
      await tester.tap(find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.byIcon(Icons.assessment_outlined),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.descendant(
        of: find.byType(SmartNestDashboardAppBar),
        matching: find.text('Child Summary'),
      ), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);

      // Profile button in header is accessible
      expect(find.byKey(const Key('dashboard_profile_button')), findsOneWidget);
    });

    testWidgets('Parent header component renders on 320x568 compact screen with 0 overflows', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            appBar: SmartNestDashboardAppBar(
              role: UserRole.parent,
              title: 'Parent Portal',
              subtitle: 'Amaya Perera • Kasuni Perera',
              showNotification: true,
              unreadNotifications: 2,
            ),
            body: const Center(child: Text('Content')),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
    });
  });

  group('Teacher Dashboard Header Tests', () {
    testWidgets('TeacherMainScaffold displays header and eliminates duplicate app bars across tabs', (tester) async {
      MockAuthRepository.instance.setCurrentUser(MockAuthRepository.demoTeacher);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const TeacherMainScaffold(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // Tab 0: Home
      expect(find.byType(SmartNestDashboardAppBar), findsOneWidget);
      expect(find.text('Teacher Portal'), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget); // Exactly 1 AppBar

      // Tab 1: Students
      await tester.tap(find.byIcon(Icons.groups_outlined));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('My Classroom'), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget); // Exactly 1 AppBar (no duplicate!)

      // Tab 2: Activities
      await tester.tap(find.byIcon(Icons.palette_outlined));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Classroom Activities & Schedule'), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);

      // Tab 3: Plans
      await tester.tap(find.byIcon(Icons.menu_book_outlined));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Lesson Plan Management'), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byType(TabBar), findsOneWidget);
      expect(find.text('Weekly Planner'), findsOneWidget);
      expect(find.text('All Lessons'), findsOneWidget);

      // Tab 4: Reports
      await tester.tap(find.byIcon(Icons.analytics_outlined));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Monthly Classroom Report'), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);
    });

    testWidgets('Teacher header component renders on 320x568 compact screen with 0 overflows', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            appBar: SmartNestDashboardAppBar(
              role: UserRole.teacher,
              title: 'Classroom Activities & Schedule',
              subtitle: 'Little Explorers • Dushmanthi Nanayakkara',
              showNotification: true,
              unreadNotifications: 2,
            ),
            body: const Center(child: Text('Content')),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
    });
  });
}
