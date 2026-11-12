import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/ai/data/contracts/ai_callable_contract.dart';
import 'package:smartnest/features/ai/data/contracts/teacher_lesson_plan.dart';
import 'package:smartnest/features/ai/data/contracts/ai_generation_gateway.dart';
import 'package:smartnest/features/ai/data/models/ai_feature_type.dart';
import 'package:smartnest/features/ai/data/models/ai_request.dart';
import 'package:smartnest/features/ai/data/services/ai_service.dart';
import 'package:smartnest/features/ai/services/gemini_ai_service.dart';

void main() {
  AIRequest request({
    String prompt = 'Plan a fun counting lesson for circle time',
    String ageBand = '3–4 years',
    AIFeatureType type = AIFeatureType.teacherCopilot,
    Map<String, String> extra = const {},
  }) {
    return AIRequest.create(
      type: type,
      prompt: prompt,
      ownerUserId: 'user_teacher_01',
      parameters: {'ageBand': ageBand, ...extra},
    );
  }

  test('the live service source does not read a client Gemini secret', () {
    final source = File('lib/features/ai/services/gemini_ai_service.dart')
        .readAsStringSync();

    expect(source, isNot(contains('dart-define')));
    expect(source, isNot(contains('fromEnvironment')));
    expect(source, isNot(contains('google_generative_ai')));
    expect(source, isNot(contains('gemini-1.5-flash')));
    expect(source, isNot(contains('localApiKey')));
    expect(source, isNot(contains('HttpClient')));
    expect(source, isNot(contains('generativelanguage')));
    expect(source, isNot(contains('package:http')));
  });

  test('the default gateway fails closed without a client key', () async {
    final service = GeminiAiService();

    expect(service.isReady, isFalse);
    await expectLater(
      service.generate(request()),
      throwsA(
        isA<AIServiceException>().having(
          (error) => error.message,
          'message',
          allOf(
            contains('Cloud Functions'),
            isNot(contains('dart-define')),
            isNot(contains('GEMINI_API_KEY')),
          ),
        ),
      ),
    );
  });

  test('an oversized prompt never reaches the gateway', () async {
    final gateway = _RecordingGateway(
      const AiCallableResponse(
        requestId: 'ai_req_fixed',
        modelUsed: 'gemini-3.8-flash',
        generationState: AiGenerationState.completed,
        output: 'unused',
      ),
    );
    final service = GeminiAiService(gateway: gateway);

    await expectLater(
      service.generate(request(prompt: 'a' * 801)),
      throwsA(
        isA<AIServiceException>().having(
          (error) => error.message,
          'message',
          'The prompt is too long.',
        ),
      ),
    );
    expect(gateway.calls, 0);
  });

  test('health details never reach the gateway', () async {
    final gateway = _RecordingGateway(
      const AiCallableResponse(
        requestId: 'ai_req_fixed',
        modelUsed: 'gemini-3.8-flash',
        generationState: AiGenerationState.completed,
        output: 'unused',
      ),
    );
    final service = GeminiAiService(gateway: gateway);

    await expectLater(
      service.generate(request(prompt: 'Suggest ideas about medication')),
      throwsA(isA<AIServiceException>()),
    );
    expect(gateway.calls, 0);
  });

  test('a completed gateway response keeps the server request id', () async {
    final lesson = TeacherLessonPlan.sample('3–4 years');
    final gateway = _RecordingGateway(
      AiCallableResponse(
        requestId: 'ai_req_server',
        modelUsed: 'gemini-3.8-flash',
        generationState: AiGenerationState.completed,
        output: lesson,
        safetyInstructions: AiCallableContract.educationalSafetyInstructions,
      ),
    );
    final service = GeminiAiService(gateway: gateway);
    final made = request(
      ageBand: '3-4 years',
      extra: const {'setting': 'Indoor', 'childName': 'Amaya'},
    );

    final result = await service.generate(made);

    expect(gateway.calls, 1);
    expect(gateway.last?.toJson().keys.toList(), [
      'feature',
      'prompt',
      'ageBand',
    ]);
    expect(gateway.last?.ageBand, '3–4 years');
    expect(gateway.last?.toJson().toString(), isNot(contains('Amaya')));
    expect(result.requestId, 'ai_req_server');
    expect(result.requestId, isNot(made.id));
    expect(result.title, 'Counting with cups');
    expect(result.content, lesson);
    expect(result.content, isNot(contains('Amaya')));
    expect(
      result.sections.map((section) => section.heading),
      containsAll([
        'Learning objectives',
        'Materials',
        'Steps',
        'Safety guidance',
      ]),
    );
    expect(result.ownerUserId, 'user_teacher_01');
  });

  test('an unavailable or retired model is not returned as a result', () async {
    final unavailable = GeminiAiService(
      gateway: _RecordingGateway(
        const AiCallableResponse(
          requestId: 'ai_req_server',
          modelUsed: null,
          generationState: AiGenerationState.unavailable,
          output: null,
        ),
      ),
    );
    final retired = GeminiAiService(
      gateway: _RecordingGateway(
        const AiCallableResponse(
          requestId: 'ai_req_server',
          modelUsed: 'gemini-1.5-flash',
          generationState: AiGenerationState.completed,
          output: 'old model text',
        ),
      ),
    );

    await expectLater(
      unavailable.generate(request()),
      throwsA(isA<AIServiceException>()),
    );
    await expectLater(
      retired.generate(request()),
      throwsA(isA<AIServiceException>()),
    );
  });

  test('the response parser rejects a retired model and extra fields', () {
    expect(
      () => AiCallableResponse.parse(const {
        'requestId': 'ai_req_server',
        'modelUsed': 'gemini-1.5-flash',
        'generationState': 'completed',
        'output': 'old model text',
      }),
      throwsA(isA<AIServiceException>()),
    );
    expect(
      () => AiCallableResponse.parse(const {
        'requestId': 'ai_req_server',
        'modelUsed': 'gemini-3.8-flash',
        'generationState': 'completed',
        'output': 'Count the cups.',
        'nurseryId': 'nursery_a',
      }),
      throwsA(isA<AIServiceException>()),
    );
    final parsed = AiCallableResponse.parse(const {
      'requestId': 'ai_req_server',
      'modelUsed': 'gemini-3.8-flash',
      'generationState': 'completed',
      'output': 'Count the cups.',
      'safetyInstructions': AiCallableContract.educationalSafetyInstructions,
    });
    expect(parsed.modelUsed, 'gemini-3.8-flash');
    expect(parsed.generationState, AiGenerationState.completed);
    expect(
      parsed.safetyInstructions,
      AiCallableContract.educationalSafetyInstructions,
    );

    final failure = AiCallableFailure.parse(const {
      'requestId': 'ai_req_server',
      'reason': 'missing_secret',
      'code': 'failed-precondition',
      'message': 'GEMINI_API_KEY=hidden-value',
      'safetyInstructions': AiCallableContract.educationalSafetyInstructions,
    });
    expect(failure.reason, 'missing_secret');
    expect(failure.message, AiCallableFailure.genericMessage);
    expect(failure.message, isNot(contains('hidden-value')));
    expect(failure.message, isNot(contains('GEMINI_API_KEY')));
  });
}

class _RecordingGateway implements AiGenerationGateway {
  _RecordingGateway(this.response);

  final AiCallableResponse response;
  int calls = 0;
  AiCallableRequest? last;

  @override
  bool get isReady => true;

  @override
  Future<AiCallableResponse> generate(AiCallableRequest request) async {
    calls += 1;
    last = request;
    return response;
  }
}
