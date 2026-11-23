import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/ai/data/contracts/ai_callable_client.dart';
import 'package:smartnest/features/ai/data/contracts/ai_callable_contract.dart';
import 'package:smartnest/features/ai/data/contracts/ai_generation_gateway.dart';
import 'package:smartnest/features/ai/data/contracts/teacher_lesson_plan.dart';
import 'package:smartnest/features/ai/data/models/ai_feature_type.dart';
import 'package:smartnest/features/ai/data/repositories/ai_result_repository.dart';
import 'package:smartnest/features/ai/domain/ai_account_session.dart';
import 'package:smartnest/features/ai/presentation/controllers/ai_controller.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_activity_generator_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_parent_coach_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_result_detail_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_story_generator_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_studio_screen.dart';
import 'package:smartnest/features/ai/presentation/screens/ai_teacher_copilot_screen.dart';
import 'package:smartnest/features/ai/presentation/session/ai_activity_session.dart';
import 'package:smartnest/features/ai/presentation/session/ai_copilot_session.dart';
import 'package:smartnest/features/ai/presentation/session/ai_parent_coach_session.dart';
import 'package:smartnest/features/ai/presentation/session/ai_story_session.dart';
import 'package:smartnest/features/ai/services/gemini_ai_service.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    AIResultRepository.instance.resetSession();
    AICopilotSession.instance.reset();
    AIActivitySession.instance.reset();
    AIStorySession.instance.reset();
    AIParentCoachSession.instance.reset();
    AiAccountSession.instance.useDemonstration();
    await MockAuthRepository.instance.logout();
  });

  test('the flutter parser accepts the server success body', () {
    final parsed = AiCallableResponse.parse(const {
      'requestId': 'ai_req_screen-contract',
      'modelUsed': 'gemini-3.8-flash',
      'generationState': 'completed',
      'output': '{"title":"Counting with cups"}',
      'safetyInstructions': AiCallableContract.educationalSafetyInstructions,
    });

    expect(parsed.requestId, 'ai_req_screen-contract');
    expect(parsed.modelUsed, 'gemini-3.8-flash');
    expect(parsed.generationState, AiGenerationState.completed);
    expect(parsed.output, contains('Counting with cups'));
  });

  test('the callable client source does not contain a key', () {
    final source = File(
      'lib/features/ai/data/contracts/ai_callable_client.dart',
    ).readAsStringSync();
    expect(source, isNot(contains('fromEnvironment')));
    expect(source, isNot(contains('dart-define')));
    expect(source, isNot(contains('AIza')));
    expect(source, isNot(contains('package:http')));
    expect(source, isNot(contains('cloud_functions')));
  });

  testWidgets('six screens use an injected callable and keep save and refine', (
    tester,
  ) async {
    final client = _FakeCallableClient();
    final controller = AIController.inject(
      GeminiAiService(gateway: CallableAiGenerationGateway(client: client)),
    );
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.teacher,
      delay: Duration.zero,
    );
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var screen = 0;
    Future<void> show(Widget home) {
      screen += 1;
      return tester.pumpWidget(
        MaterialApp(key: ValueKey('ai-screen-$screen'), home: home),
      );
    }

    await show(AITeacherCopilotScreen(assistant: controller));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('ai-composer-field')),
      'Plan a fun counting lesson for circle time',
    );
    await tester.tap(find.byKey(const Key('ai-send-button')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Counting with cups'), findsOneWidget);
    expect(
      client.bodies.single.keys,
      containsAll(['feature', 'prompt', 'ageBand']),
    );
    expect(client.bodies.single.keys, isNot(contains('role')));
    expect(client.bodies.single.keys, isNot(contains('nurseryId')));
    expect(client.bodies.single.keys, isNot(contains('ownerUid')));
    final lesson = AIResultRepository.instance.results.single;
    expect(lesson.fromCallable, isTrue);
    expect(lesson.attribution, isNot(contains('Demo AI Response')));

    await show(AIActivityGeneratorScreen(assistant: controller));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('ai-generate-button')));
    await tester.tap(find.byKey(const Key('ai-generate-button')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Cup tapping game'), findsWidgets);

    await show(AIStoryGeneratorScreen(assistant: controller));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('story-create-button')));
    await tester.tap(find.byKey(const Key('story-create-button')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Bunny shares a basket'), findsWidgets);

    await MockAuthRepository.instance.logout();
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.parent,
      delay: Duration.zero,
    );
    await show(AIParentCoachScreen(assistant: controller));
    await tester.pump();
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('coach-q-reading')));
    await tester.tap(find.byKey(const Key('coach-q-reading')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Tidy-up time'), findsWidgets);

    await MockAuthRepository.instance.logout();
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.teacher,
      delay: Duration.zero,
    );
    await show(
      AIStudioScreen(
        feature: AIFeatureType.teacherCopilot,
        assistant: controller,
      ),
    );
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('ai-prompt-field')),
      'Plan a second counting lesson for circle time',
    );
    await tester.ensureVisible(find.byKey(const Key('ai-generate-button')));
    await tester.tap(find.byKey(const Key('ai-generate-button')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Counting with cups'), findsWidgets);

    final detailId = AIResultRepository.instance.results
        .firstWhere((item) => item.promptSnapshot.contains('second counting'))
        .id;
    await show(AIResultDetailScreen(resultId: detailId, assistant: controller));
    await tester.pump();
    expect(find.text(lesson.attribution), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('result-save')));
    await tester.tap(find.byKey(const Key('result-save')));
    await tester.pump();
    expect(AIResultRepository.instance.find(detailId)!.isSaved, isTrue);
    await tester.ensureVisible(find.byKey(const Key('result-again')));
    await tester.tap(find.byKey(const Key('result-again')));
    await tester.pump();
    await tester.pump();
    final refined = AIResultRepository.instance.results.firstWhere(
      (item) => item.refinedFromId == detailId,
    );
    expect(refined.refinedFromId, detailId);
    expect(refined.fromCallable, isTrue);

    final offline = AIController.inject(
      GeminiAiService(
        gateway: CallableAiGenerationGateway(
          client: _FakeCallableClient()..offline = true,
        ),
      ),
    );
    await show(
      AIStudioScreen(feature: AIFeatureType.teacherCopilot, assistant: offline),
    );
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('ai-prompt-field')),
      'Plan a counting lesson while offline',
    );
    await tester.ensureVisible(find.byKey(const Key('ai-generate-button')));
    await tester.tap(find.byKey(const Key('ai-generate-button')));
    await tester.pump();
    await tester.pump();
    expect(
      find.text(
        'You appear to be offline. Check the connection and try again.',
      ),
      findsOneWidget,
    );
  });
}

class _FakeCallableClient implements AiCallableClient {
  bool offline = false;
  final bodies = <Map<String, Object?>>[];

  @override
  bool get isReady => !offline;

  @override
  Future<Map<String, Object?>> call(String name, Map<String, Object?> body) {
    if (offline) {
      return Future<Map<String, Object?>>.error(
        const AiCallableTransportException(AiCallableTransportKind.offline),
      );
    }
    expect(name, 'generateAi');
    bodies.add(body);
    final feature = body['feature'];
    final age = body['ageBand']! as String;
    final prompt = body['prompt']! as String;
    final output = switch (feature) {
      'teacherCopilot' => TeacherLessonPlan.sample(age),
      'activityGeneration' => _activity(age, prompt),
      'storyGeneration' => _story(age, prompt),
      'parentCoaching' => _coach(age),
      _ => throw ArgumentError(feature),
    };
    return Future<Map<String, Object?>>.value({
      'requestId': 'ai_req_screen-contract',
      'modelUsed': 'gemini-3.8-flash',
      'generationState': 'completed',
      'output': output,
      'safetyInstructions': AiCallableContract.educationalSafetyInstructions,
    });
  }
}

String _activity(String age, String prompt) {
  final location =
      RegExp(r'Location:\s*(Home|Classroom|Outdoors)')
          .firstMatch(prompt)
          ?.group(1) ??
      'Home';
  final materialsLine =
      RegExp(r'Materials:\s*([^\n]+)').firstMatch(prompt)?.group(1) ?? 'Paper';
  final noSpecial = materialsLine.toLowerCase().contains(
    'no special materials',
  );
  final materials = noSpecial
      ? ['No Special Materials']
      : materialsLine
            .split(',')
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .take(1)
            .toList();
  var duration = 12;
  if (prompt.contains('5–10')) duration = 8;
  if (prompt.contains('15–30')) duration = 20;
  if (prompt.contains('30–45')) duration = 30;
  return jsonEncode({
    'title': 'Cup tapping game',
    'ageRange': age,
    'location': location,
    'durationMinutes': duration,
    'materials': materials.isEmpty ? ['Paper'] : materials,
    'steps': ['Sit together.', 'Tap one cup slowly.'],
    'supervision':
        'An adult stays beside the children and keeps the materials large.',
    'objective': 'Listen for a slow steady beat.',
  });
}

String _story(String age, String prompt) {
  var length = 'medium';
  var minutes = 4;
  if (prompt.contains('Short:') || prompt.contains('2–3 minutes')) {
    length = 'short';
    minutes = 3;
  } else if ((prompt.contains('Long:') || prompt.contains('6–8 minutes')) &&
      !age.startsWith('2')) {
    length = 'long';
    minutes = 6;
  }
  return jsonEncode({
    'title': 'Bunny shares a basket',
    'theme': 'Friendship',
    'ageRange': age,
    'setting': 'Garden',
    'length': length,
    'readingMinutes': minutes,
    'character': 'Bunny',
    'text': 'Bunny found a basket in the flower patch and shared it with a friend. They sat quietly and named one color together. Then they waved and sat down again.',
    'learning': 'Friends can take turns and stay close.',
  });
}

String _coach(String age) {
  return jsonEncode({
    'topic': 'Tidy-up time',
    'ageRange': age,
    'suggestions': [
      'Sing a short tidy-up song and put away one toy together.',
      'Stop while the game still feels easy.',
    ],
    'homeIdea': 'Use a basket you already have and name the color of one toy.',
    'teacherFollowUp':
        'Ask the teacher which classroom routine matches this game.',
    'limitations': 'This is a general nursery idea. This assistant cannot diagnose or assess development.',
  });
}
