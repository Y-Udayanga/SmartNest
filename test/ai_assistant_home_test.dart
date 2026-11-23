import 'package:smartnest/features/ai/domain/ai_account_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/ai/data/models/ai_feature_type.dart';
import 'package:smartnest/features/ai/data/repositories/ai_result_repository.dart';
import 'package:smartnest/features/ai/data/services/mock_ai_service.dart';
import 'package:smartnest/features/ai/presentation/controllers/ai_controller.dart';
import 'package:smartnest/features/ai/presentation/session/ai_activity_session.dart';
import 'package:smartnest/features/ai/presentation/session/ai_copilot_session.dart';
import 'package:smartnest/features/ai/presentation/session/ai_parent_coach_session.dart';
import 'package:smartnest/features/ai/presentation/session/ai_story_session.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_assistant_home_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_story_generator_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_teacher_copilot_screen.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';

void main() {
  setUp(() async {
    AiAccountSession.instance.useDemonstration();
    AIResultRepository.instance.resetSession();
    AICopilotSession.instance.reset();
    AIActivitySession.instance.reset();
    AIStorySession.instance.reset();
    AIParentCoachSession.instance.reset();
    AIController.instance.reset();
    MockAIService.instance.delay = Duration.zero;
    await MockAuthRepository.instance.logout();
  });

  Future<void> signIn(UserRole role) {
    return MockAuthRepository.instance.demoLoginAsRole(
      role,
      delay: Duration.zero,
    );
  }

  Future<void> pumpHome(WidgetTester tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.binding.setSurfaceSize(const Size(400, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: AIAssistantHomeScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  test(
    'controller rejects an empty prompt and blocks admin generation',
    () async {
      await signIn(UserRole.parent);
      final empty = await AIController.instance.submit(
        type: AIFeatureType.activityGeneration,
        prompt: '   ',
      );
      expect(empty, isNull);
      expect(AIController.instance.errorMessage, contains('few words'));
      expect(AIResultRepository.instance.results, isEmpty);

      await signIn(UserRole.admin);
      final blocked = await AIController.instance.submit(
        type: AIFeatureType.activityGeneration,
        prompt: 'Suggest a color-learning activity',
      );
      expect(blocked, isNull);
      expect(AIResultRepository.instance.results, isEmpty);
    },
  );

  test('controller ignores a second request while one is generating', () async {
    MockAIService.instance.delay = const Duration(milliseconds: 150);
    await signIn(UserRole.parent);
    final first = AIController.instance.submit(
      type: AIFeatureType.activityGeneration,
      prompt: 'Suggest a color-learning activity',
    );
    final second = await AIController.instance.submit(
      type: AIFeatureType.storyGeneration,
      prompt: 'Create a bedtime story about a friendly moon',
    );
    expect(second, isNull);
    final created = await first;
    expect(created, isNotNull);
    expect(created!.content.toLowerCase(), isNot(contains('amaya')));
    expect(created.parameters.containsKey('childId'), isFalse);
    expect(created.toIntegrationPayload().containsKey('ownerUserId'), isFalse);
  });

  testWidgets('parent home shows parent tools and hides the teacher copilot', (
    tester,
  ) async {
    await signIn(UserRole.parent);
    await pumpHome(tester);

    expect(find.text('Meet Your SmartNest AI Buddy!'), findsOneWidget);
    expect(
      find.text('Your little helper for big learning moments!'),
      findsOneWidget,
    );
    expect(find.text('AI Activity Generator'), findsOneWidget);
    expect(find.text('AI Story Generator'), findsOneWidget);
    expect(find.text('AI Parent Coach'), findsOneWidget);
    expect(find.text('AI Teacher Copilot'), findsNothing);
    expect(find.text('Need Some Inspiration?'), findsOneWidget);
    expect(find.text('No AI results yet'), findsOneWidget);
  });

  testWidgets('teacher home shows the copilot and hides parent coach', (
    tester,
  ) async {
    await signIn(UserRole.teacher);
    await pumpHome(tester);

    expect(find.text('AI Teacher Copilot'), findsOneWidget);
    expect(find.text('AI Parent Coach'), findsNothing);
    expect(find.text('Plan a fun counting lesson'), findsOneWidget);
  });

  testWidgets('admin home does not offer parent or teacher generators', (
    tester,
  ) async {
    await signIn(UserRole.admin);
    await pumpHome(tester);

    expect(find.text('AI Chatbot'), findsOneWidget);
    expect(find.text('AI Nursery Insights'), findsOneWidget);
    expect(find.text('AI Activity Generator'), findsNothing);
    expect(find.text('Need Some Inspiration?'), findsOneWidget);
  });

  testWidgets(
    'a prompt chip opens the story generator with the idea filled in',
    (tester) async {
      await signIn(UserRole.parent);
      await pumpHome(tester);

      await tester.tap(
        find.byKey(const ValueKey('ai-chip-Create a bedtime story')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(AIStoryGeneratorScreen), findsOneWidget);
      final field = tester.widget<TextField>(
        find.byKey(const Key('ai-prompt-field')),
      );
      expect(
        field.controller!.text,
        'Create a bedtime story about a friendly moon',
      );
    },
  );

  testWidgets('generating a demo adds it to recent results and save keeps it', (
    tester,
  ) async {
    await signIn(UserRole.parent);
    await pumpHome(tester);

    await tester.tap(
      find.byKey(const ValueKey('ai-feature-activityGeneration')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.enterText(
      find.byKey(const Key('ai-prompt-field')),
      'Suggest a color-learning activity',
    );
    await tester.ensureVisible(find.byKey(const Key('ai-generate-button')));
    await tester.tap(find.byKey(const Key('ai-generate-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Color Basket Sort'), findsWidgets);
    expect(find.text('AI Results & Recommendations'), findsWidgets);
    expect(
      AIResultRepository.instance.resultsFor('user_parent_01'),
      hasLength(1),
    );

    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Color Basket Sort'), findsOneWidget);
    final savedId = AIResultRepository.instance
        .resultsFor('user_parent_01')
        .single
        .id;
    await tester.ensureVisible(find.byKey(Key('ai-save-$savedId')));
    await tester.tap(find.byKey(Key('ai-save-$savedId')));
    await tester.pump();

    expect(AIResultRepository.instance.find(savedId)!.isSaved, isTrue);
    expect(find.text('Saved recommendations'), findsOneWidget);
    expect(find.text('Color Basket Sort'), findsNWidgets(2));
  });

  testWidgets(
    'teacher counting chip opens the copilot with the lesson filled in',
    (tester) async {
      await signIn(UserRole.teacher);
      await pumpHome(tester);

      await tester.ensureVisible(
        find.byKey(const ValueKey('ai-chip-Plan a fun counting lesson')),
      );
      await tester.tap(
        find.byKey(const ValueKey('ai-chip-Plan a fun counting lesson')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(AITeacherCopilotScreen), findsOneWidget);
      final field = tester.widget<TextField>(
        find.byKey(const Key('ai-composer-field')),
      );
      expect(field.controller!.text, 'Plan a fun counting lesson');
    },
  );
}
