import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/auth/presentation/screens/login_placeholder_screen.dart';
import 'package:smartnest/features/auth/presentation/screens/onboarding_screen.dart';
import 'package:smartnest/features/auth/presentation/widgets/onboarding_page_indicator.dart';

void main() {
  setUp(() {
    MockAuthRepository.instance.resetForTesting(hasCompletedOnboarding: false);
  });

  group('Onboarding Screens UI & Visual Design Tests', () {
    testWidgets('Renders Page 1 - Welcome to SmartNest with branding, title, and illustration', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const OnboardingScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Page 1 Content
      expect(find.text('Welcome to SmartNest!'), findsOneWidget);
      expect(
        find.text('A smarter, happier way to connect families, teachers, and nursery schools.'),
        findsOneWidget,
      );
      expect(find.text('Preschool Community'), findsOneWidget);
      expect(find.text('SmartNest Early Learning'), findsOneWidget);

      // Controls
      expect(find.text('Skip'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      expect(find.text('Back'), findsNothing); // Hidden on first page
      expect(find.byType(OnboardingPageIndicator), findsOneWidget);
    });

    testWidgets('Adapts to small Android device displays without layout overflow', (tester) async {
      // iPhone SE / small Android device (320 x 568)
      await tester.binding.setSurfaceSize(const Size(320, 568));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const OnboardingScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
      expect(find.text('Welcome to SmartNest!'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
    });
  });

  group('Onboarding Navigation & Page Sequence Tests', () {
    testWidgets('Navigates sequentially through all 4 pages using Next button', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const OnboardingScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // --- PAGE 1: Welcome ---
      expect(find.text('Welcome to SmartNest!'), findsOneWidget);

      // Tap Next -> Page 2
      await tester.tap(find.widgetWithText(ElevatedButton, 'Next'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      // --- PAGE 2: Stay Connected ---
      expect(find.text('Every Little Moment Matters'), findsOneWidget);
      expect(
        find.text('Parents can follow their child\'s activities, attendance, meals, and nursery experiences.'),
        findsOneWidget,
      );
      expect(find.text('Stay Connected'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget); // Back button now available

      // Tap Next -> Page 3
      await tester.tap(find.widgetWithText(ElevatedButton, 'Next'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      // --- PAGE 3: Empower Teachers ---
      expect(find.text('Making Teaching Easier'), findsOneWidget);
      expect(
        find.text('Help teachers manage classrooms, record observations, plan lessons, and organize daily activities.'),
        findsOneWidget,
      );
      expect(find.text('Empower Teachers'), findsOneWidget);

      // Tap Next -> Page 4
      await tester.tap(find.widgetWithText(ElevatedButton, 'Next'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      // --- PAGE 4: Grow Together ---
      expect(find.text('Learning Together, Every Day'), findsOneWidget);
      expect(
        find.text('SmartNest brings families and educators together with helpful tools and AI-inspired learning experiences.'),
        findsOneWidget,
      );
      expect(find.text('Grow Together'), findsOneWidget);

      // Final page controls: Skip is hidden, Get Started is visible
      expect(find.text('Skip'), findsNothing);
      expect(find.text('Get Started'), findsOneWidget);
    });

    testWidgets('Navigates backwards using Back button', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const OnboardingScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Advance to Page 2
      await tester.tap(find.widgetWithText(ElevatedButton, 'Next'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Every Little Moment Matters'), findsOneWidget);

      // Tap bottom Back button
      await tester.tap(find.widgetWithText(OutlinedButton, 'Back'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      // Back on Page 1
      expect(find.text('Welcome to SmartNest!'), findsOneWidget);
    });

    testWidgets('Supports horizontal swipe gestures to change pages', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const OnboardingScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Fling/drag left on the PageView to swipe to Page 2
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      // Verified: swiped to Page 2
      expect(find.text('Every Little Moment Matters'), findsOneWidget);
    });

    testWidgets('Jumps to page when tapping on page indicator dot', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const OnboardingScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Find indicator dots
      final indicator = find.byType(OnboardingPageIndicator);
      expect(indicator, findsOneWidget);

      // Tap on the 3rd dot (index 2: Empower Teachers)
      final dots = find.descendant(of: indicator, matching: find.byType(GestureDetector));
      expect(dots, findsNWidgets(4));
      await tester.tap(dots.at(2));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      // Verified: jumped to Page 3
      expect(find.text('Making Teaching Easier'), findsOneWidget);
    });
  });

  group('Onboarding Completion & Exit Flow Tests', () {
    testWidgets('Tapping Skip completes onboarding and navigates to Login', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const OnboardingScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Verify onboarding not completed initially
      expect(MockAuthRepository.instance.hasCompletedOnboarding, isFalse);

      // Tap Skip button
      await tester.tap(find.text('Skip'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));

      // Verified: flag stored and navigated to Login
      expect(MockAuthRepository.instance.hasCompletedOnboarding, isTrue);
      expect(find.byType(LoginPlaceholderScreen), findsOneWidget);
      expect(find.text('Welcome Back!'), findsOneWidget);
    });

    testWidgets('Tapping Get Started on final page completes onboarding and navigates to Login', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const OnboardingScreen(enableContinuousAnimation: false),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Advance through all 4 pages
      for (int i = 0; i < 3; i++) {
        await tester.tap(find.widgetWithText(ElevatedButton, 'Next'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));
      }

      expect(find.text('Get Started'), findsOneWidget);
      expect(MockAuthRepository.instance.hasCompletedOnboarding, isFalse);

      // Tap Get Started
      await tester.tap(find.widgetWithText(ElevatedButton, 'Get Started'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));

      // Verified: completed onboarding and reached Login
      expect(MockAuthRepository.instance.hasCompletedOnboarding, isTrue);
      expect(find.byType(LoginPlaceholderScreen), findsOneWidget);
      expect(find.text('Welcome Back!'), findsOneWidget);
    });

    testWidgets('Revisiting onboarding from Login screen opens OnboardingScreen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginPlaceholderScreen(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Find Revisit button
      final revisitButton = find.text('Revisit Onboarding Tour');
      expect(revisitButton, findsOneWidget);

      await tester.tap(revisitButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      // Verified: back in OnboardingScreen
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.text('Welcome to SmartNest!'), findsOneWidget);
    });
  });
}
