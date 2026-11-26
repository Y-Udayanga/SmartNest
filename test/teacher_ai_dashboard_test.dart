import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/mock/mock_teacher_data.dart';
import 'package:smartnest/features/ai/data/contracts/ai_callable_client.dart';
import 'package:smartnest/features/ai/data/contracts/ai_callable_contract.dart';
import 'package:smartnest/features/ai/data/contracts/teacher_lesson_plan.dart';
import 'package:smartnest/features/ai/data/models/ai_feature_type.dart';
import 'package:smartnest/features/ai/data/repositories/ai_result_repository.dart';
import 'package:smartnest/features/ai/data/services/firebase_ai_callable_client.dart';
import 'package:smartnest/features/ai/domain/ai_account_session.dart';
import 'package:smartnest/features/ai/presentation/controllers/ai_controller.dart';
import 'package:smartnest/features/ai/presentation/session/ai_activity_session.dart';
import 'package:smartnest/features/ai/presentation/session/ai_copilot_session.dart';
import 'package:smartnest/features/ai/presentation/session/ai_story_session.dart';
import 'package:smartnest/features/ai/services/gemini_ai_service.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_home_dashboard_screen.dart';
import 'package:smartnest/features/teacher/presentation/widgets/ai_teaching_insight_card.dart';
import 'package:smartnest/features/teacher/presentation/widgets/teacher_ai_assistant_section.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AIResultRepository.instance.resetSession();
    MockTeacherRepository.instance.selectClassroom('class_1');
    AiAccountSession.instance.useTrustedSession();
    _signInTeacher();
  });

  testWidgets('a teacher sees every assistant entry and each one opens', (
    tester,
  ) async {
    await _pumpDashboard(tester, const Size(1000, 3200));

    expect(find.text('SmartNest AI Teaching Assistant'), findsOneWidget);
    expect(find.text('AI Teacher Copilot'), findsOneWidget);
    expect(find.text('AI Lesson Planner'), findsOneWidget);
    expect(find.text('AI Activity Generator'), findsOneWidget);
    expect(find.text('AI Story Generator'), findsOneWidget);
    expect(find.text('AI Teaching Recommendations'), findsOneWidget);
    expect(
      find.text('SmartNest AI Teaching Insight'),
      findsOneWidget,
    );
    expect(find.textContaining('creative activities this week'), findsNothing);
    expect(find.text('Generate suggestion'), findsOneWidget);

    await _openEntry(tester, 'teacher-ai-copilot');
    expect(_appBarTitle(tester), 'AI Teacher Copilot');
    expect(AICopilotSession.instance.ageBand, '3–4 years');
    expect(AICopilotSession.instance.classroomId, 'class_1');
    expect(find.text('Secure assistant'), findsWidgets);
    expect(find.text('Explain a concept'), findsOneWidget);
    expect(find.text('Creative learning strategy'), findsOneWidget);
    await _back(tester);

    await _openEntry(tester, 'teacher-ai-lesson-planner');
    expect(_appBarTitle(tester), 'AI Teacher Copilot');
    expect(find.textContaining(teacherLessonPlannerPrompt), findsOneWidget);
    expect(find.textContaining('Age group: 3–4 years'), findsOneWidget);
    expect(AICopilotSession.instance.ageBand, '3–4 years');
    await _back(tester);

    await _openEntry(tester, 'teacher-ai-activity');
    expect(_appBarTitle(tester), 'AI Activity Generator');
    expect(AIActivitySession.instance.ageBand, '3–4 years');
    expect(AIActivitySession.instance.location, 'Classroom');
    await _back(tester);

    await _openEntry(tester, 'teacher-ai-story');
    expect(_appBarTitle(tester), 'AI Story Generator');
    expect(AIStorySession.instance.ageBand, '3–4 years');
    expect(
      find.textContaining('friendship story for the 3–4 years age group'),
      findsOneWidget,
    );
    await _back(tester);

    await _openEntry(tester, 'teacher-ai-recommendations');
    expect(_appBarTitle(tester), 'AI Results & Recommendations');
  });

  testWidgets('missing teacher permission and a missing nursery are explained', (
    tester,
  ) async {
    AiAccountSession.instance.applyTrustedClaims(
      uid: 'parent_uid',
      roleClaim: 'parent',
      nurseryClaim: 'nursery_a',
      displayName: 'Parent User',
    );
    await _pumpDashboard(tester);

    await _openEntry(tester, 'teacher-ai-copilot');
    expect(
      find.text('This assistant tool is not available for the signed-in role.'),
      findsOneWidget,
    );
    expect(find.byType(AppBar), findsNothing);

    await _openEntry(tester, 'teacher-ai-lesson-planner');
    expect(
      find.text('This assistant tool is not available for the signed-in role.'),
      findsWidgets,
    );
    expect(find.byType(AppBar), findsNothing);

    AiAccountSession.instance.applyTrustedClaims(
      uid: '',
      roleClaim: null,
      nurseryClaim: null,
    );
    await _pumpDashboard(tester);
    await _openEntry(tester, 'teacher-ai-story');
    expect(find.text('Sign in is required.'), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);

    _signInTeacher(nursery: null);
    await _pumpDashboard(tester);
    await _openEntry(tester, 'teacher-ai-activity');
    expect(
      find.text('The signed-in account is missing a nursery assignment.'),
      findsOneWidget,
    );
    expect(find.byType(AppBar), findsNothing);
  });

  testWidgets('the assistant section stays within a narrow and wide layout', (
    tester,
  ) async {
    await _pumpSection(tester, const Size(390, 900));
    expect(tester.takeException(), isNull);
    expect(find.text('AI Lesson Planner'), findsOneWidget);
    expect(find.text('Generate suggestion'), findsOneWidget);

    await _pumpSection(tester, const Size(1100, 900));
    expect(find.text('SmartNest AI Teaching Assistant'), findsOneWidget);
    expect(find.text('AI Story Generator'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a live suggestion can be saved, edited as a draft, and retried',
    (tester) async {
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
                expect(body['feature'], AIFeatureType.teacherCopilot.name);
                expect(body['ageBand'], '3–4 years');
                expect(body.containsKey('classroom'), isFalse);
                if (calls == 2) {
                  return {
                    'requestId': 'ai_req_down',
                    'modelUsed': null,
                    'generationState': 'unavailable',
                    'output': null,
                  };
                }
                return _completed(TeacherLessonPlan.sample('3–4 years'));
              },
            ),
          ),
        ),
      );
      final plansBefore = MockTeacherRepository.instance.lessonPlans.length;
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AiTeachingInsightCard(
                insightText: 'FIXED MOCK INSIGHT',
                liveGeneration: true,
                classroom: MockTeacherRepository.instance.currentClassroom,
                assistant: assistant,
                onApplyToLessonPlan: () {},
                onSuggestionRotated: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('FIXED MOCK INSIGHT'), findsNothing);
      expect(find.textContaining('creative activities this week'), findsNothing);

      await tester.tap(find.byKey(const Key('teacher-ai-insight-generate')));
      await tester.pump();
      await tester.pump();

      final result = AIResultRepository.instance.results.single;
      expect(result.ownerUserId, 'teacher_uid');
      expect(result.title, 'Counting with cups');
      expect(find.text('Counting with cups'), findsOneWidget);

      await tester.tap(find.byKey(const Key('teacher-ai-insight-save')));
      await tester.pump();
      expect(
        AIResultRepository.instance.find(result.id)!.isSaved,
        isTrue,
      );

      await tester.ensureVisible(
        find.byKey(const Key('teacher-ai-insight-generate')),
      );
      await tester.tap(find.byKey(const Key('teacher-ai-insight-generate')));
      await tester.pump();
      await tester.pump();

      expect(
        find.text(
          'The assistant is not available right now. Please try again later.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('ai-retry-button')), findsOneWidget);
      expect(AIResultRepository.instance.results, hasLength(1));
      expect(
        AIResultRepository.instance.find(result.id)!.isSaved,
        isTrue,
      );
      expect(find.text('Counting with cups'), findsOneWidget);
      expect(find.textContaining('FIXED MOCK'), findsNothing);

      await tester.ensureVisible(
        find.byKey(const Key('teacher-ai-insight-planner')),
      );
      await tester.tap(find.byKey(const Key('teacher-ai-insight-planner')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        find.textContaining('Nothing is saved until you choose Save.'),
        findsWidgets,
      );
      final titleField = tester
          .widgetList<TextField>(find.byType(TextField))
          .firstWhere(
            (field) => field.controller?.text == 'Counting with cups',
          );
      titleField.controller!.text = 'Cups and counting';
      expect(titleField.controller!.text, 'Cups and counting');
      expect(
        MockTeacherRepository.instance.lessonPlans.length,
        plansBefore,
      );
    },
  );

  testWidgets('a refused suggestion is not replaced with sample text', (
    tester,
  ) async {
    AiAccountSession.instance.applyTrustedClaims(
      uid: 'parent_uid',
      roleClaim: 'parent',
      nurseryClaim: 'nursery_a',
    );
    final assistant = AIController.inject(
      GeminiAiService(
        gateway: CallableAiGenerationGateway(
          client: FirebaseAiCallableClient(
            readyOverride: true,
            invoke: (name, body) async {
              fail('A refused role must not call $name with $body');
            },
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AiTeachingInsightCard(
            insightText: 'FIXED MOCK INSIGHT',
            liveGeneration: true,
            classroom: MockTeacherRepository.instance.currentClassroom,
            assistant: assistant,
            onApplyToLessonPlan: () {},
            onSuggestionRotated: (_) {},
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('teacher-ai-insight-generate')));
    await tester.pump();

    expect(
      find.text('This assistant tool is not available for the signed-in role.'),
      findsOneWidget,
    );
    expect(AIResultRepository.instance.results, isEmpty);
    expect(find.text('FIXED MOCK INSIGHT'), findsNothing);
    expect(find.text('Counting with cups'), findsNothing);
  });
}

void _signInTeacher({String? nursery = 'nursery_a'}) {
  AiAccountSession.instance.applyTrustedClaims(
    uid: 'teacher_uid',
    roleClaim: 'teacher',
    nurseryClaim: nursery,
    displayName: 'Nethmi Perera',
  );
}

Future<void> _pumpSection(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final room = MockTeacherRepository.instance.currentClassroom;
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: TeacherAiAssistantSection(
            classroom: room,
            liveGeneration: true,
            demoInsight: 'FIXED MOCK INSIGHT',
            onDemoApply: () {},
            onDemoRotated: (_) {},
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _pumpDashboard(WidgetTester tester, [Size? size]) async {
  if (size != null) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    const MaterialApp(home: TeacherHomeDashboardScreen()),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _openEntry(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  final scrollable = find.byType(Scrollable);
  if (scrollable.evaluate().length == 1) {
    await tester.scrollUntilVisible(finder, 250, scrollable: scrollable);
  }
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
  final bar = tester.widget<AppBar>(find.byType(AppBar));
  final title = bar.title;
  return title is Text ? title.data : null;
}

Map<String, Object?> _completed(String output) {
  return {
    'requestId': 'ai_req_teacher',
    'modelUsed': 'gemini-3.8-flash',
    'generationState': 'completed',
    'output': output,
    'safetyInstructions': AiCallableContract.educationalSafetyInstructions,
  };
}
