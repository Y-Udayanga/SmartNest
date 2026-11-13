import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/ai/data/contracts/activity_story.dart';
import 'package:smartnest/features/ai/data/contracts/ai_callable_contract.dart';
import 'package:smartnest/features/ai/data/contracts/ai_generation_gateway.dart';
import 'package:smartnest/features/ai/data/models/ai_feature_type.dart';
import 'package:smartnest/features/ai/data/models/ai_request.dart';
import 'package:smartnest/features/ai/data/services/ai_service.dart';
import 'package:smartnest/features/ai/services/gemini_ai_service.dart';

void main() {
  test('the live prompt keeps allowlisted filters and drops a child name', () {
    final request = AIRequest.create(
      type: AIFeatureType.activityGeneration,
      prompt: 'Suggest a counting activity',
      ownerUserId: 'user_parent_01',
      parameters: const {
        'ageBand': '4-5 years',
        'location': 'Outdoors',
        'duration': '10–15 minutes',
        'materials': 'Crayons, Paper, Amaya',
        'childName': 'Amaya',
      },
    );

    final body = AiCallableContract.payloadFor(request);
    final prompt = body['prompt'] as String;

    expect(body.keys.toList()..sort(), ['ageBand', 'feature', 'prompt']);
    expect(prompt, contains('Location: Outdoors'));
    expect(prompt, contains('Duration: 10–15 minutes'));
    expect(prompt, contains('Materials: Paper, Crayons'));
    expect(prompt, isNot(contains('Amaya')));
    expect(body['ageBand'], '4–5 years');
  });

  test(
    'activity and story results map onto the existing section headings',
    () async {
      final activityGateway = _Gateway(NurseryActivity.sample('4–5 years'));
      final activity = await GeminiAiService(gateway: activityGateway).generate(
        AIRequest.create(
          type: AIFeatureType.activityGeneration,
          prompt: 'Suggest a listening game',
          ownerUserId: 'user_teacher_01',
          parameters: const {'ageBand': '4–5 years'},
        ),
      );
      expect(activity.title, 'Cup tapping game');
      expect(activity.content, 'Listen for a slow steady beat.');
      expect(activity.sections.map((section) => section.heading), [
        'Age group',
        'Duration',
        'Location',
        'Materials',
        'Steps',
        'Safety guidance',
        'Learning objective',
      ]);
      expect(
        activity.sections
            .firstWhere((section) => section.heading == 'Safety guidance')
            .body,
        contains('adult'),
      );
      expect(
        jsonEncode(activity.toIntegrationPayload()),
        isNot(contains('imageUrl')),
      );

      final storyGateway = _Gateway(NurseryStory.sample('4–5 years'));
      final story = await GeminiAiService(gateway: storyGateway).generate(
        AIRequest.create(
          type: AIFeatureType.storyGeneration,
          prompt: 'Tell a gentle garden story',
          ownerUserId: 'user_parent_01',
          parameters: const {'ageBand': '4–5 years'},
        ),
      );
      expect(story.sections.map((section) => section.heading), [
        'Story',
        'Theme',
        'Character',
        'Reading time',
        'Learning theme',
        'Setting',
      ]);
      expect(story.content, isNot(contains('{')));
      expect(story.content, contains('Bunny'));
      expect(
        story.sections
            .firstWhere((section) => section.heading == 'Reading time')
            .body,
        'Medium: 4–5 minutes',
      );
    },
  );

  test('a graphic or pictured response is a friendly refusal', () async {
    final graphic = GeminiAiService(
      gateway: _Gateway(
        jsonEncode({
          ...(jsonDecode(NurseryStory.sample()) as Map<String, dynamic>),
          'text': 'A gun appeared in the garden and everyone ran.',
          'title': 'Should Not Leak',
        }),
      ),
    );
    await expectLater(
      graphic.generate(
        AIRequest.create(
          type: AIFeatureType.storyGeneration,
          prompt: 'Tell a gentle garden story',
          ownerUserId: 'user_parent_01',
          parameters: const {'ageBand': '4–5 years'},
        ),
      ),
      throwsA(
        isA<AIServiceException>().having(
          (error) => error.message,
          'message',
          allOf(
            contains('safe activity or story'),
            isNot(contains('gun')),
            isNot(contains('Should Not Leak')),
          ),
        ),
      ),
    );

    final picture =
        jsonDecode(NurseryActivity.sample()) as Map<String, dynamic>;
    picture['imageUrl'] = 'https://example.test/fake.png';
    final pictured = GeminiAiService(gateway: _Gateway(jsonEncode(picture)));
    await expectLater(
      pictured.generate(
        AIRequest.create(
          type: AIFeatureType.activityGeneration,
          prompt: 'Suggest a listening game',
          ownerUserId: 'user_teacher_01',
          parameters: const {'ageBand': '3–4 years'},
        ),
      ),
      throwsA(
        isA<AIServiceException>().having(
          (error) => error.message,
          'message',
          allOf(
            contains('does not create pictures'),
            isNot(contains('example.test')),
          ),
        ),
      ),
    );
  });
}

class _Gateway implements AiGenerationGateway {
  _Gateway(this.output);

  final String output;

  @override
  bool get isReady => true;

  @override
  Future<AiCallableResponse> generate(AiCallableRequest request) async {
    return AiCallableResponse(
      requestId: 'ai_req_activity_story',
      modelUsed: 'gemini-3.8-flash',
      generationState: AiGenerationState.completed,
      output: output,
      safetyInstructions: AiCallableContract.educationalSafetyInstructions,
    );
  }
}
