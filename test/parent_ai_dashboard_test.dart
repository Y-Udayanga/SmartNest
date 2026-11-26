import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/mock/mock_parent_data.dart';
import 'package:smartnest/features/ai/data/contracts/ai_callable_client.dart';
import 'package:smartnest/features/ai/data/contracts/ai_callable_contract.dart';
import 'package:smartnest/features/ai/data/models/ai_feature_type.dart';
import 'package:smartnest/features/ai/data/repositories/ai_result_repository.dart';
import 'package:smartnest/features/ai/data/services/firebase_ai_callable_client.dart';
import 'package:smartnest/features/ai/domain/ai_account_session.dart';
import 'package:smartnest/features/ai/domain/parent_ai_context.dart';
import 'package:smartnest/features/ai/presentation/controllers/ai_controller.dart';
import 'package:smartnest/features/ai/presentation/session/ai_activity_session.dart';
import 'package:smartnest/features/ai/presentation/session/ai_parent_coach_session.dart';
import 'package:smartnest/features/ai/presentation/session/ai_story_session.dart';
import 'package:smartnest/features/ai/presentation/widgets/parent_ai_assistant_section.dart';
import 'package:smartnest/features/ai/services/gemini_ai_service.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_child_summary_screen.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_home_activity_suggestions_screen.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_home_dashboard_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AIResultRepository.instance.resetSession();
    AIParentCoachSession.instance.reset();
    AIActivitySession.instance.reset();
    AIStorySession.instance.reset();
    MockParentRepository.instance.selectChild('child_1');
    AiAccountSession.instance.useTrustedSession();
    _signInParent();
  });

  test('selected child context keeps private details off the request', () {
    final amaya = ParentAiContext.fromChild(
      MockParentRepository.instance.currentChild,
    );
    final note = MockParentRepository.instance.todayTeacherNote;
    final blob = [
      amaya.ageBand,
      amaya.interest,
      amaya.recommendationPrompt,
      amaya.storyPrompt,
      amaya.coachParameters.toString(),
      amaya.activityParameters.toString(),
      amaya.storyParameters.toString(),
    ].join(' ');

    expect(amaya.ageBand, '4–5 years');
    expect(amaya.interest, 'Stories');
    expect(blob, isNot(contains('Amaya')));
    expect(blob, isNot(contains('Peanut')));
    expect(blob, isNot(contains('Nethmi')));
    expect(blob, isNot(contains('+94')));
    expect(blob, isNot(contains(note)));

    MockParentRepository.instance.selectChild('child_2');
    final kael = ParentAiContext.fromChild(
      MockParentRepository.instance.currentChild,
    );
    expect(kael.ageBand, '2–3 years');
    expect(kael.interest, 'Music');
    expect(kael.recommendationPrompt, isNot(contains('Kael')));
  });

  testWidgets('a parent can open every home AI tool for the selected child', (
    tester,
  ) async {
    await _pumpDashboard(tester, const Size(1000, 3600));

    expect(find.text('SmartNest AI for Home'), findsOneWidget);
    expect(find.text('Parent AI Assistant'), findsOneWidget);
    expect(find.text('AI Parent Coach'), findsOneWidget);
    expect(find.text('Home Activity Generator'), findsOneWidget);
    expect(find.text('Story Generator'), findsOneWidget);
    expect(find.text('Saved AI Results'), findsOneWidget);
    expect(find.text('Generate response'), findsOneWidget);

    await _open(tester, 'parent-ai-assistant');
    expect(_appBarTitle(tester), 'AI Assistant');
    await _back(tester);

    await _open(tester, 'parent-ai-coach');
    expect(_appBarTitle(tester), 'SmartNest Parent Coach');
    expect(AIParentCoachSession.instance.ageBand, '4–5 years');
    expect(AIParentCoachSession.instance.interest, 'Stories');
    await _back(tester);

    await _open(tester, 'parent-ai-activity');
    expect(_appBarTitle(tester), 'AI Activity Generator');
    expect(AIActivitySession.instance.ageBand, '4–5 years');
    expect(AIActivitySession.instance.location, 'Home');
    await _back(tester);

    await _open(tester, 'parent-ai-story');
    expect(_appBarTitle(tester), 'AI Story Generator');
    expect(AIStorySession.instance.ageBand, '4–5 years');
    final storyText = tester
        .widgetList<TextField>(find.byType(TextField))
        .map((field) => field.controller?.text ?? '')
        .join('\n');
    expect(storyText, contains('4–5 years'));
    expect(storyText, isNot(contains('Amaya')));
    await _back(tester);

    await _open(tester, 'parent-ai-saved');
    expect(_appBarTitle(tester), 'AI Results & Recommendations');
  });

  testWidgets('another selected child changes the coach age group', (
    tester,
  ) async {
    MockParentRepository.instance.selectChild('child_2');
    await _pumpDashboard(tester, const Size(1000, 3600));
    await _open(tester, 'parent-ai-coach');
    expect(AIParentCoachSession.instance.ageBand, '2–3 years');
    expect(AIParentCoachSession.instance.interest, 'Music');
  });

  testWidgets('a teacher and a signed-out account cannot open parent tools', (
    tester,
  ) async {
    AiAccountSession.instance.applyTrustedClaims(
      uid: 'teacher_uid',
      roleClaim: 'teacher',
      nurseryClaim: 'nursery_a',
    );
    await _pumpDashboard(tester, const Size(1000, 3600));
    await _open(tester, 'parent-ai-coach');
    expect(
      find.text('This assistant tool is not available for the signed-in role.'),
      findsOneWidget,
    );
    expect(find.byType(AppBar), findsNothing);

    AiAccountSession.instance.applyTrustedClaims(
      uid: '',
      roleClaim: null,
      nurseryClaim: null,
    );
    await _pumpDashboard(tester, const Size(1000, 3600));
    await _open(tester, 'parent-ai-story');
    expect(find.text('Sign in is required.'), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
  });

  testWidgets('the home section stays within a narrow layout', (tester) async {
    await _pumpSection(tester, const Size(390, 1100));
    expect(tester.takeException(), isNull);
    expect(find.text('AI Parent Coach'), findsOneWidget);
    expect(find.text('Generate response'), findsOneWidget);
  });

  testWidgets('a home suggestion saves for the parent and can be retried', (
    tester,
  ) async {
    var calls = 0;
    final assistant = AIController.inject(
      GeminiAiService(
        gateway: CallableAiGenerationGateway(
          client: FirebaseAiCallableClient(
            readyOverride: true,
            invoke: (name, body) async {
              calls += 1;
              expect(name, 'generateAi');
              expect(body.keys.toList(), ['feature', 'prompt', 'ageBand']);
              expect(body['feature'], AIFeatureType.parentCoaching.name);
              expect(body['ageBand'], '4–5 years');
              final prompt = body['prompt'].toString();
              expect(prompt, isNot(contains('Amaya')));
              expect(prompt, isNot(contains('Peanut')));
              expect(prompt, isNot(contains('Nethmi')));
              expect(prompt, isNot(contains('shared brushes')));
              if (calls == 2) {
                return {
                  'requestId': 'ai_req_down',
                  'modelUsed': null,
                  'generationState': 'unavailable',
                  'output': null,
                };
              }
              return _completed(_coach('4–5 years'));
            },
          ),
        ),
      ),
    );
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ParentLearningRecommendationCard(
            learning: ParentAiContext.fromChild(
              MockParentRepository.instance.currentChild,
            ),
            liveGeneration: true,
            assistant: assistant,
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(
      find.byKey(const Key('parent-home-recommendation-generate')),
    );
    await tester.pump();
    await tester.pump();

    final result = AIResultRepository.instance.results.single;
    expect(result.ownerUserId, 'parent_uid');
    expect(result.title, 'Tidy-up time');
    expect(result.content, isNot(contains('Amaya')));

    await tester.tap(find.text('Full response'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final save = find.byKey(const Key('result-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pump();
    expect(AIResultRepository.instance.find(result.id)!.isSaved, isTrue);
    await _back(tester);

    await tester.tap(
      find.byKey(const Key('parent-home-recommendation-generate')),
    );
    await tester.pump();
    await tester.pump();

    expect(
      find.text(
        'The assistant is not available right now. Please try again later.',
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('parent-home-recommendation-generate')),
      findsOneWidget,
    );
    expect(AIResultRepository.instance.results, hasLength(1));
    expect(AIResultRepository.instance.find(result.id)!.isSaved, isTrue);
    expect(find.text('Tidy-up time'), findsOneWidget);
  });

  testWidgets('child summary and home activities open the matching AI tool', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 4200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: ParentChildSummaryScreen()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await _open(tester, 'parent-summary-coach');
    expect(_appBarTitle(tester), 'SmartNest Parent Coach');
    expect(AIParentCoachSession.instance.ageBand, '4–5 years');
    await _back(tester);

    AIParentCoachSession.instance.reset();
    AIActivitySession.instance.reset();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      const MaterialApp(
        home: ParentHomeActivitySuggestionsScreen(showAppBarBackButton: true),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await _open(tester, 'parent-activities-generate');
    expect(_appBarTitle(tester), 'AI Activity Generator');
    expect(AIActivitySession.instance.location, 'Home');
    expect(AIActivitySession.instance.ageBand, '4–5 years');
  });
}

void _signInParent() {
  AiAccountSession.instance.applyTrustedClaims(
    uid: 'parent_uid',
    roleClaim: 'parent',
    nurseryClaim: 'nursery_a',
    displayName: 'Parent User',
  );
}

Future<void> _pumpDashboard(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(const MaterialApp(home: ParentHomeDashboardScreen()));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _pumpSection(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: ParentAiAssistantSection(
            learning: ParentAiContext.fromChild(
              MockParentRepository.instance.currentChild,
            ),
            liveGeneration: true,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _open(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  final scrollable = find.byType(Scrollable);
  if (scrollable.evaluate().length == 1) {
    await tester.scrollUntilVisible(finder, 300, scrollable: scrollable);
  }
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _back(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

String? _appBarTitle(WidgetTester tester) {
  final bar = tester.widget<AppBar>(find.byType(AppBar).last);
  final title = bar.title;
  return title is Text ? title.data : null;
}

Map<String, Object?> _completed(String output) {
  return {
    'requestId': 'ai_req_parent',
    'modelUsed': 'gemini-3.8-flash',
    'generationState': 'completed',
    'output': output,
    'safetyInstructions': AiCallableContract.educationalSafetyInstructions,
  };
}

String _coach(String age) {
  return '{"topic":"Tidy-up time","ageRange":"$age","suggestions":["Sing a short tidy-up song and put away one toy together.","Stop while the game still feels easy."],"homeIdea":"Use a basket you already have and name the color of one toy.","teacherFollowUp":"Ask the teacher which classroom routine matches this game.","limitations":"This is a general nursery idea. This assistant cannot diagnose or assess development."}';
}
