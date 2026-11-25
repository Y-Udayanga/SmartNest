import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/ai/data/contracts/ai_callable_client.dart';
import 'package:smartnest/features/ai/data/contracts/ai_callable_contract.dart';
import 'package:smartnest/features/ai/data/contracts/ai_generation_gateway.dart';
import 'package:smartnest/features/ai/data/contracts/teacher_lesson_plan.dart';
import 'package:smartnest/features/ai/data/repositories/ai_result_repository.dart';
import 'package:smartnest/features/ai/data/services/firebase_ai_callable_client.dart';
import 'package:smartnest/features/ai/domain/ai_account_session.dart';
import 'package:smartnest/features/ai/presentation/controllers/ai_controller.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_parent_coach_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_teacher_copilot_screen.dart';
import 'package:smartnest/features/ai/presentation/session/ai_copilot_session.dart';
import 'package:smartnest/features/ai/presentation/session/ai_parent_coach_session.dart';
import 'package:smartnest/features/ai/services/gemini_ai_service.dart';

void main() {
  setUp(() {
    AIResultRepository.instance.resetSession();
    AICopilotSession.instance.reset();
    AIParentCoachSession.instance.reset();
    AiAccountSession.instance.useTrustedSession();
    AiAccountSession.instance.applyTrustedClaims(
      uid: '',
      roleClaim: null,
      nurseryClaim: null,
    );
  });

  testWidgets('teacher chat sends, shows the live reply, and saves it', (
    tester,
  ) async {
    _signIn('teacher');
    final calls = <String>[];
    await _pump(
      tester,
      AITeacherCopilotScreen(assistant: _assistant(calls, parent: false)),
      const Size(900, 2400),
    );

    expect(find.text('Secure assistant'), findsWidgets);
    expect(find.text('Start a classroom conversation'), findsOneWidget);
    expect(find.text('Sample draft'), findsNothing);
    expect(find.textContaining('Typing a demo'), findsNothing);

    await tester.enterText(
      find.byKey(const Key('ai-composer-field')),
      'Plan a counting lesson for circle time',
    );
    await tester.tap(find.byKey(const Key('ai-send-button')));
    await tester.pump();
    await tester.pump();

    expect(calls, ['generateAi']);
    expect(find.text('Plan a counting lesson for circle time'), findsOneWidget);
    expect(find.textContaining('Counting with cups'), findsWidgets);
    expect(find.textContaining('Large plastic cups'), findsWidgets);
    expect(find.text('Sample draft'), findsNothing);

    final saved = AIResultRepository.instance.results.single;
    await tester.ensureVisible(find.byKey(Key('copilot-save-${saved.id}')));
    await tester.tap(find.byKey(Key('copilot-save-${saved.id}')));
    await tester.pump();
    expect(AIResultRepository.instance.find(saved.id)!.isSaved, isTrue);

    await tester.ensureVisible(
      find.byKey(Key('copilot-refine-simpler-${saved.id}')),
    );
    await tester.tap(find.byKey(Key('copilot-refine-simpler-${saved.id}')));
    await tester.pump();
    await tester.pump();

    expect(calls, ['generateAi', 'generateAi']);
    expect(AIResultRepository.instance.results, hasLength(2));
  });

  testWidgets('teacher chat retries a rate limit without a mock answer', (
    tester,
  ) async {
    _signIn('teacher');
    var calls = 0;
    final assistant = AIController.inject(
      GeminiAiService(
        gateway: CallableAiGenerationGateway(
          client: FirebaseAiCallableClient(
            readyOverride: true,
            invoke: (name, body) async {
              calls += 1;
              if (calls == 1) {
                throw FirebaseException(
                  plugin: 'functions',
                  code: 'resource-exhausted',
                );
              }
              return _completed(TeacherLessonPlan.sample('3–4 years'));
            },
          ),
        ),
      ),
    );
    await _pump(
      tester,
      AITeacherCopilotScreen(assistant: assistant),
      const Size(900, 2400),
    );

    await tester.enterText(
      find.byKey(const Key('ai-composer-field')),
      'Plan a counting lesson for circle time',
    );
    await tester.tap(find.byKey(const Key('ai-send-button')));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('too many requests'), findsOneWidget);
    expect(find.textContaining('Counting with cups'), findsNothing);
    expect(AIResultRepository.instance.results, isEmpty);

    await tester.ensureVisible(find.byKey(const Key('ai-retry-button')));
    await tester.tap(find.byKey(const Key('ai-retry-button')));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Counting with cups'), findsWidgets);
    expect(AIResultRepository.instance.results, hasLength(1));
  });

  testWidgets('parent chat shows a live reply and a follow-up', (tester) async {
    _signIn('parent');
    var calls = 0;
    final assistant = AIController.inject(
      GeminiAiService(
        gateway: CallableAiGenerationGateway(
          client: FirebaseAiCallableClient(
            readyOverride: true,
            invoke: (name, body) async {
              calls += 1;
              expect(body.keys.toList(), ['feature', 'prompt', 'ageBand']);
              final age = body['ageBand']! as String;
              final topic = calls == 1 ? 'Tidy-up time' : 'Story time';
              return _completed(_coach(age, topic));
            },
          ),
        ),
      ),
    );
    await _pump(
      tester,
      AIParentCoachScreen(assistant: assistant),
      const Size(900, 2800),
    );

    expect(find.text('Secure assistant'), findsWidgets);
    expect(find.textContaining('This chat stays on this device'), findsWidgets);
    expect(find.textContaining("I'm your SmartNest Parent Coach"), findsNothing);
    expect(find.text('Amaya'), findsNothing);

    await tester.enterText(
      find.byKey(const Key('ai-composer-field')),
      'How can we make tidy-up time easier at home?',
    );
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Tidy-up time'), findsWidgets);
    expect(find.textContaining('basket'), findsWidgets);
    final first = AIResultRepository.instance.results.single;
    expect(first.content, isNot(contains('Amaya')));

    await tester.ensureVisible(find.byKey(Key('coach-save-${first.id}')));
    await tester.tap(find.byKey(Key('coach-save-${first.id}')));
    await tester.pump();
    expect(AIResultRepository.instance.find(first.id)!.isSaved, isTrue);

    await tester.ensureVisible(find.byKey(Key('coach-another-${first.id}')));
    await tester.tap(find.byKey(Key('coach-another-${first.id}')));
    await tester.pump();
    await tester.pump();

    expect(calls, 2);
    expect(find.textContaining('Story time'), findsWidgets);
  });

  testWidgets('parent chat keeps the composer above the keyboard', (
    tester,
  ) async {
    _signIn('parent');
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: AIParentCoachScreen(assistant: _assistant([], parent: true)),
      ),
    );
    await tester.pump();

    final field = tester.getRect(find.byKey(const Key('ai-composer-field')));
    expect(field.bottom, lessThanOrEqualTo(800 - 280));
    expect(tester.takeException(), isNull);
  });

  testWidgets('chat layouts stay within a small screen', (tester) async {
    _signIn('teacher');
    await _pump(
      tester,
      AITeacherCopilotScreen(assistant: _assistant([], parent: false)),
      const Size(360, 700),
    );
    expect(tester.takeException(), isNull);

    _signIn('parent');
    AIParentCoachSession.instance.reset();
    await _pump(
      tester,
      AIParentCoachScreen(assistant: _assistant([], parent: true)),
      const Size(360, 700),
    );
    expect(tester.takeException(), isNull);
  });
}

void _signIn(String role) {
  AiAccountSession.instance.useTrustedSession();
  AiAccountSession.instance.applyTrustedClaims(
    uid: '${role}_uid',
    roleClaim: role,
    nurseryClaim: 'nursery_a',
  );
}

AIController _assistant(List<String> calls, {required bool parent}) {
  return AIController.inject(
    GeminiAiService(
      gateway: CallableAiGenerationGateway(
        client: FirebaseAiCallableClient(
          readyOverride: true,
          invoke: (name, body) async {
            calls.add(name);
            final age = body['ageBand']! as String;
            return _completed(
              parent ? _coach(age, 'Tidy-up time') : TeacherLessonPlan.sample(age),
            );
          },
        ),
      ),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget home, Size size) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump();
}

Map<String, Object?> _completed(String output) {
  return {
    'requestId': 'ai_req_chat',
    'modelUsed': 'gemini-3.8-flash',
    'generationState': 'completed',
    'output': output,
    'safetyInstructions': AiCallableContract.educationalSafetyInstructions,
  };
}

String _coach(String age, String topic) {
  return '''
{"topic":"$topic","ageRange":"$age","suggestions":["Sing a short tidy-up song and put away one toy together.","Stop while the game still feels easy."],"homeIdea":"Use a basket you already have and name the color of one toy.","teacherFollowUp":"Ask the teacher which classroom routine matches this game.","limitations":"This is a general nursery idea. This assistant cannot diagnose or assess development."}
''';
}
