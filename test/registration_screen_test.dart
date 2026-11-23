import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/auth/presentation/screens/pending_role_screen.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/auth/presentation/screens/register_screen.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_main_scaffold.dart';

void main() {
  setUp(() {
    MockAuthRepository.instance.resetForTesting();
  });

  group('Registration Screen UI & Header Tests', () {
    testWidgets('Renders header, nursery illustration, title, subtitle, and back button', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 900));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Header & Navigation
      expect(find.text('Join SmartNest'), findsOneWidget);
      expect(
        find.text("Let's begin a wonderful learning journey together!"),
        findsOneWidget,
      );
      expect(find.byKey(const Key('register_back_button')), findsOneWidget);
      expect(find.text('SmartNest Family'), findsOneWidget);

      // Section Headers
      expect(find.text('Requested User Role *'), findsOneWidget);
      expect(find.text('Personal Information'), findsOneWidget);
      expect(find.text('Security & Password'), findsOneWidget);
      expect(find.text('Terms & Privacy'), findsOneWidget);

      // Action Button
      expect(find.byKey(const Key('create_account_button')), findsOneWidget);
    });

    testWidgets('Toggles password visibility on both password fields', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 900));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Password toggle
      final passwordToggle = find.byKey(const Key('toggle_password_visibility'));
      await tester.ensureVisible(passwordToggle);
      await tester.tap(passwordToggle);
      await tester.pump();

      // Confirm password toggle
      final confirmToggle = find.byKey(const Key('toggle_confirm_password_visibility'));
      await tester.ensureVisible(confirmToggle);
      await tester.tap(confirmToggle);
      await tester.pump();

      expect(find.byIcon(Icons.visibility_outlined), findsNWidgets(2));
    });
  });

  group('Role Selection & Role-Specific Fields Tests', () {
    testWidgets('Displays Parent and Teacher role cards and excludes Admin', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 900));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Parent and Teacher cards exist
      expect(find.byKey(const Key('role_card_parent')), findsOneWidget);
      expect(find.byKey(const Key('role_card_teacher')), findsOneWidget);

      // Admin role must NOT be an option in registration
      expect(find.byKey(const Key('role_card_admin')), findsNothing);

      // Restricted notice
      expect(
        find.textContaining('Administrator accounts require institutional authorization'),
        findsOneWidget,
      );
    });

    testWidgets('Switches between Parent and Teacher role-specific fields', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1000));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Initial state: Parent selected -> Child field visible
      expect(find.text("Child's Full Name"), findsOneWidget);
      expect(find.text('Classroom / Nursery Reference'), findsNothing);

      // Switch to Teacher
      final teacherCard = find.byKey(const Key('role_card_teacher'));
      await tester.ensureVisible(teacherCard);
      await tester.tap(teacherCard);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // Teacher field visible
      expect(find.text('Classroom / Nursery Reference'), findsOneWidget);
      expect(find.text("Child's Full Name"), findsNothing);
      expect(
        find.textContaining('School association requires administrator verification'),
        findsOneWidget,
      );

      // Switch back to Parent
      final parentCard = find.byKey(const Key('role_card_parent'));
      await tester.ensureVisible(parentCard);
      await tester.tap(parentCard);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text("Child's Full Name"), findsOneWidget);
      expect(find.text('Classroom / Nursery Reference'), findsNothing);
    });
  });

  group('Password Strength Checklist Live Updating Tests', () {
    testWidgets('Updates checklist dynamically as password criteria are satisfied', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1000));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Initially 0 / 4 satisfied
      expect(find.text('0 / 4 satisfied'), findsOneWidget);

      final passwordField = find.widgetWithText(TextFormField, 'Create your password');
      final confirmField = find.widgetWithText(TextFormField, 'Re-enter your password');

      // Enter only letters (4 chars) -> satisfied: letter (1/4)
      await tester.ensureVisible(passwordField);
      await tester.enterText(passwordField, 'pass');
      await tester.pump();
      expect(find.text('1 / 4 satisfied'), findsOneWidget);

      // Add numbers and make length 8 -> satisfied: length, letter, number (3/4)
      await tester.enterText(passwordField, 'password123');
      await tester.pump();
      expect(find.text('3 / 4 satisfied'), findsOneWidget);

      // Enter matching confirm password -> satisfied: all 4 (4/4)
      await tester.ensureVisible(confirmField);
      await tester.enterText(confirmField, 'password123');
      await tester.pump();
      expect(find.text('4 / 4 satisfied'), findsOneWidget);
    });
  });

  group('Form Validation & Error Handling Tests', () {
    testWidgets('Shows validation errors when required fields are empty', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1000));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final createButton = find.byKey(const Key('create_account_button'));
      await tester.ensureVisible(createButton);
      await tester.tap(createButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Password checklist not satisfied banner
      expect(find.text('Please fulfill all password checklist requirements.'), findsOneWidget);
      expect(find.text('Full name is required'), findsOneWidget);
      expect(find.text('Email address is required'), findsOneWidget);
      expect(find.text('Phone number is required'), findsOneWidget);
    });

    testWidgets('Validates email format and phone number length', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1100));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final nameField = find.widgetWithText(TextFormField, 'e.g. Kasuni Perera');
      final emailField = find.widgetWithText(TextFormField, 'e.g. kasuni.perera@example.com');
      final phoneField = find.widgetWithText(TextFormField, 'e.g. +94 77 123 4567');
      final passwordField = find.widgetWithText(TextFormField, 'Create your password');
      final confirmField = find.widgetWithText(TextFormField, 'Re-enter your password');

      await tester.ensureVisible(nameField);
      await tester.enterText(nameField, 'Alice Test');

      await tester.ensureVisible(emailField);
      await tester.enterText(emailField, 'not-a-valid-email');

      await tester.ensureVisible(phoneField);
      await tester.enterText(phoneField, '123'); // too short

      await tester.ensureVisible(passwordField);
      await tester.enterText(passwordField, 'MockTestVal123!');

      await tester.ensureVisible(confirmField);
      await tester.enterText(confirmField, 'ValidPass123!');

      final termsCheckbox = find.byKey(const Key('terms_checkbox'));
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(termsCheckbox);
      await tester.pump();

      final createButton = find.byKey(const Key('create_account_button'));
      await tester.tap(createButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Please enter a valid email format'), findsOneWidget);
      expect(find.text('Phone number must be at least 7 digits'), findsOneWidget);
    });

    testWidgets('Rejects registration if terms checkbox is not checked', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1100));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final nameField = find.widgetWithText(TextFormField, 'e.g. Kasuni Perera');
      final emailField = find.widgetWithText(TextFormField, 'e.g. kasuni.perera@example.com');
      final phoneField = find.widgetWithText(TextFormField, 'e.g. +94 77 123 4567');
      final passwordField = find.widgetWithText(TextFormField, 'Create your password');
      final confirmField = find.widgetWithText(TextFormField, 'Re-enter your password');

      await tester.ensureVisible(nameField);
      await tester.enterText(nameField, 'Alice Test');

      await tester.ensureVisible(emailField);
      await tester.enterText(emailField, 'alice@example.com');

      await tester.ensureVisible(phoneField);
      await tester.enterText(phoneField, '+94 77 123 4567');

      await tester.ensureVisible(passwordField);
      await tester.enterText(passwordField, 'MockTestVal123!');

      await tester.ensureVisible(confirmField);
      await tester.enterText(confirmField, 'ValidPass123!');

      // Do NOT check terms
      final createButton = find.byKey(const Key('create_account_button'));
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(createButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        find.text('You must accept the Terms and Privacy Policy to create an account.'),
        findsOneWidget,
      );
    });
  });

  group('Duplicate Email Handling Tests', () {
    testWidgets('Rejects duplicate email with user-friendly error message banner', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1100));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final nameField = find.widgetWithText(TextFormField, 'e.g. Kasuni Perera');
      final emailField = find.widgetWithText(TextFormField, 'e.g. kasuni.perera@example.com');
      final phoneField = find.widgetWithText(TextFormField, 'e.g. +94 77 123 4567');
      final passwordField = find.widgetWithText(TextFormField, 'Create your password');
      final confirmField = find.widgetWithText(TextFormField, 'Re-enter your password');

      await tester.ensureVisible(nameField);
      await tester.enterText(nameField, 'Duplicate Parent');

      // Use seeded demo parent email
      await tester.ensureVisible(emailField);
      await tester.enterText(emailField, 'parent@smartnest.demo');

      await tester.ensureVisible(phoneField);
      await tester.enterText(phoneField, '+94 77 999 8888');

      await tester.ensureVisible(passwordField);
      await tester.enterText(passwordField, 'MockTestVal123!');

      await tester.ensureVisible(confirmField);
      await tester.enterText(confirmField, 'ValidPass123!');

      final termsCheckbox = find.byKey(const Key('terms_checkbox'));
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(termsCheckbox);
      await tester.pump();

      final createButton = find.byKey(const Key('create_account_button'));
      await tester.tap(createButton);

      // Pump asynchronous register
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 950));
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        find.text('An account with this email address already exists. Please sign in or use another email.'),
        findsOneWidget,
      );
    });
  });

  group('Successful Registration & Dialog Routing Tests', () {
    testWidgets('Creates Parent account, displays confirmation dialog, and pops back to login', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1100));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final nameField = find.widgetWithText(TextFormField, 'e.g. Kasuni Perera');
      final emailField = find.widgetWithText(TextFormField, 'e.g. kasuni.perera@example.com');
      final phoneField = find.widgetWithText(TextFormField, 'e.g. +94 77 123 4567');
      final childField = find.widgetWithText(TextFormField, 'e.g. Amaya Perera');
      final passwordField = find.widgetWithText(TextFormField, 'Create your password');
      final confirmField = find.widgetWithText(TextFormField, 'Re-enter your password');

      await tester.ensureVisible(nameField);
      await tester.enterText(nameField, 'Nimali Fernando');

      await tester.ensureVisible(emailField);
      await tester.enterText(emailField, 'nimali@example.com');

      await tester.ensureVisible(phoneField);
      await tester.enterText(phoneField, '+94 77 444 5555');

      await tester.ensureVisible(childField);
      await tester.enterText(childField, 'Sahan Fernando');

      await tester.ensureVisible(passwordField);
      await tester.enterText(passwordField, 'MockTestVal123!');

      await tester.ensureVisible(confirmField);
      await tester.enterText(confirmField, 'SecureNest2026!');

      final termsCheckbox = find.byKey(const Key('terms_checkbox'));
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(termsCheckbox);
      await tester.pump();

      final createButton = find.byKey(const Key('create_account_button'));
      await tester.tap(createButton);

      // Pump asynchronous register
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 950));
      await tester.pump(const Duration(milliseconds: 200));

      // Confirmation dialog presented
      expect(find.text('Welcome to SmartNest!'), findsOneWidget);
      expect(find.text('Your account has been created.'), findsOneWidget);
      expect(find.descendant(of: find.byType(Dialog), matching: find.text('Nimali Fernando')), findsOneWidget);
      expect(find.descendant(of: find.byType(Dialog), matching: find.text('nimali@example.com')), findsOneWidget);
      expect(find.descendant(of: find.byType(Dialog), matching: find.text('Sahan Fernando')), findsOneWidget);
      expect(find.text('Pending Verification'), findsWidgets);
      expect(find.text('Sign In with New Account'), findsOneWidget);
      expect(find.text('View Verification Status'), findsOneWidget);

      // Verify repository contains this new registered user
      expect(MockAuthRepository.instance.isEmailRegistered('nimali@example.com'), isTrue);

      // Tap Sign In with New Account -> dismisses dialog and screen
      final signInButton = find.text('Sign In with New Account');
      await tester.tap(signInButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    });

    testWidgets('Creates Teacher account and waits for role verification', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Select Teacher role
      final teacherCard = find.byKey(const Key('role_card_teacher'));
      await tester.ensureVisible(teacherCard);
      await tester.tap(teacherCard);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final nameField = find.widgetWithText(TextFormField, 'e.g. Kasuni Perera');
      final emailField = find.widgetWithText(TextFormField, 'e.g. kasuni.perera@example.com');
      final phoneField = find.widgetWithText(TextFormField, 'e.g. +94 77 123 4567');
      final schoolField = find.widgetWithText(TextFormField, 'e.g. Little Explorers or SN-COLOMBO-2026');
      final passwordField = find.widgetWithText(TextFormField, 'Create your password');
      final confirmField = find.widgetWithText(TextFormField, 'Re-enter your password');

      await tester.ensureVisible(nameField);
      await tester.enterText(nameField, 'Ruwan Silva');

      await tester.ensureVisible(emailField);
      await tester.enterText(emailField, 'ruwan.teacher@example.com');

      await tester.ensureVisible(phoneField);
      await tester.enterText(phoneField, '+94 71 222 3333');

      await tester.ensureVisible(schoolField);
      await tester.enterText(schoolField, 'Sunshine Preschool');

      await tester.ensureVisible(passwordField);
      await tester.enterText(passwordField, 'MockTestVal123!');

      await tester.ensureVisible(confirmField);
      await tester.enterText(confirmField, 'TeacherSecret99!');

      final termsCheckbox = find.byKey(const Key('terms_checkbox'));
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(termsCheckbox);
      await tester.pump();

      final createButton = find.byKey(const Key('create_account_button'));
      await tester.tap(createButton);

      // Pump asynchronous register
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 950));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Welcome to SmartNest!'), findsOneWidget);
      expect(find.descendant(of: find.byType(Dialog), matching: find.text('Ruwan Silva')), findsOneWidget);
      expect(find.descendant(of: find.byType(Dialog), matching: find.text('ruwan.teacher@example.com')), findsOneWidget);
      expect(find.text('Pending Verification'), findsWidgets);

      // Tap Go to Dashboard
      final dashboardButton = find.text('View Verification Status');
      await tester.tap(dashboardButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // Successfully navigated to TeacherMainScaffold
      expect(find.byType(PendingRoleScreen), findsOneWidget);
      expect(MockAuthRepository.instance.currentUser?.fullName, 'Ruwan Silva');
      expect(MockAuthRepository.instance.currentUser?.role, UserRole.teacher);
    });
  });

  group('Small Screen Responsiveness', () {
    testWidgets('Renders properly without overflow on compact 320x568 screen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Join SmartNest'), findsOneWidget);
      expect(find.byKey(const Key('role_card_parent')), findsOneWidget);
      expect(find.byKey(const Key('role_card_teacher')), findsOneWidget);
    });
  });
}
