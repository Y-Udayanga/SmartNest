import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smartnest/features/auth/presentation/screens/login_placeholder_screen.dart';
import 'package:smartnest/features/auth/presentation/screens/onboarding_placeholder_screen.dart';
import 'package:smartnest/features/auth/presentation/screens/splash_screen.dart';
import 'package:smartnest/features/auth/presentation/widgets/admin_placeholder_screen.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_main_scaffold.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_main_scaffold.dart';

void main() {
  setUp(() {
    MockAuthRepository.instance.resetForTesting();
  });

  group('Animated Splash Screen Widget & UI Tests', () {
    testWidgets(
      'Renders SmartNest branding, application name, tagline, and preschool illustration',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 800));

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SplashScreen(
              autoNavigate: false,
              enableContinuousAnimation: false,
            ),
          ),
        );

        // Trigger initial entrance animations
        await tester.pump(const Duration(milliseconds: 300));

        // 1. App name & tagline
        expect(find.text('SmartNest ✨'), findsOneWidget);
        expect(find.text('Little Steps, Bright Futures!'), findsOneWidget);

        // 2. Preschool-themed illustration elements
        expect(find.text('Creativity'), findsOneWidget);
        expect(find.text('Learning'), findsOneWidget);
        expect(find.text('Play'), findsOneWidget);

        // 3. Loading state indicator
        expect(find.text('Preparing SmartNest...'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      },
    );

    testWidgets(
      'Adapts to compact / smaller Android devices without layout overflow',
      (tester) async {
        // iPhone SE / small Android phone size (320 x 568)
        await tester.binding.setSurfaceSize(const Size(320, 568));

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SplashScreen(
              autoNavigate: false,
              enableContinuousAnimation: false,
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 500));

        // Verify no overflow errors
        expect(tester.takeException(), isNull);
        expect(find.text('SmartNest ✨'), findsOneWidget);
        expect(find.text('Little Steps, Bright Futures!'), findsOneWidget);
      },
    );

    testWidgets(
      'Handles initialization error gracefully and renders retry UI and safe fallback',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 800));

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SplashScreen(
              autoNavigate: true,
              simulateError: true,
              enableContinuousAnimation: false,
              initDelay: Duration.zero,
              minDisplayDuration: Duration.zero,
            ),
          ),
        );

        // Settle simulated error frame
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        // Error message rendered
        expect(find.textContaining('Unable to initialize'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
        expect(find.text('Continue Anyway'), findsOneWidget);

        // Tap safe fallback button and verify navigation proceeds
        await tester.tap(find.text('Continue Anyway'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        // On first launch, navigates to Onboarding
        expect(find.byType(OnboardingPlaceholderScreen), findsOneWidget);
      },
    );
  });

  group('Startup Decision Flow & Routing Tests', () {
    testWidgets('First launch with no session navigates to Onboarding', (
      tester,
    ) async {
      MockAuthRepository.instance.resetForTesting(
        hasCompletedOnboarding: false,
      );

      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SplashScreen(
            autoNavigate: true,
            enableContinuousAnimation: false,
            initDelay: Duration.zero,
            minDisplayDuration: Duration.zero,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // Verified: navigated to Onboarding
      expect(find.byType(OnboardingPlaceholderScreen), findsOneWidget);
      expect(find.text('Welcome to SmartNest'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);
    });

    testWidgets('Returning unauthenticated user navigates to Login', (
      tester,
    ) async {
      MockAuthRepository.instance.resetForTesting(hasCompletedOnboarding: true);

      await tester.binding.setSurfaceSize(const Size(400, 800));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SplashScreen(
            autoNavigate: true,
            enableContinuousAnimation: false,
            initDelay: Duration.zero,
            minDisplayDuration: Duration.zero,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // Verified: navigated to Login
      expect(find.byType(LoginPlaceholderScreen), findsOneWidget);
      expect(find.text('Welcome Back'), findsOneWidget);
      expect(find.text('Login as Demo Parent'), findsOneWidget);
    });

    testWidgets(
      'Returning authenticated Parent navigates to Parent Home Dashboard',
      (tester) async {
        MockAuthRepository.instance.resetForTesting(
          hasCompletedOnboarding: true,
          initialUser: MockAuthRepository.demoParent,
        );

        await tester.binding.setSurfaceSize(null);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SplashScreen(
              autoNavigate: true,
              enableContinuousAnimation: false,
              initDelay: Duration.zero,
              minDisplayDuration: Duration.zero,
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        // Verified: navigated to ParentMainScaffold
        expect(find.byType(ParentMainScaffold), findsOneWidget);
        expect(find.textContaining('Amaya'), findsWidgets);
      },
    );

    testWidgets(
      'Returning authenticated Teacher navigates to Teacher Home Dashboard',
      (tester) async {
        MockAuthRepository.instance.resetForTesting(
          hasCompletedOnboarding: true,
          initialUser: MockAuthRepository.demoTeacher,
        );

        await tester.binding.setSurfaceSize(null);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SplashScreen(
              autoNavigate: true,
              enableContinuousAnimation: false,
              initDelay: Duration.zero,
              minDisplayDuration: Duration.zero,
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        // Verified: navigated to TeacherMainScaffold
        expect(find.byType(TeacherMainScaffold), findsOneWidget);
        expect(find.text('Little Explorers'), findsWidgets);
      },
    );

    testWidgets(
      'Returning authenticated Admin navigates to Admin Portal destination',
      (tester) async {
        MockAuthRepository.instance.resetForTesting(
          hasCompletedOnboarding: true,
          initialUser: MockAuthRepository.demoAdmin,
        );

        await tester.binding.setSurfaceSize(null);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SplashScreen(
              autoNavigate: true,
              enableContinuousAnimation: false,
              initDelay: Duration.zero,
              minDisplayDuration: Duration.zero,
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        // Verified: navigated to AdminPlaceholderScreen
        expect(find.byType(AdminPlaceholderScreen), findsOneWidget);
        expect(find.text('Welcome, Dr. Sarah Jenkins'), findsOneWidget);
        expect(find.text('Return to Login'), findsOneWidget);
      },
    );
  });
}
