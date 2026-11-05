import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/ai/data/repositories/ai_result_repository.dart';
import 'package:smartnest/features/ai/data/services/mock_ai_service.dart';
import 'package:smartnest/features/ai/presentation/controllers/ai_controller.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_activity_generator_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_assistant_home_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_parent_coach_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_story_generator_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_teacher_copilot_screen.dart';
import 'package:smartnest/features/ai/presentation/session/ai_activity_session.dart';
import 'package:smartnest/features/ai/presentation/session/ai_copilot_session.dart';
import 'package:smartnest/features/ai/presentation/session/ai_parent_coach_session.dart';
import 'package:smartnest/features/ai/presentation/session/ai_story_session.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';

void main() {
  setUp(() async {
    AIResultRepository.instance.resetSession();
    AICopilotSession.instance.reset();
    AIActivitySession.instance.reset();
    AIStorySession.instance.reset();
    AIParentCoachSession.instance.reset();
    AIController.instance.reset();
    MockAIService.instance.delay = Duration.zero;
    await MockAuthRepository.instance.logout();
  });

  Future<void> pumpHome(WidgetTester tester, UserRole role) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      role,
      delay: Duration.zero,
    );
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: AIAssistantHomeScreen()));
    await tester.pump();
  }

  testWidgets('a teacher can plan, save, and open the results library', (
    tester,
  ) async {
    await pumpHome(tester, UserRole.teacher);
    expect(find.text('AI Teacher Copilot'), findsOneWidget);
    expect(find.text('AI Parent Coach'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('ai-feature-teacherCopilot')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(AITeacherCopilotScreen), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('ai-composer-field')),
      'Suggest a fun counting activity for four-year-olds.',
    );
    await tester.tap(find.byKey(const Key('ai-send-button')));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Counting with Colorful Blocks'), findsOneWidget);

    final savedId = AIResultRepository.instance.results.single.id;
    await _reveal(tester, find.byKey(Key('copilot-save-$savedId')));
    await tester.tap(find.byKey(Key('copilot-save-$savedId')));
    await tester.pump();

    await tester.tap(find.byTooltip('Saved ideas'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('AI Results & Recommendations'), findsWidgets);
    expect(find.text('Counting with Colorful Blocks'), findsOneWidget);
    expect(find.text('Saved'), findsWidgets);
  });

  testWidgets('a parent can open every parent tool and the results library', (
    tester,
  ) async {
    await pumpHome(tester, UserRole.parent);
    expect(find.text('AI Activity Generator'), findsOneWidget);
    expect(find.text('AI Story Generator'), findsOneWidget);
    expect(find.text('AI Parent Coach'), findsOneWidget);
    expect(find.text('AI Teacher Copilot'), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey('ai-feature-activityGeneration')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(AIActivityGeneratorScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.byKey(const ValueKey('ai-feature-storyGeneration')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(AIStoryGeneratorScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.byKey(const ValueKey('ai-feature-parentCoaching')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(AIParentCoachScreen), findsOneWidget);
    expect(find.text('SmartNest Parent Coach'), findsWidgets);
    await tester.tap(find.byKey(const Key('coach-q-reading')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Make Reading a Happy Daily Habit'), findsWidgets);

    final guidance = AIResultRepository.instance.results.single;
    await _reveal(tester, find.byKey(Key('coach-save-${guidance.id}')));
    await tester.tap(find.byKey(Key('coach-save-${guidance.id}')));
    await tester.pump();
    await tester.tap(find.byKey(Key('coach-saved-${guidance.id}')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('AI Results & Recommendations'), findsWidgets);
    expect(find.text('Make Reading a Happy Daily Habit'), findsWidgets);
    expect(find.text('No matches for that search'), findsNothing);
  });

  testWidgets('an administrator does not receive the assistant tools', (
    tester,
  ) async {
    await pumpHome(tester, UserRole.admin);
    expect(find.text('AI Activity Generator'), findsNothing);
    expect(find.text('AI Teacher Copilot'), findsNothing);
    expect(find.text('AI Parent Coach'), findsNothing);
    expect(find.text('AI Story Generator'), findsNothing);
  });
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  final scrollables = find.byType(Scrollable);
  final count = scrollables.evaluate().length;
  await tester.scrollUntilVisible(
    finder,
    400,
    scrollable: scrollables.at(count - 1),
  );
  await tester.pump();
}
