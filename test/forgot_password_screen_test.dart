import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:smartnest/features/auth/presentation/widgets/forgot_password_illustration.dart';

class _TestNavigatorObserver extends NavigatorObserver {
  bool wasPopped = false;

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    wasPopped = true;
    super.didPop(route, previousRoute);
  }
}

void main() {
  setUp(() {
    MockAuthRepository.instance.resetForTesting();
  });

  group('Forgot Password Screen UI & Header Tests', () {
    testWidgets('Renders header, title, subtitle, illustration, back button and input', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ForgotPasswordScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Header, Title and Subtitle
      expect(find.text('Forgot Password?'), findsOneWidget);
      expect(
        find.text("Don't worry! We'll help you find your way back."),
        findsOneWidget,
      );
      expect(find.byType(ForgotPasswordIllustration), findsOneWidget);
      expect(find.byKey(const Key('forgot_password_back_button')), findsOneWidget);

      // Form Field & Button
      expect(find.text('Email Address'), findsOneWidget);
      expect(find.byKey(const Key('forgot_password_email_field')), findsOneWidget);
      expect(find.text('e.g. parent@smartnest.demo'), findsOneWidget);
      expect(find.byKey(const Key('send_reset_instructions_button')), findsOneWidget);
      expect(find.byKey(const Key('back_to_login_link_button')), findsOneWidget);
    });

    testWidgets('Tapping back button pops navigator', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      final observer = _TestNavigatorObserver();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          navigatorObservers: [observer],
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                key: const Key('open_forgot_screen_btn'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ForgotPasswordScreen(enableContinuousAnimation: false),
                  ),
                ),
                child: const Text('Open Forgot Screen'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_forgot_screen_btn')));
      await tester.pumpAndSettle();

      final backBtn = find.byKey(const Key('forgot_password_back_button'));
      await tester.tap(backBtn);
      await tester.pumpAndSettle();

      expect(observer.wasPopped, isTrue);
    });
  });

  group('Form Validation & Error Handling Tests', () {
    testWidgets('Displays validation error when submitting empty email', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ForgotPasswordScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final submitBtn = find.byKey(const Key('send_reset_instructions_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Please enter your email address'), findsOneWidget);
    });

    testWidgets('Displays validation error when email format is invalid', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ForgotPasswordScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final emailField = find.byKey(const Key('forgot_password_email_field'));
      await tester.enterText(emailField, 'not-an-email');

      final submitBtn = find.byKey(const Key('send_reset_instructions_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Please enter a valid email address'), findsOneWidget);
    });

    testWidgets('Displays error banner when request simulation fails', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ForgotPasswordScreen(
            enableContinuousAnimation: false,
            simulateErrorOnSubmit: true,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final emailField = find.byKey(const Key('forgot_password_email_field'));
      await tester.enterText(emailField, 'parent@smartnest.demo');

      final submitBtn = find.byKey(const Key('send_reset_instructions_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.byKey(const Key('forgot_password_error_banner')), findsOneWidget);
      expect(
        find.text('Unable to process reset request. Please verify connection and try again.'),
        findsOneWidget,
      );
    });

    testWidgets('Handles repeated submissions with cooldown message', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 900));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ForgotPasswordScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final emailField = find.byKey(const Key('forgot_password_email_field'));
      await tester.enterText(emailField, 'parent@smartnest.demo');

      final submitBtn = find.byKey(const Key('send_reset_instructions_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);

      // Finish first submission
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));

      // Now on confirmation screen
      expect(find.text('Request Received!'), findsOneWidget);

      // Tap "Request for Another Email"
      final anotherBtn = find.byKey(const Key('reset_another_email_button'));
      await tester.ensureVisible(anotherBtn);
      await tester.tap(anotherBtn);
      await tester.pumpAndSettle();

      // Submit immediately again for same email (within 10s cooldown)
      final emailFieldAgain = find.byKey(const Key('forgot_password_email_field'));
      await tester.enterText(emailFieldAgain, 'parent@smartnest.demo');
      final submitBtnAgain = find.byKey(const Key('send_reset_instructions_button'));
      await tester.ensureVisible(submitBtnAgain);
      await tester.tap(submitBtnAgain);

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));

      expect(
        find.text('Reset instructions were recently requested. Please check your inbox or wait a moment.'),
        findsOneWidget,
      );
    });
  });

  group('Successful Password Reset Flow & Confirmation Tests', () {
    testWidgets('Submits valid email, displays confirmation screen with demonstration message and returns to login', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 950));

      final observer = _TestNavigatorObserver();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          navigatorObservers: [observer],
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                key: const Key('open_forgot_screen_btn_2'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ForgotPasswordScreen(enableContinuousAnimation: false),
                  ),
                ),
                child: const Text('Open Forgot Screen'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_forgot_screen_btn_2')));
      await tester.pumpAndSettle();

      final emailField = find.byKey(const Key('forgot_password_email_field'));
      await tester.enterText(emailField, 'kasuni.perera@example.com');

      final submitBtn = find.byKey(const Key('send_reset_instructions_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);

      // Verify loading state indicator
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Finish async delay
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();

      // Confirmation screen displayed
      expect(find.text('Request Received!'), findsOneWidget);
      expect(find.text('Password recovery instructions are on their way.'), findsOneWidget);
      expect(find.text('kasuni.perera@example.com'), findsOneWidget);

      // Suggested demonstration message
      expect(
        find.text(
          'This is a SmartNest demonstration. In the full application, password reset instructions would be sent to your registered email address.',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('No real-world email was dispatched'),
        findsOneWidget,
      );

      // Return to Login button pops back
      final returnLoginBtn = find.byKey(const Key('return_to_login_button'));
      await tester.ensureVisible(returnLoginBtn);
      await tester.tap(returnLoginBtn);
      await tester.pumpAndSettle();

      expect(observer.wasPopped, isTrue);
    });

    testWidgets('Generic confirmation does not disclose whether unregistered email exists', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 950));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ForgotPasswordScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Enter an arbitrary unseeded email
      final emailField = find.byKey(const Key('forgot_password_email_field'));
      await tester.enterText(emailField, 'unregistered.random@unknown-domain.com');

      final submitBtn = find.byKey(const Key('send_reset_instructions_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();

      // Displays identical generic confirmation
      expect(find.text('Request Received!'), findsOneWidget);
      expect(find.text('unregistered.random@unknown-domain.com'), findsOneWidget);
      expect(
        find.text(
          'This is a SmartNest demonstration. In the full application, password reset instructions would be sent to your registered email address.',
        ),
        findsOneWidget,
      );
    });
  });

  group('Optional Demo-Only Password Reset Flow Tests', () {
    testWidgets('Toggles demo reset accordion, validates password rules, and updates mock password in session', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1100));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ForgotPasswordScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Submit demo account email
      final emailField = find.byKey(const Key('forgot_password_email_field'));
      await tester.enterText(emailField, 'teacher@smartnest.demo');

      final submitBtn = find.byKey(const Key('send_reset_instructions_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();

      // Open demo reset accordion
      final accordionToggle = find.byKey(const Key('toggle_demo_reset_accordion'));
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(accordionToggle);
      await tester.pumpAndSettle();

      expect(find.text('Target Mock Account: teacher@smartnest.demo'), findsOneWidget);
      expect(find.byKey(const Key('demo_new_password_field')), findsOneWidget);

      // Enter short password and attempt update
      final newPassField = find.byKey(const Key('demo_new_password_field'));
      await tester.enterText(newPassField, 'short');
      await tester.pump();

      final executeBtn = find.byKey(const Key('execute_demo_reset_button'));
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(executeBtn);
      await tester.pump();

      expect(
        find.text('Please ensure the new password is at least 8 characters with a letter and a number.'),
        findsOneWidget,
      );

      // Enter valid password meeting requirements
      await tester.enterText(newPassField, 'NewTeacherPass2026!');
      await tester.pump();
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -200));
      await tester.pumpAndSettle();
      await tester.tap(executeBtn);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Demo password for "teacher@smartnest.demo" updated for this session!'),
        findsOneWidget,
      );

      // Verify login with new password succeeds in MockAuthRepository
      final teacherUser = await MockAuthRepository.instance.login(
        'teacher@smartnest.demo',
        'NewTeacherPass2026!',
        delay: Duration.zero,
      );
      expect(teacherUser.email, 'teacher@smartnest.demo');
    });
  });

  group('Small Screen Responsiveness', () {
    testWidgets('Renders properly without overflow on compact 320x568 screen in both states', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ForgotPasswordScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Forgot Password?'), findsOneWidget);
      expect(find.byKey(const Key('send_reset_instructions_button')), findsOneWidget);

      // Transition to confirmation
      final emailField = find.byKey(const Key('forgot_password_email_field'));
      await tester.enterText(emailField, 'test@smartnest.demo');

      final submitBtn = find.byKey(const Key('send_reset_instructions_button'));
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -150));
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();

      expect(find.text('Request Received!'), findsOneWidget);
      expect(find.byKey(const Key('return_to_login_button')), findsOneWidget);
    });
  });
}
