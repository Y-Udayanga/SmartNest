import 'package:smartnest/features/ai/domain/ai_account_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/ai/data/models/ai_feature_type.dart';
import 'package:smartnest/features/ai/data/models/ai_result.dart';
import 'package:smartnest/features/ai/data/repositories/ai_result_repository.dart';
import 'package:smartnest/features/ai/data/services/mock_ai_service.dart';
import 'package:smartnest/features/ai/domain/ai_result_query.dart';
import 'package:smartnest/features/ai/presentation/controllers/ai_controller.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_activity_generator_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_result_detail_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_results_screen.dart';
import 'package:smartnest/features/ai/presentation/session/ai_activity_session.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';

void main() {
  setUp(() async {
    AiAccountSession.instance.useDemonstration();
    AIController.instance.debugUseService(MockAIService.instance);
    AIResultRepository.instance.resetSession();
    AIActivitySession.instance.reset();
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

  Future<void> pumpResults(
    WidgetTester tester, {
    Size size = const Size(900, 2400),
    bool savedOnly = false,
  }) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(home: AIResultsScreen(initialSavedOnly: savedOnly)),
    );
    await tester.pump();
  }

  AIResult sample({
    required String id,
    required AIFeatureType type,
    required String title,
    required DateTime createdAt,
    String ownerUserId = 'user_parent_01',
    String content = 'A sample idea for home.',
    bool saved = false,
    DateTime? savedAt,
    String requestId = 'ai_req_sample',
  }) {
    return AIResult(
      id: id,
      requestId: requestId,
      type: type,
      title: title,
      content: content,
      sections: const [
        AIResultSection(heading: 'Materials', bullets: ['Paper']),
      ],
      createdAt: createdAt,
      mockStatus: AIMockStatus.generated,
      isSaved: saved,
      ownerUserId: ownerUserId,
      promptSnapshot: 'Suggest a sample idea',
      savedAt: savedAt,
    );
  }

  test('saving and unsaving keeps the source request', () async {
    await signIn(UserRole.parent);
    final created = await AIController.instance.submit(
      type: AIFeatureType.activityGeneration,
      prompt: 'Suggest a color-learning activity',
      parameters: const {
        'category': 'Creativity',
        'location': 'Home',
        'ageBand': '4–5 years',
        'setting': 'Indoor',
      },
    );
    expect(created, isNotNull);
    final repository = AIResultRepository.instance;
    expect(repository.findRequest(created!.requestId), isNotNull);
    expect(repository.results.map((result) => result.id).toSet().length, 1);

    repository.setSaved(created.id, true);
    repository.setFavorite(created.id, true);
    expect(repository.find(created.id)!.isSaved, isTrue);
    expect(repository.find(created.id)!.isFavorite, isTrue);
    expect(repository.find(created.id)!.savedAt, isNotNull);

    repository.setSaved(created.id, false);
    final kept = repository.find(created.id)!;
    expect(kept.isSaved, isFalse);
    expect(kept.isFavorite, isTrue);
    expect(repository.findRequest(created.requestId), isNotNull);
    expect(repository.requests, hasLength(1));
  });

  test('sort and search use title, content, and feature names', () {
    final older = sample(
      id: 'older',
      type: AIFeatureType.storyGeneration,
      title: 'Moon story',
      content: 'A quiet blanket of stars.',
      createdAt: DateTime(2026, 1, 1),
      saved: true,
      savedAt: DateTime(2026, 3, 1),
    );
    final newer = sample(
      id: 'newer',
      type: AIFeatureType.activityGeneration,
      title: 'Color Basket Sort',
      content: 'Sort large scarves.',
      createdAt: DateTime(2026, 2, 1),
      saved: true,
      savedAt: DateTime(2026, 2, 2),
    );
    final results = [newer, older];

    expect(
      AIResultQuery.apply(
        results: results,
        filter: 'all',
        sort: 'oldest',
        search: '',
      ).first.id,
      'older',
    );
    expect(
      AIResultQuery.apply(
        results: results,
        filter: 'all',
        sort: 'saved',
        search: '',
      ).first.id,
      'older',
    );
    expect(
      AIResultQuery.apply(
        results: results,
        filter: 'storyGeneration',
        sort: 'newest',
        search: 'stories',
      ).single.title,
      'Moon story',
    );
    expect(
      AIResultQuery.apply(
        results: results,
        filter: 'all',
        sort: 'newest',
        search: 'scarves',
      ).single.title,
      'Color Basket Sort',
    );
  });

  test('a teacher does not see a parent result', () async {
    await signIn(UserRole.parent);
    await AIController.instance.submit(
      type: AIFeatureType.parentCoaching,
      prompt: 'How can I make reading fun?',
      parameters: const {
        'topic': 'Communication & Language',
        'ageBand': '4–5 years',
        'interest': 'Play',
      },
    );
    expect(AIResultRepository.instance.resultsFor('user_teacher_01'), isEmpty);
    expect(
      AIResultRepository.instance.resultsFor('user_parent_01').single.title,
      'Make Reading a Happy Daily Habit',
    );
    expect(
      AIResultRepository.instance.results.single
          .toIntegrationPayload()
          .toString(),
      isNot(contains('Amaya')),
    );
  });

  testWidgets('the library shows the header and an empty state', (
    tester,
  ) async {
    await signIn(UserRole.parent);
    await pumpResults(tester);

    expect(find.text('AI Results & Recommendations'), findsWidgets);
    expect(find.text('Your creative ideas, all in one place!'), findsOneWidget);
    expect(find.text('Demonstration'), findsWidgets);
    expect(find.text('No generated results yet'), findsOneWidget);
    expect(find.text('More Ideas for You'), findsOneWidget);
    expect(
      find.byKey(const Key('results-filter-teacherCopilot')),
      findsNothing,
    );
    expect(
      find.byKey(const Key('results-filter-parentCoaching')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('search, filters, favorites, and detail actions work', (
    tester,
  ) async {
    await signIn(UserRole.parent);
    final activity = await AIController.instance.submit(
      type: AIFeatureType.activityGeneration,
      prompt: 'Suggest a scarf activity for home',
      parameters: const {
        'category': 'Creativity',
        'location': 'Home',
        'ageBand': '4–5 years',
        'duration': '10–15 minutes',
        'materials': 'Paper, Crayons',
        'children': '1',
        'setting': 'Indoor',
      },
    );
    await AIController.instance.submit(
      type: AIFeatureType.storyGeneration,
      prompt: 'Tell a friendship story starring a bunny',
      parameters: const {
        'theme': 'Friendship',
        'character': 'Bunny',
        'ageBand': '4–5 years',
        'length': 'Short: 2–3 minutes',
        'learning': 'Sharing',
        'storySetting': 'Garden',
      },
    );
    await pumpResults(tester);

    expect(find.text('Rainbow Treasure Hunt'), findsOneWidget);
    expect(find.text('Benny the Bunny and the Rainbow Garden'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('results-search')), 'bunny');
    await tester.pump();
    expect(find.text('Rainbow Treasure Hunt'), findsNothing);
    expect(find.text('Benny the Bunny and the Rainbow Garden'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('results-search')), '');
    await tester.pump();
    await tester.tap(find.byKey(const Key('results-filter-storyGeneration')));
    await tester.pump();
    expect(find.text('Rainbow Treasure Hunt'), findsNothing);

    await tester.tap(find.byKey(const Key('results-filter-all')));
    await tester.pump();
    await reveal(tester, find.byKey(Key('ai-favorite-${activity!.id}')));
    await tester.tap(find.byKey(Key('ai-favorite-${activity.id}')));
    await tester.pump();
    expect(AIResultRepository.instance.find(activity.id)!.isFavorite, isTrue);

    await reveal(tester, find.byKey(Key('results-open-${activity.id}')));
    await tester.tap(find.byKey(Key('results-open-${activity.id}')));
    await tester.pump();
    await tester.pump();

    expect(find.text('Instructions'), findsWidgets);
    expect(find.text('Safety guidance'), findsWidgets);
    expect(find.text('Generated Demo'), findsOneWidget);
    expect(find.textContaining('Suggest a scarf activity'), findsWidgets);

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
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
    await reveal(tester, find.byKey(const Key('result-copy')));
    await tester.tap(find.byKey(const Key('result-copy')));
    await tester.pump();
    expect(copied, contains('Rainbow Treasure Hunt'));

    await reveal(tester, find.byKey(const Key('result-prompt')));
    await tester.tap(find.byKey(const Key('result-prompt')));
    await tester.pump();
    expect(find.text('Original prompt'), findsOneWidget);
    expect(find.textContaining('still in the session'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pump();

    await reveal(tester, find.byKey(const Key('result-again')));
    await tester.tap(find.byKey(const Key('result-again')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Another Creativity Idea'), findsWidgets);
    expect(
      AIResultRepository.instance.results
          .firstWhere((result) => result.title == 'Another Creativity Idea')
          .refinedFromId,
      activity.id,
    );

    await reveal(tester, find.byKey(const Key('result-refine')));
    await tester.tap(find.byKey(const Key('result-refine')));
    await tester.pump();
    await tester.pump();
    expect(find.byType(AIActivityGeneratorScreen), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(const Key('ai-prompt-field')),
    );
    expect(field.controller!.text, contains('scarf activity'));
    expect(AIActivitySession.instance.category, 'Creativity');
    expect(AIActivitySession.instance.ageBand, '4–5 years');
  });

  testWidgets('a missing result and a narrow library stay readable', (
    tester,
  ) async {
    await signIn(UserRole.parent);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.binding.setSurfaceSize(const Size(400, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: AIResultsScreen()));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Your creative ideas, all in one place!'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(home: AIResultDetailScreen(resultId: 'missing-result')),
    );
    await tester.pump();
    expect(find.text('Result unavailable'), findsOneWidget);
  });

  testWidgets('teacher review and parent guidance stay in role', (
    tester,
  ) async {
    await signIn(UserRole.teacher);
    final lesson = await AIController.instance.submit(
      type: AIFeatureType.teacherCopilot,
      prompt: 'Suggest a fun counting activity for four-year-olds.',
      parameters: const {
        'group': 'Circle time',
        'ageBand': '3–4 years',
        'duration': '15 minutes',
        'classroom': 'Little Explorers',
      },
    );
    await pumpResults(tester);
    expect(
      find.byKey(const Key('results-filter-teacherCopilot')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('results-filter-parentCoaching')),
      findsNothing,
    );
    expect(find.text('Counting with Colorful Blocks'), findsOneWidget);

    await tester.tap(find.byKey(Key('results-open-${lesson!.id}')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Teaching instructions'), findsWidgets);
    expect(find.text('Classroom tips'), findsWidgets);
    await reveal(tester, find.byKey(const Key('result-review')));
    await tester.tap(find.byKey(const Key('result-review')));
    await tester.pump();
    expect(AIResultRepository.instance.find(lesson.id)!.isReviewed, isTrue);
    expect(find.text('Reviewed'), findsWidgets);
    expect(find.text('Use in Lesson Planner'), findsOneWidget);
  });
}

Future<void> reveal(WidgetTester tester, Finder finder) async {
  final scrollables = find.byType(Scrollable);
  final count = scrollables.evaluate().length;
  await tester.scrollUntilVisible(
    finder,
    400,
    scrollable: scrollables.at(count - 1),
  );
  await tester.pump();
}
