import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/ai/data/contracts/ai_callable_client.dart';
import 'package:smartnest/features/ai/data/contracts/ai_callable_contract.dart';
import 'package:smartnest/features/ai/data/contracts/ai_generation_gateway.dart';
import 'package:smartnest/features/ai/data/models/ai_feature_type.dart';
import 'package:smartnest/features/ai/data/models/ai_generation_phase.dart';
import 'package:smartnest/features/ai/data/repositories/ai_result_repository.dart';
import 'package:smartnest/features/ai/data/services/firebase_ai_callable_client.dart';
import 'package:smartnest/features/ai/data/contracts/teacher_lesson_plan.dart';
import 'package:smartnest/features/ai/domain/ai_account_session.dart';
import 'package:smartnest/features/ai/domain/ai_feature_access.dart';
import 'package:smartnest/features/ai/presentation/controllers/ai_controller.dart';
import 'package:smartnest/features/ai/presentation/navigation/ai_feature_pages.dart';
import 'package:smartnest/features/ai/services/gemini_ai_service.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/auth/data/repositories/mock_auth_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    AIResultRepository.instance.resetSession();
    AiAccountSession.instance.useTrustedSession();
    AiAccountSession.instance.applyTrustedClaims(
      uid: '',
      roleClaim: null,
      nurseryClaim: null,
    );
    await MockAuthRepository.instance.logout();
  });

  test('the shared controller binds the Firebase callable client', () {
    final controller = File(
      'lib/features/ai/presentation/controllers/ai_controller.dart',
    ).readAsStringSync();
    final client = File(
      'lib/features/ai/data/services/firebase_ai_callable_client.dart',
    ).readAsStringSync();

    expect(controller, contains('FirebaseAiCallableClient'));
    expect(controller, contains("client: FirebaseAiCallableClient()"));
    expect(controller, isNot(contains('UnboundAiCallableClient')));
    expect(client, contains('httpsCallable'));
    expect(client, isNot(contains('google_generative_ai')));
    expect(client, isNot(contains('fromEnvironment')));
    expect(client, isNot(contains('GEMINI_API_KEY')));
    expect(AIController.instance.liveGatewayBound, isTrue);
  });

  test('a bound client calls generateAi and keeps identity off the body', () async {
    final names = <String>[];
    final client = FirebaseAiCallableClient(
      readyOverride: true,
      invoke: (name, body) async {
        names.add(name);
        expect(body.keys.toList(), ['feature', 'prompt', 'ageBand']);
        return _completed(TeacherLessonPlan.sample('3–4 years'));
      },
    );
    final gateway = CallableAiGenerationGateway(client: client);

    final response = await gateway.generate(
      const AiCallableRequest(
        feature: 'teacherCopilot',
        prompt: 'Plan a fun counting lesson for circle time',
        ageBand: '3–4 years',
      ),
    );

    expect(client.isReady, isTrue);
    expect(names, ['generateAi']);
    expect(response.output, contains('Counting with cups'));
  });

  test('parent claims can use parent tools and cannot use the teacher copilot', () async {
    _signIn('parent');
    expect(AiAccountSession.instance.role, UserRole.parent);
    expect(
      AIFeatureAccess.forRole(AiAccountSession.instance.role),
      AIFeatureAccess.parentFeatures,
    );
    expect(
      AiAccountSession.instance.allows(AIFeatureType.parentCoaching),
      isTrue,
    );
    expect(
      AiAccountSession.instance.allows(AIFeatureType.teacherCopilot),
      isFalse,
    );

    final calls = <String>[];
    final controller = _controller(calls, parent: true);
    final blocked = await controller.submit(
      type: AIFeatureType.teacherCopilot,
      prompt: 'Plan a fun counting lesson for circle time',
      parameters: const {'ageBand': '3–4 years'},
    );
    expect(blocked, isNull);
    expect(controller.status, AiAssistantStatus.permissionDenied);
    expect(calls, isEmpty);
    expect(AIResultRepository.instance.results, isEmpty);

    final created = await controller.submit(
      type: AIFeatureType.parentCoaching,
      prompt: 'How can I support sharing skills?',
      parameters: const {'ageBand': '3–4 years'},
    );
    expect(created, isNotNull);
    expect(created!.title, 'Tidy-up time');
    expect(controller.status, AiAssistantStatus.success);
    expect(calls, ['generateAi']);
  });

  test('teacher claims can use the copilot and cannot use parent coaching', () async {
    _signIn('teacher');
    expect(
      AIFeatureAccess.forRole(AiAccountSession.instance.role),
      AIFeatureAccess.teacherFeatures,
    );
    expect(
      AiAccountSession.instance.allows(AIFeatureType.teacherCopilot),
      isTrue,
    );
    expect(
      AiAccountSession.instance.allows(AIFeatureType.parentCoaching),
      isFalse,
    );

    final calls = <String>[];
    final controller = _controller(calls, parent: false);
    final blocked = await controller.submit(
      type: AIFeatureType.parentCoaching,
      prompt: 'How can I support sharing skills?',
      parameters: const {'ageBand': '3–4 years'},
    );
    expect(blocked, isNull);
    expect(controller.status, AiAssistantStatus.permissionDenied);
    expect(calls, isEmpty);

    final created = await controller.submit(
      type: AIFeatureType.teacherCopilot,
      prompt: 'Plan a fun counting lesson for circle time',
      parameters: const {'ageBand': '3–4 years'},
    );
    expect(created?.title, 'Counting with cups');
    expect(controller.status, AiAssistantStatus.success);
    expect(calls, ['generateAi']);
    expect(created!.content, isNot(contains('Amaya')));
  });

  test('an unknown claim is not treated as a parent', () {
    AiAccountSession.instance.applyTrustedClaims(
      uid: 'user_1',
      roleClaim: 'guardian',
      nurseryClaim: 'nursery_a',
    );

    expect(AiAccountSession.instance.role, isNull);
    expect(
      AiAccountSession.instance.allows(AIFeatureType.activityGeneration),
      isFalse,
    );
  });

  test('a selected demo role does not grant access without a Firebase session', () async {
    await MockAuthRepository.instance.demoLoginAsRole(
      UserRole.teacher,
      delay: Duration.zero,
    );
    expect(AiAccountSession.instance.role, isNull);

    final controller = AIController.inject(GeminiAiService());
    final result = await controller.submit(
      type: AIFeatureType.teacherCopilot,
      prompt: 'Plan a fun counting lesson for circle time',
      parameters: const {'ageBand': '3–4 years'},
    );

    expect(result, isNull);
    expect(controller.status, AiAssistantStatus.unauthenticated);
    expect(controller.errorMessage, 'Sign in is required.');
    expect(AIResultRepository.instance.results, isEmpty);
  });

  test('a signed-out caller is rejected before the gateway', () async {
    final calls = <String>[];
    final controller = _controller(calls, parent: false);
    final result = await controller.submit(
      type: AIFeatureType.teacherCopilot,
      prompt: 'Plan a fun counting lesson for circle time',
      parameters: const {'ageBand': '3–4 years'},
    );

    expect(result, isNull);
    expect(controller.status, AiAssistantStatus.unauthenticated);
    expect(calls, isEmpty);
    expect(AIResultRepository.instance.results, isEmpty);
  });

  test('an unavailable gateway does not invent an answer', () async {
    _signIn('teacher');
    final controller = AIController.inject(GeminiAiService());
    final result = await controller.submit(
      type: AIFeatureType.teacherCopilot,
      prompt: 'Plan a fun counting lesson for circle time',
      parameters: const {'ageBand': '3–4 years'},
    );

    expect(result, isNull);
    expect(controller.status, AiAssistantStatus.unavailable);
    expect(controller.errorMessage, contains('Cloud Functions'));
    expect(AIResultRepository.instance.results, isEmpty);
  });

  test('the shared controller reports an unbound callable as unavailable', () async {
    _signIn('teacher');
    final result = await AIController.instance.submit(
      type: AIFeatureType.teacherCopilot,
      prompt: 'Plan a fun counting lesson for circle time',
      parameters: const {'ageBand': '3–4 years'},
    );

    expect(result, isNull);
    expect(AIController.instance.status, AiAssistantStatus.unavailable);
    expect(AIController.instance.errorMessage, contains('Cloud Functions'));
    expect(AIResultRepository.instance.results, isEmpty);
  });

  test('network, timeout, and empty responses stay failures', () async {
    _signIn('teacher');
    final offline = await _submitMapped(
      FirebaseException(
        plugin: 'test',
        code: 'unavailable',
        message: 'network error',
      ),
    );
    expect(offline.status, AiAssistantStatus.offline);
    expect(
      offline.errorMessage,
      'You appear to be offline. Check the connection and try again.',
    );

    final timedOut = await _submitMapped(
      FirebaseException(
        plugin: 'test',
        code: 'deadline-exceeded',
        message: 'deadline',
      ),
    );
    expect(timedOut.status, AiAssistantStatus.timeout);
    expect(timedOut.errorMessage, contains('too long'));

    final empty = AIController.inject(
      GeminiAiService(
        gateway: CallableAiGenerationGateway(
          client: FirebaseAiCallableClient(
            readyOverride: true,
            invoke: (name, body) async => null,
          ),
        ),
      ),
    );
    final missing = await empty.submit(
      type: AIFeatureType.teacherCopilot,
      prompt: 'Plan a fun counting lesson for circle time',
      parameters: const {'ageBand': '3–4 years'},
    );
    expect(missing, isNull);
    expect(empty.status, AiAssistantStatus.empty);
    expect(empty.errorMessage, contains('empty response'));
    expect(AIResultRepository.instance.results, isEmpty);
  });

  test('the controller reports loading before generating', () async {
    _signIn('teacher');
    final gate = Completer<Object?>();
    final seen = <AiAssistantStatus>[];
    final controller = AIController.inject(
      GeminiAiService(
        gateway: CallableAiGenerationGateway(
          client: FirebaseAiCallableClient(
            readyOverride: true,
            invoke: (name, body) => gate.future,
          ),
        ),
      ),
    );
    controller.addListener(() => seen.add(controller.status));

    final pending = controller.submit(
      type: AIFeatureType.teacherCopilot,
      prompt: 'Plan a fun counting lesson for circle time',
      parameters: const {'ageBand': '3–4 years'},
    );

    expect(controller.status, AiAssistantStatus.generating);
    expect(controller.phase, AIGenerationPhase.generating);
    expect(seen, contains(AiAssistantStatus.loading));
    expect(seen, contains(AiAssistantStatus.generating));

    gate.complete(_completed(TeacherLessonPlan.sample('3–4 years')));
    final result = await pending;
    expect(result?.title, 'Counting with cups');
    expect(controller.status, AiAssistantStatus.success);
  });

  testWidgets('a successful callable result can be opened', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    _signIn('teacher');
    final controller = _controller(<String>[], parent: false);
    final created = await controller.submit(
      type: AIFeatureType.teacherCopilot,
      prompt: 'Plan a fun counting lesson for circle time',
      parameters: const {'ageBand': '3–4 years'},
    );
    AIController.instance.prepareForScreen();

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () => openAIResultDetail(context, created!.id),
              child: const Text('Open result'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Open result'));
    await tester.pumpAndSettle();

    expect(find.text('Counting with cups'), findsWidgets);
  });
}

void _signIn(String role) {
  AiAccountSession.instance.useTrustedSession();
  AiAccountSession.instance.applyTrustedClaims(
    uid: '${role}_uid',
    roleClaim: role,
    nurseryClaim: 'nursery_a',
    displayName: role == 'teacher' ? 'Nimal Teacher' : 'Amaya Parent',
  );
}

AIController _controller(List<String> calls, {required bool parent}) {
  return AIController.inject(
    GeminiAiService(
      gateway: CallableAiGenerationGateway(
        client: FirebaseAiCallableClient(
          readyOverride: true,
          invoke: (name, body) async {
            calls.add(name);
            final age = body['ageBand']! as String;
            final output = parent
                ? _coach(age)
                : TeacherLessonPlan.sample(age);
            return _completed(output);
          },
        ),
      ),
    ),
  );
}

Future<AIController> _submitMapped(FirebaseException error) async {
  final controller = AIController.inject(
    GeminiAiService(
      gateway: CallableAiGenerationGateway(
        client: FirebaseAiCallableClient(
          readyOverride: true,
          invoke: (name, body) => Future<Object?>.error(error),
        ),
      ),
    ),
  );
  await controller.submit(
    type: AIFeatureType.teacherCopilot,
    prompt: 'Plan a fun counting lesson for circle time',
    parameters: const {'ageBand': '3–4 years'},
  );
  return controller;
}

Map<String, Object?> _completed(String output) {
  return {
    'requestId': 'ai_req_bound',
    'modelUsed': 'gemini-3.8-flash',
    'generationState': 'completed',
    'output': output,
    'safetyInstructions': AiCallableContract.educationalSafetyInstructions,
  };
}

String _coach(String age) {
  return '''
{"topic":"Tidy-up time","ageRange":"$age","suggestions":["Sing a short tidy-up song and put away one toy together.","Stop while the game still feels easy."],"homeIdea":"Use a basket you already have and name the color of one toy.","teacherFollowUp":"Ask the teacher which classroom routine matches this game.","limitations":"This is a general nursery idea. This assistant cannot diagnose or assess development."}
''';
}
