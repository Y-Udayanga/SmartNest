import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/auth/data/models/auth_exception.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/auth/presentation/screens/forgot_password_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Prompt 6 — Firebase Password Recovery & Verification Tests', () {
    late MockAuthRepository mockRepo;

    setUp(() {
      mockRepo = MockAuthRepository.instance;
      mockRepo.resetForTesting();
    });

    test('sendPasswordReset succeeds with generic confirmation (anti-account-enumeration)', () async {
      // Submitting an email (whether existing or non-existing) must not throw
      await expectLater(
        mockRepo.sendPasswordReset(
          'parent@smartnest.demo',
          delay: Duration.zero,
        ),
        completes,
      );

      // Even for an unknown email address, it must complete safely without disclosing account absence
      mockRepo.resetForTesting();
      await expectLater(
        mockRepo.sendPasswordReset(
          'unknown.parent@smartnest.demo',
          delay: Duration.zero,
        ),
        completes,
      );
    });

    test(
      'sendPasswordReset enforces rate limiting throttle within 10s',
      () async {
        const email = 'throttle.test@smartnest.demo';
        await mockRepo.sendPasswordReset(email, delay: Duration.zero);

        // Immediate second request must trigger throttle exception
        expect(
          () => mockRepo.sendPasswordReset(email, delay: Duration.zero),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'message',
              contains('Reset instructions were recently requested'),
            ),
          ),
        );
      },
    );

    test('sendPasswordReset handles connection errors securely without leaking secrets', () async {
      expect(
        () => mockRepo.sendPasswordReset(
          'user@example.com',
          simulateError: true,
          delay: Duration.zero,
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Unable to process reset request'),
          ),
        ),
      );
    });

    testWidgets(
      'ForgotPasswordScreen submits reset and displays generic confirmation',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: ForgotPasswordScreen(
              enableContinuousAnimation: false,
              authRepository: mockRepo,
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Enter email
        final emailField = find.byType(TextFormField);
        expect(emailField, findsOneWidget);
        await tester.enterText(emailField, 'test.reset@smartnest.demo');
        await tester.pumpAndSettle();

        // Submit
        final submitButton = find.byKey(
          const Key('send_reset_instructions_button'),
        );
        expect(submitButton, findsOneWidget);
        await tester.tap(submitButton);
        await tester.pumpAndSettle();

        // Verify generic confirmation screen
        expect(find.text('Request Received!'), findsOneWidget);
        expect(
          find.textContaining('test.reset@smartnest.demo'),
          findsOneWidget,
        );
      },
    );
  });
}
