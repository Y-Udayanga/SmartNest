import 'package:smartnest/features/ai/domain/ai_account_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/mock/mock_teacher_data.dart';
import 'package:smartnest/features/ai/data/repositories/ai_result_repository.dart';
import 'package:smartnest/features/ai/data/services/mock_ai_service.dart';
import 'package:smartnest/features/ai/presentation/controllers/ai_controller.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_story_generator_screen.dart';
import 'package:smartnest/features/ai/presentation/session/ai_story_session.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';

void main() {
  setUp(() async {
    AiAccountSession.instance.useDemonstration();
    AIController.instance.debugUseService(MockAIService.instance);
    AIResultRepository.instance.resetSession();
    AIStorySession.instance.reset();
    AIController.instance.reset();
    MockAIService.instance.delay = Duration.zero;
    await MockAuthRepository.instance.logout();
  });

  Future<void> pumpStory(
    WidgetTester tester, {
    Size size = const Size(900, 2800),
  }) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: AIStoryGeneratorScreen()));
    await tester.pump();
  }

  testWidgets('parent sees the story form and friendship defaults', (
    tester,
  ) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.parent,
      delay: Duration.zero,
    );
    await pumpStory(tester, size: const Size(400, 2400));

    expect(find.text('AI Story Generator'), findsWidgets);
    expect(
      find.text('Every little imagination deserves a story!'),
      findsOneWidget,
    );
    expect(find.text('Demonstration'), findsWidgets);
    expect(find.text('Friendship'), findsWidgets);
    expect(find.text('Bunny'), findsWidgets);
    expect(find.text('Create My Story'), findsOneWidget);
    expect(AIStorySession.instance.setting, 'Garden');
    expect(AIStorySession.instance.ageBand, '4–5 years');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a short custom idea is rejected', (tester) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.parent,
      delay: Duration.zero,
    );
    await pumpStory(tester);

    await tester.enterText(find.byKey(const Key('ai-prompt-field')), 'Hi');
    await _tapCreate(tester);
    await tester.pump();

    expect(find.textContaining('leave it blank'), findsOneWidget);
    expect(AIResultRepository.instance.results, isEmpty);
  });

  testWidgets('a custom character needs a name', (tester) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.parent,
      delay: Duration.zero,
    );
    await pumpStory(tester);

    await tester.ensureVisible(
      find.byKey(const ValueKey('story-character-Custom Character')),
    );
    await tester.tap(
      find.byKey(const ValueKey('story-character-Custom Character')),
    );
    await tester.pump();
    await _tapCreate(tester);
    await tester.pump();

    expect(find.textContaining('custom character'), findsOneWidget);
    expect(AIResultRepository.instance.results, isEmpty);
  });

  testWidgets(
    'creating a story opens results, then the reader can save and turn pages',
    (tester) async {
      await MockAuthRepository.instance.demoLoginAsRole(
        UserRole.parent,
        delay: Duration.zero,
      );
      await pumpStory(tester);

      await tester.tap(
        find.byKey(const ValueKey('story-length-Short: 2–3 minutes')),
      );
      await tester.pump();
      await _tapCreate(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Benny the Bunny and the Rainbow Garden'), findsWidgets);
      expect(find.text('AI Results & Recommendations'), findsWidgets);
      expect(AIResultRepository.instance.results, hasLength(1));
      final story = AIResultRepository.instance.results.single;
      expect(
        story.sections
            .firstWhere((section) => section.heading == 'Reading time')
            .body,
        '2–3 minutes',
      );

      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byKey(const Key('story-reader')), findsOneWidget);
      expect(find.text('Cover'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('story-next')));
      await tester.tap(find.byKey(const Key('story-next')));
      await tester.pump();
      expect(find.text('Page 1'), findsOneWidget);

      await tester.tap(find.byKey(Key('story-save-${story.id}')));
      await tester.pump();
      expect(AIResultRepository.instance.find(story.id)!.isSaved, isTrue);

      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<Object?, Object?>;
            copiedText = args['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });
      await tester.tap(find.byKey(const Key('story-copy')));
      await tester.pump();
      expect(copiedText, contains('Benny the Bunny and the Rainbow Garden'));

      await tester.ensureVisible(
        find.byKey(Key('story-refine-funnier-${story.id}')),
      );
      await tester.tap(find.byKey(Key('story-refine-funnier-${story.id}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Benny and the Giggling Moment'), findsWidgets);
      expect(AIResultRepository.instance.results, hasLength(2));
    },
  );

  testWidgets('a teacher can open the story as an unsaved lesson draft', (
    tester,
  ) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.teacher,
      delay: Duration.zero,
    );
    await pumpStory(tester);

    await _tapCreate(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final id = AIResultRepository.instance.results.single.id;
    final before = MockTeacherRepository.instance.lessonPlans.length;
    await tester.ensureVisible(find.byKey(Key('story-planner-$id')));
    await tester.tap(find.byKey(Key('story-planner-$id')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.textContaining('Nothing is saved until you choose Save.'),
      findsOneWidget,
    );
    expect(MockTeacherRepository.instance.lessonPlans.length, before);
  });

  testWidgets('an administrator cannot create stories', (tester) async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.admin,
      delay: Duration.zero,
    );
    await pumpStory(tester, size: const Size(400, 800));

    expect(find.text('Parent or teacher account needed'), findsOneWidget);
    expect(find.byKey(const Key('story-create-button')), findsNothing);
  });
}

Future<void> _tapCreate(WidgetTester tester) async {
  final finder = find.byKey(const Key('story-create-button'));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
}
