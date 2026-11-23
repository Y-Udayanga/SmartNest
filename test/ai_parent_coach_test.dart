import 'package:smartnest/features/ai/domain/ai_account_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/ai/data/repositories/ai_result_repository.dart';
import 'package:smartnest/features/ai/data/services/mock_ai_service.dart';
import 'package:smartnest/features/ai/presentation/controllers/ai_controller.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_assistant_home_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_parent_coach_screen.dart';
import 'package:smartnest/features/ai/presentation/session/ai_parent_coach_session.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';

void main() {
  setUp(() async {
    AiAccountSession.instance.useDemonstration();
    AIController.instance.debugUseService(MockAIService.instance);
    AIResultRepository.instance.resetSession();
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

  Future<void> pumpCoach(
    WidgetTester tester, {
    Size size = const Size(900, 2800),
  }) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: AIParentCoachScreen()));
    await tester.pump();
  }

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
  }

  testWidgets('parent sees the coach welcome, topics, and child context', (
    tester,
  ) async {
    await signIn(UserRole.parent);
    await pumpCoach(tester);

    expect(find.text('SmartNest Parent Coach'), findsWidgets);
    expect(find.text('Helping little minds grow together!'), findsOneWidget);
    expect(find.text('Demonstration'), findsWidgets);
    expect(
      find.textContaining("I'm your SmartNest Parent Coach"),
      findsOneWidget,
    );
    expect(find.text('Learning at Home'), findsOneWidget);
    expect(find.text('Parent–Teacher Communication'), findsOneWidget);
    expect(find.text('How can I make reading fun?'), findsOneWidget);
    expect(find.text('Amaya'), findsOneWidget);
    expect(find.text('4–5 years'), findsOneWidget);
    expect(find.text('Color Mixing & Art'), findsOneWidget);
    expect(find.textContaining('Peanut'), findsNothing);
    expect(AIParentCoachSession.instance.ageBand, '4–5 years');
  });

  testWidgets('an empty question is blocked', (tester) async {
    await signIn(UserRole.parent);
    await pumpCoach(tester);

    await tester.tap(find.byKey(const Key('ai-send-button')));
    await tester.pump();

    expect(find.textContaining('Add a few words'), findsOneWidget);
    expect(AIResultRepository.instance.results, isEmpty);
  });

  testWidgets('quick questions, follow-ups, save, and copy stay in the chat', (
    tester,
  ) async {
    await signIn(UserRole.parent);
    await pumpCoach(tester);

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

    await tester.tap(find.byKey(const Key('coach-q-reading')));
    await tester.pump();
    await tester.pump();

    final reading = AIResultRepository.instance.results.firstWhere(
      (result) => result.title == 'Make Reading a Happy Daily Habit',
    );
    expect(reading.content, contains('Choose colorful picture books.'));
    expect(reading.toIntegrationPayload().toString(), isNot(contains('Amaya')));
    await reveal(tester, find.text('Make Reading a Happy Daily Habit'));
    expect(find.text('Storytelling Together'), findsNothing);
    expect(find.text('Rainbow Color Sorting'), findsOneWidget);
    expect(find.text('View Activity'), findsWidgets);

    await tester.tap(find.byKey(Key('coach-simpler-${reading.id}')));
    await tester.pump();
    await tester.pump();
    expect(
      AIResultRepository.instance.results.map((result) => result.title),
      contains('Two Easy Reading Minutes'),
    );

    await tester.tap(find.byKey(Key('coach-save-${reading.id}')));
    await tester.pump();
    expect(AIResultRepository.instance.find(reading.id)!.isSaved, isTrue);
    await tester.tap(find.byKey(Key('coach-save-${reading.id}')));
    await tester.pump();
    expect(AIResultRepository.instance.find(reading.id)!.isSaved, isFalse);

    await reveal(tester, find.byKey(Key('coach-copy-${reading.id}')));
    await tester.tap(find.byKey(Key('coach-copy-${reading.id}')));
    await tester.pump();
    expect(copiedText, contains('Make Reading a Happy Daily Habit'));
    expect(copiedText, contains('Demo AI Response'));
  });

  testWidgets('a typed question and a topic card return different guidance', (
    tester,
  ) async {
    await signIn(UserRole.parent);
    await pumpCoach(tester);

    await tester.enterText(
      find.byKey(const Key('ai-composer-field')),
      'How can I encourage my four-year-old to enjoy reading?',
    );
    await tester.tap(find.byKey(const Key('ai-send-button')));
    await tester.pump();
    await tester.pump();
    expect(
      AIResultRepository.instance.results.last.title,
      'Make Reading a Happy Daily Habit',
    );

    await tester.tap(find.byKey(const Key('coach-topic-teacher')));
    await tester.pump();
    await tester.pump();
    expect(
      AIResultRepository.instance.results.map((result) => result.title),
      contains('A Kind Conversation With the Teacher'),
    );
    final teacher = AIResultRepository.instance.results.firstWhere(
      (result) => result.title == 'A Kind Conversation With the Teacher',
    );
    expect(
      teacher.sections.expand((section) => section.bullets).join(' '),
      contains('does not send a message'),
    );
  });

  testWidgets('changing the child updates age without sending health details', (
    tester,
  ) async {
    await signIn(UserRole.parent);
    await pumpCoach(tester);

    await tester.tap(find.byKey(const Key('coach-child-child_2')));
    await tester.pump();
    expect(AIParentCoachSession.instance.ageBand, '2–3 years');
    expect(AIParentCoachSession.instance.interest, 'Rhythmic Clapping');

    await tester.tap(find.byKey(const Key('coach-q-sharing')));
    await tester.pump();
    await tester.pump();
    final result = AIResultRepository.instance.results.single;
    expect(result.title, 'Sharing Can Be a Short Game');
    expect(result.parameters['ageBand'], '2–3 years');
    expect(result.parameters['interest'], 'Rhythmic Clapping');
    expect(result.toIntegrationPayload().toString(), isNot(contains('Kael')));
    expect(result.toIntegrationPayload().toString(), isNot(contains('Peanut')));
  });

  testWidgets('health worries use the safety note and skip activities', (
    tester,
  ) async {
    await signIn(UserRole.parent);
    await pumpCoach(tester);

    await tester.enterText(
      find.byKey(const Key('ai-composer-field')),
      'Is my child developing normally?',
    );
    await tester.tap(find.byKey(const Key('ai-send-button')));
    await tester.pump();
    await tester.pump();

    final result = AIResultRepository.instance.results.single;
    expect(result.isSafetyRedirect, isTrue);
    expect(result.title, 'A gentle note from this demo');
    expect(result.content.toLowerCase(), contains('qualified professional'));
    expect(result.content.toLowerCase(), isNot(contains('diagnosis')));
    await reveal(tester, find.text('A gentle note from this demo'));
    expect(find.text('Recommended home activities'), findsNothing);
    expect(find.text('View Activity'), findsNothing);
  });

  testWidgets('view activity opens the home suggestions banner', (
    tester,
  ) async {
    await signIn(UserRole.parent);
    await pumpCoach(tester);

    await tester.tap(find.byKey(const Key('coach-q-reading')));
    await tester.pump();
    await tester.pump();
    await reveal(tester, find.byKey(const Key('coach-view-ha_1')));
    await tester.tap(find.byKey(const Key('coach-view-ha_1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.textContaining('Demo idea to try: Rainbow Color Sorting'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Nothing is added to this list'),
      findsOneWidget,
    );
  });

  testWidgets('teachers and admins do not receive the parent coach', (
    tester,
  ) async {
    await signIn(UserRole.teacher);
    await pumpCoach(tester);
    expect(find.text('Parent account needed'), findsOneWidget);
    expect(find.text('How can I make reading fun?'), findsNothing);

    await signIn(UserRole.admin);
    await pumpCoach(tester);
    expect(find.text('Parent account needed'), findsOneWidget);
    expect(AIResultRepository.instance.results, isEmpty);
  });

  testWidgets('the coach fits a narrow screen', (tester) async {
    await signIn(UserRole.parent);
    await pumpCoach(tester, size: const Size(400, 2200));

    expect(tester.takeException(), isNull);
    expect(find.text('Helping little minds grow together!'), findsOneWidget);
    expect(
      find.text('How can I help my child prepare for nursery?'),
      findsOneWidget,
    );
  });

  testWidgets('AI Home opens the parent coach', (tester) async {
    await signIn(UserRole.parent);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.binding.setSurfaceSize(const Size(400, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: AIAssistantHomeScreen()));
    await tester.pump();

    await tester.tap(find.text('AI Parent Coach'));
    await tester.pump();
    await tester.pump();

    expect(find.text('SmartNest Parent Coach'), findsWidgets);
    expect(find.text('Helping little minds grow together!'), findsOneWidget);
  });
}
