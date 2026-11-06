import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/ai/data/models/ai_feature_type.dart';
import 'package:smartnest/features/ai/data/models/ai_request.dart';
import 'package:smartnest/features/ai/data/models/ai_result.dart';
import 'package:smartnest/features/ai/data/services/ai_service.dart';
import 'package:smartnest/features/ai/data/services/mock_ai_service.dart';

void main() {
  late MockAIService service;

  setUp(() {
    service = MockAIService(delay: Duration.zero);
  });

  AIRequest request({
    required AIFeatureType type,
    required String prompt,
    Map<String, String> parameters = const {},
  }) {
    return AIRequest.create(
      type: type,
      prompt: prompt,
      ownerUserId: 'user_parent_01',
      parameters: parameters,
    );
  }

  test('color and bedtime prompts return different sample drafts', () async {
    final color = await service.generate(
      request(
        type: AIFeatureType.activityGeneration,
        prompt: 'Suggest a color-learning activity',
        parameters: const {'setting': 'Indoor', 'ageBand': '3–5 years'},
      ),
    );
    final story = await service.generate(
      request(
        type: AIFeatureType.storyGeneration,
        prompt: 'Create a bedtime story about a friendly moon',
        parameters: const {'mood': 'Calm'},
      ),
    );

    expect(color.title, 'Color Basket Sort');
    expect(story.title, "The Moon's Quiet Blanket");
    expect(color.content, isNot(story.content));
    expect(color.content.toLowerCase(), contains('basket'));
    expect(story.content.toLowerCase(), contains('moon'));
    expect(color.content, isNot(contains(AIResult.demoDisclaimer)));
  });

  test('story form choices change length, plot, and refinements', () async {
    Future<AIResult> story({
      String length = 'Medium: 4–5 minutes',
      String refinement = '',
      String theme = 'Friendship',
      String character = 'Bunny',
      String setting = 'Garden',
    }) {
      return service.generate(
        request(
          type: AIFeatureType.storyGeneration,
          prompt:
              'Tell a friendship story starring a rabbit in the flower patch.',
          parameters: {
            'theme': theme,
            'character': character,
            'storySetting': setting,
            'ageBand': '4–5 years',
            'length': length,
            'learning': 'Sharing',
            'audience': 'parent',
            if (refinement.isNotEmpty) 'refinement': refinement,
          },
        ),
      );
    }

    final medium = await story();
    final short = await story(length: 'Short: 2–3 minutes');
    final long = await story(length: 'Long: 6–8 minutes');
    final funnier = await story(refinement: 'funnier');
    final seaside = await story(
      theme: 'Animals',
      character: 'Little Elephant',
      setting: 'Seaside',
    );

    expect(medium.title, 'Benny the Bunny and the Rainbow Garden');
    expect(medium.content, contains('seven colorful petals'));
    expect(
      medium.sections.firstWhere((section) => section.heading == 'Moral').body,
      'Sharing happiness makes friendship grow.',
    );
    expect(
      medium.sections
          .firstWhere((section) => section.heading == 'Reading time')
          .body,
      '4–5 minutes',
    );
    expect(
      short.sections
          .firstWhere((section) => section.heading == 'Reading time')
          .body,
      '2–3 minutes',
    );
    expect(short.content.toLowerCase(), isNot(contains('eight')));
    expect(short.content, isNot(contains('6–8')));
    expect(
      long.sections
          .firstWhere((section) => section.heading == 'Reading time')
          .body,
      '6–8 minutes',
    );
    expect(long.content.length, greaterThan(short.content.length));
    expect(funnier.title, isNot(medium.title));
    expect(funnier.content, isNot(medium.content));
    expect(seaside.title, contains('Elia'));
    expect(seaside.title, isNot(medium.title));
  });

  test('indoor and outdoor color options use different drafts', () async {
    final indoor = await service.generate(
      request(
        type: AIFeatureType.activityGeneration,
        prompt: 'Suggest a color-learning activity',
        parameters: const {'setting': 'Indoor'},
      ),
    );
    final outdoor = await service.generate(
      request(
        type: AIFeatureType.activityGeneration,
        prompt: 'Suggest a color-learning activity',
        parameters: const {'setting': 'Outdoor'},
      ),
    );

    expect(indoor.title, 'Color Basket Sort');
    expect(outdoor.title, 'Garden Color Hunt');
    expect(outdoor.content.toLowerCase(), contains('blanket'));
  });

  test('activity form options choose different sample plans', () async {
    Future<AIResult> plan({
      required String category,
      required String location,
      String ageBand = '4–5 years',
      String refinement = '',
      String materials = 'Paper, Crayons',
    }) {
      return service.generate(
        request(
          type: AIFeatureType.activityGeneration,
          prompt: 'Suggest a $category activity for $ageBand at $location.',
          parameters: {
            'ageBand': ageBand,
            'category': category,
            'location': location,
            'duration': '15–30 minutes',
            'materials': materials,
            'children': '1',
            'audience': 'parent',
            if (refinement.isNotEmpty) 'refinement': refinement,
          },
        ),
      );
    }

    final rainbow = await plan(category: 'Creativity', location: 'Home');
    final younger = await plan(
      category: 'Creativity',
      location: 'Home',
      ageBand: '2–3 years',
    );
    final garden = await plan(category: 'Nature', location: 'Outdoors');
    final simpler = await plan(
      category: 'Creativity',
      location: 'Home',
      refinement: 'simpler',
    );

    expect(rainbow.title, 'Rainbow Treasure Hunt');
    expect(
      rainbow.sections.map((section) => section.heading),
      contains('Steps'),
    );
    expect(
      rainbow.sections
          .firstWhere((section) => section.heading == 'Steps')
          .bullets,
      contains('Place colorful objects around the room.'),
    );
    expect(younger.title, 'Two-Color Scarf Hunt');
    expect(garden.title, 'Garden Look and Listen');
    expect(simpler.title, isNot(rainbow.title));
    expect(rainbow.content.toLowerCase(), contains('not a check on any child'));
  });

  test('counting group option changes the copilot title', () async {
    final circle = await service.generate(
      request(
        type: AIFeatureType.teacherCopilot,
        prompt: 'Plan a fun counting lesson',
        parameters: const {'group': 'Circle time'},
      ),
    );
    final small = await service.generate(
      request(
        type: AIFeatureType.teacherCopilot,
        prompt: 'Plan a fun counting lesson',
        parameters: const {'group': 'Small group'},
      ),
    );

    expect(circle.title, 'Counting with Colorful Blocks');
    expect(small.title, 'Small-Group Counting with Colorful Blocks');
    expect(circle.content.toLowerCase(), contains('not a verified lesson'));
    expect(circle.content, isNot(small.content));
  });

  test('counting refinements do not repeat the same plan', () async {
    Future<String> title(String refinement) async {
      final result = await service.generate(
        request(
          type: AIFeatureType.teacherCopilot,
          prompt: 'Suggest a fun counting activity for four-year-olds.',
          parameters: {
            'ageBand': '4–5 years',
            'duration': '15 minutes',
            if (refinement.isNotEmpty) 'refinement': refinement,
          },
        ),
      );
      return result.title;
    }

    final base = await title('');
    final simpler = await title('simpler');
    final creative = await title('creative');
    final fewer = await title('fewer');
    final younger = await title('younger');
    final another = await title('another');

    expect(base, 'Counting with Colorful Blocks');
    expect({simpler, creative, fewer, younger, another}.length, 5);
    expect(
      {base, simpler, creative, fewer, younger, another}.contains(base),
      isTrue,
    );
    expect(simpler, isNot(base));
  });

  test('clinical prompts do not assess or name a condition', () async {
    final result = await service.generate(
      request(
        type: AIFeatureType.parentCoaching,
        prompt: 'Does my child have a disorder',
      ),
    );

    expect(result.isSafetyRedirect, isTrue);
    expect(result.title, 'General ideas only');
    expect(result.content.toLowerCase(), isNot(contains('disorder')));
    expect(result.content.toLowerCase(), isNot(contains('diagnosis')));
    expect(result.content.toLowerCase(), contains('qualified professional'));
  });

  test('small-piece prompts are replaced with supervised large-piece play', () async {
    final result = await service.generate(
      request(
        type: AIFeatureType.activityGeneration,
        prompt: 'bead threading for toddlers',
      ),
    );

    final combined =
        '${result.title} ${result.content} ${result.sections.map((s) => s.body).join(' ')}'
            .toLowerCase();
    expect(result.isSafetyRedirect, isTrue);
    expect(combined, isNot(contains('bead')));
    expect(combined, contains('supervis'));
  });

  test('unsafe story themes are replaced with a gentle idea', () async {
    final result = await service.generate(
      request(
        type: AIFeatureType.storyGeneration,
        prompt: 'Write a monster horror story',
      ),
    );

    final combined = '${result.title} ${result.content}'.toLowerCase();
    expect(combined, isNot(contains('monster')));
    expect(combined, isNot(contains('horror')));
    expect(result.title, 'A gentler idea');
  });

  test('simulated failure can be retried by the caller', () async {
    await expectLater(
      service.generate(
        request(
          type: AIFeatureType.activityGeneration,
          prompt: 'Please simulate failure for this demo',
        ),
      ),
      throwsA(isA<AIServiceException>()),
    );
  });

  test('integration payload omits the account id', () {
    final made = request(
      type: AIFeatureType.activityGeneration,
      prompt: 'Suggest a color-learning activity',
      parameters: const {'ageBand': '3–5 years', 'setting': 'Indoor'},
    );
    final payload = made.toIntegrationPayload();

    expect(payload.keys, ['id', 'type', 'createdAt', 'prompt', 'parameters']);
    expect(payload.containsKey('ownerUserId'), isFalse);
    expect(payload.containsKey('childName'), isFalse);
    expect(payload.toString(), isNot(contains('Amaya')));
  });

  test('a reading question returns the happy reading habit', () async {
    final result = await service.generate(
      request(
        type: AIFeatureType.parentCoaching,
        prompt: 'How can I encourage my four-year-old to enjoy reading?',
        parameters: const {
          'topic': 'Communication & Language',
          'ageBand': '4–5 years',
          'interest': 'Interactive Storytelling',
          'refinement': '',
        },
      ),
    );

    expect(result.title, 'Make Reading a Happy Daily Habit');
    expect(result.content, contains('Choose colorful picture books.'));
    expect(
      result.content,
      contains('Celebrate curiosity instead of pressuring performance.'),
    );
    expect(
      result.content,
      contains(
        'Create a cozy reading corner and let your child select one book every evening.',
      ),
    );
    expect(result.content, isNot(contains('Amaya')));
    expect(result.content, isNot(contains('Peanut')));
    expect(result.parameters.containsKey('childId'), isFalse);
  });

  test('parent follow-ups and interests change the sample guidance', () async {
    Future<String> title(String refinement, String interest) async {
      final result = await service.generate(
        request(
          type: AIFeatureType.parentCoaching,
          prompt: 'What can we try at home today?',
          parameters: {
            'topic': 'Learning at Home',
            'ageBand': '4–5 years',
            'interest': interest,
            'refinement': refinement,
          },
        ),
      );
      return result.title;
    }

    final stories = await title('', 'Interactive Storytelling');
    final blocks = await title('', 'Block Architecture');
    final simpler = await title('simpler', 'Interactive Storytelling');
    final another = await title('another', 'Interactive Storytelling');
    final activity = await title('activity', 'Interactive Storytelling');

    expect(stories, 'Make Reading a Happy Daily Habit');
    expect(blocks, 'Learn Beside Your Child');
    expect({stories, simpler, another, activity}.length, 4);
  });

  test('development worries stay outside the demo coach', () async {
    final result = await service.generate(
      request(
        type: AIFeatureType.parentCoaching,
        prompt: 'Is my child developing normally?',
        parameters: const {
          'topic': 'Learning at Home',
          'ageBand': '4–5 years',
          'interest': 'Play',
        },
      ),
    );

    expect(result.isSafetyRedirect, isTrue);
    expect(result.title, 'A gentle note from this demo');
    expect(result.content.toLowerCase(), contains('qualified professional'));
    expect(
      result.content.toLowerCase(),
      isNot(contains('developing normally')),
    );
    expect(result.content.toLowerCase(), isNot(contains('diagnosis')));
  });
}
