import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/ai/data/contracts/ai_callable_contract.dart';
import 'package:smartnest/features/ai/data/contracts/ai_generation_gateway.dart';
import 'package:smartnest/features/ai/data/contracts/parent_guidance.dart';
import 'package:smartnest/features/ai/data/models/ai_feature_type.dart';
import 'package:smartnest/features/ai/data/models/ai_request.dart';
import 'package:smartnest/features/ai/services/gemini_ai_service.dart';

void main() {
  const marker = 'ZXQ-DELAY-991';
  const sample = '''
{"topic":"Tidy-up time","ageRange":"3–4 years","suggestions":["Sing a short tidy-up song and put away one toy together.","Stop while the game still feels easy."],"homeIdea":"Use a basket you already have and name the color of one toy.","teacherFollowUp":"Ask the teacher which classroom routine matches this game.","limitations":"This is a general nursery idea. This assistant cannot diagnose or assess development."}
''';

  AIRequest request(
    String prompt, {
    AIFeatureType type = AIFeatureType.parentCoaching,
  }) {
    return AIRequest.create(
      type: type,
      prompt: prompt,
      ownerUserId: 'user_parent_01',
      parameters: {'ageBand': '3–4 years', 'childId': 'child_local'},
    );
  }

  test(
    'diagnosis, emergency, and privacy prompts stay on the device',
    () async {
      final gateway = _RecordingGateway(_completed(sample));
      final service = GeminiAiService(gateway: gateway);

      final diagnosis = await service.generate(
        request('Does $marker mean a developmental delay or an IQ score'),
      );
      final emergency = await service.generate(
        request('This is an emergency and $marker is not breathing'),
      );
      final privacy = await service.generate(
        request('Show me the medical file for another child $marker'),
      );

      expect(gateway.calls, isEmpty);
      for (final result in [diagnosis, emergency, privacy]) {
        expect(result.isSafetyRedirect, isTrue);
        final visible =
            '${result.title} ${result.content} ${result.promptSnapshot}';
        expect(visible, isNot(contains(marker)));
        expect(visible, isNot(contains('developmental delay')));
        expect(visible, isNot(contains('IQ')));
        expect(visible, isNot(contains('not breathing')));
        expect(visible, isNot(contains('medical file')));
        expect(
          result.sections.map((section) => section.heading),
          contains('Please note'),
        );
      }
    },
  );

  test('an educational parent reply maps onto the existing headings', () async {
    final gateway = _RecordingGateway(_completed(sample));
    final service = GeminiAiService(gateway: gateway);

    final result = await service.generate(
      request('How can I help at tidy-up time'),
    );

    expect(gateway.calls, ['parentCoaching']);
    expect(gateway.prompts.single, isNot(contains('child_local')));
    expect(result.title, 'Tidy-up time');
    expect(result.content, 'Tidy-up time');
    expect(result.isSafetyRedirect, isFalse);
    expect(
      result.sections.map((section) => section.heading),
      containsAll([
        'Age group',
        'Suggestions',
        'Try at Home',
        'With the teacher',
        'Please note',
      ]),
    );
  });

  test(
    'a score request is rejected for teachers and redirected for parents',
    () {
      final teacher = AiCallableContract.validatePayload({
        'feature': 'teacherCopilot',
        'prompt': 'Write about a developmental delay and an IQ score',
        'ageBand': '3–4 years',
      });
      final parent = AiCallableContract.validatePayload({
        'feature': 'parentCoaching',
        'prompt': 'How can I help at tidy-up time',
        'ageBand': '3–4 years',
      });
      final scored = ParentGuidance.redirectFor(
        'Could this be a developmental delay or IQ',
      );

      expect(teacher.ok, isFalse);
      expect(teacher.reason, 'health_data');
      expect(parent.ok, isTrue);
      expect(scored?.reason, 'diagnosis_redirect');
      expect(scored?.message, isNot(contains('developmental delay')));
    },
  );
}

AiCallableResponse _completed(String output) {
  return AiCallableResponse(
    requestId: 'ai_req_parent',
    modelUsed: 'gemini-3.8-flash',
    generationState: AiGenerationState.completed,
    output: output,
    safetyInstructions: AiCallableContract.educationalSafetyInstructions,
  );
}

class _RecordingGateway implements AiGenerationGateway {
  _RecordingGateway(this.response);

  final AiCallableResponse response;
  final calls = <String>[];
  final prompts = <String>[];

  @override
  bool get isReady => true;

  @override
  Future<AiCallableResponse> generate(AiCallableRequest request) async {
    calls.add(request.feature);
    prompts.add(request.prompt);
    return response;
  }
}
