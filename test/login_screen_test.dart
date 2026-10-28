import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:smartnest/features/auth/presentation/screens/login_screen.dart';
import 'package:smartnest/features/auth/presentation/screens/register_screen.dart';
import 'package:smartnest/features/auth/presentation/widgets/admin_placeholder_screen.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_main_scaffold.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_main_scaffold.dart';

void main() {
  setUp(() {
    MockAuthRepository.instance.resetForTesting();
  });

  group('Login Screen UI & Header Tests', () {
    testWidgets('Renders header, illustration, title, subtitle, and input fields', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Header & Branding
      expect(find.text('Welcome Back!'), findsOneWidget);
      expect(find.text('Sign in to continue your SmartNest journey.'), findsOneWidget);
      expect(find.text('SmartNest Portal'), findsOneWidget);

      // Form Labels & Fields
      expect(find.text('Email Address'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Forgot Password?'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);

      // Demo Accounts panel
      expect(find.text('DEMO ACCOUNTS'), findsOneWidget);
      expect(find.text('Parent'), findsOneWidget);
      expect(find.text('Teacher'), findsOneWidget);
      expect(find.text('Admin'), findsOneWidget);

      // Additional Actions
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Revisit Onboarding Tour'), findsOneWidget);
    });

    testWidgets('Toggles password visibility on eye icon tap', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Find password text field (second EditableText)
      final textFormFieldFinders = find.byType(EditableText);
      expect(textFormFieldFinders, findsNWidgets(2));

      // Initially obscured
      EditableText passwordField = tester.widget<EditableText>(textFormFieldFinders.at(1));
      expect(passwordField.obscureText, isTrue);

      // Tap toggle
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Now revealed
      passwordField = tester.widget<EditableText>(textFormFieldFinders.at(1));
      expect(passwordField.obscureText, isFalse);

      // Tap toggle again
      await tester.tap(find.byTooltip('Hide password'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Obscured again
      passwordField = tester.widget<EditableText>(textFormFieldFinders.at(1));
      expect(passwordField.obscureText, isTrue);
    });

    testWidgets('Adapts to compact 320x568 Android devices without layout overflow', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
      expect(find.text('Welcome Back!'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
    });
  });

  group('Login Form Validation Tests', () {
    testWidgets('Displays inline errors when submitting empty form', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // No errors initially before user interaction
      expect(find.text('Please enter your email address'), findsNothing);
      expect(find.text('Please enter your password'), findsNothing);

      // Tap Sign In with empty fields
      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Inline validation errors appear
      expect(find.text('Please enter your email address'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
    });

    testWidgets('Validates invalid email format', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Enter invalid email
      await tester.enterText(find.byType(EditableText).at(0), 'invalid-email');
      await tester.enterText(find.byType(EditableText).at(1), 'Demo1234!');
      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Please enter a valid email address'), findsOneWidget);
    });
  });

  group('Demo Accounts Panel & Autofill Tests', () {
    testWidgets('Tapping Parent demo card fills parent credentials', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap Parent demo card
      await tester.tap(find.text('Parent'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Check filled values
      expect(find.text('parent@smartnest.demo'), findsOneWidget);
      expect(find.text('Demo1234!'), findsOneWidget);
    });

    testWidgets('Tapping Teacher demo card fills teacher credentials', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap Teacher demo card
      await tester.tap(find.text('Teacher'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('teacher@smartnest.demo'), findsOneWidget);
      expect(find.text('Demo1234!'), findsOneWidget);
    });

    testWidgets('Tapping Admin demo card fills admin credentials', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap Admin demo card
      await tester.tap(find.text('Admin'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('admin@smartnest.demo'), findsOneWidget);
      expect(find.text('Demo1234!'), findsOneWidget);
    });
  });

  group('Authentication Flow & Role-Based Navigation Tests', () {
    testWidgets('Sign In as Parent navigates to ParentMainScaffold', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap Parent demo card & Sign In
      await tester.tap(find.text('Parent'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pump(const Duration(milliseconds: 600));

      // Navigated to ParentMainScaffold
      expect(find.byType(ParentMainScaffold), findsOneWidget);
      expect(MockAuthRepository.instance.currentUser?.role, UserRole.parent);
      expect(MockAuthRepository.instance.isLoggedIn, isTrue);
    });

    testWidgets('Sign In as Teacher navigates to TeacherMainScaffold', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap Teacher demo card & Sign In
      await tester.tap(find.text('Teacher'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pump(const Duration(milliseconds: 600));

      // Navigated to TeacherMainScaffold
      expect(find.byType(TeacherMainScaffold), findsOneWidget);
      expect(MockAuthRepository.instance.currentUser?.role, UserRole.teacher);
      expect(MockAuthRepository.instance.isLoggedIn, isTrue);
    });

    testWidgets('Sign In as Admin navigates to AdminPlaceholderScreen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 950));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap Admin demo card & Sign In
      await tester.tap(find.text('Admin'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pump(const Duration(milliseconds: 600));

      // Navigated to Admin destination
      expect(find.byType(AdminPlaceholderScreen), findsOneWidget);
      expect(MockAuthRepository.instance.currentUser?.role, UserRole.admin);
      expect(MockAuthRepository.instance.isLoggedIn, isTrue);
    });

    testWidgets('Incorrect credentials shows friendly error banner and preserves email', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Enter unregistered email & wrong password
      await tester.enterText(find.byType(EditableText).at(0), 'unknown@test.com');
      await tester.enterText(find.byType(EditableText).at(1), 'WrongPassword!');
      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pump(const Duration(milliseconds: 300));

      // Error message is displayed
      expect(find.textContaining('Invalid demo credentials'), findsOneWidget);

      // Email is preserved
      expect(find.text('unknown@test.com'), findsOneWidget);

      // Still on Login screen
      expect(find.text('Welcome Back!'), findsOneWidget);
    });
  });

  group('Additional Navigation Actions Tests', () {
    testWidgets('Forgot Password navigation opens ForgotPasswordScreen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Forgot Password?'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(ForgotPasswordScreen), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ForgotPasswordScreen),
          matching: find.text('Forgot Password?'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Create Account navigation opens RegisterScreen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Create Account'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(find.text('Join SmartNest'), findsOneWidget);
    });
  });
}
