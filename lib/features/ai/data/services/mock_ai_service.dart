import '../models/ai_feature_type.dart';
import '../models/ai_ids.dart';
import '../models/ai_request.dart';
import '../models/ai_result.dart';
import 'ai_service.dart';

/// Curated, rule-based demo responses.
///
/// Different prompts and options choose different sample drafts. Nothing here
/// calls a live model, and child names are never read.
class MockAIService implements AIService {
  Duration delay;

  MockAIService({this.delay = const Duration(milliseconds: 850)});

  static final MockAIService instance = MockAIService();

  @override
  Future<AIResult> generate(AIRequest request) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    final prompt = request.prompt.trim();
    if (prompt.length < 3) {
      throw const AIServiceException(
        'Add a few words so the demo assistant knows what to suggest.',
      );
    }
    if (prompt.toLowerCase().contains('simulate failure')) {
      throw const AIServiceException(
        'The demo assistant could not finish that idea. Please try again.',
      );
    }

    final guard = _guard('$prompt ${request.parameters.values.join(' ')}');
    final parentConcern =
        request.type == AIFeatureType.parentCoaching &&
        guard == _Guard.ok &&
        _parentConcern(prompt);
    final draft = switch (guard) {
      _Guard.clinical => _clinicalDraft(),
      _Guard.unsafeTheme => _gentleDraft(),
      _Guard.smallParts => _largePiecesDraft(),
      _Guard.ok =>
        parentConcern
            ? _parentConcernDraft(request.parameters['refinement'] ?? '')
            : _draftFor(request),
    };

    final content = _compose(
      request,
      draft.body,
      includeFocus: guard == _Guard.ok && !parentConcern,
    );
    return AIResult(
      id: AIIds.next('ai_res'),
      requestId: request.id,
      type: request.type,
      title: draft.title,
      content: content,
      sections: draft.sections,
      createdAt: DateTime.now(),
      mockStatus: AIMockStatus.generated,
      isSaved: false,
      ownerUserId: request.ownerUserId,
      promptSnapshot: prompt,
      parameters: request.parameters,
      isSafetyRedirect: guard != _Guard.ok || parentConcern,
    );
  }

  _Draft _draftFor(AIRequest request) {
    switch (request.type) {
      case AIFeatureType.assistantChat:
      case AIFeatureType.adminInsights:
        throw const AIServiceException(
          'Administrator insights require a live provider.',
        );
      case AIFeatureType.activityGeneration:
        return _activity(request);
      case AIFeatureType.storyGeneration:
        return _story(request);
      case AIFeatureType.parentCoaching:
        return _parent(request);
      case AIFeatureType.teacherCopilot:
        return _copilot(request);
    }
  }

  _Draft _activity(AIRequest request) {
    final prompt = request.prompt;
    final outdoor =
        _activityLocation(request) == 'Outdoors' &&
        !_has(prompt, ['rain', 'rainy']);
    final refinement = request.parameters['refinement'] ?? '';
    final category = request.parameters['category'] ?? '';
    if (refinement.isEmpty &&
        _has(prompt, ['color', 'colour', 'colors', 'colours'])) {
      if (outdoor) {
        return _Draft(
          title: 'Garden Color Hunt',
          body: 'Spread a blanket outside and lay out four large scarves: red, blue, yellow, and green. Invite children to point to matching colors on flowers, toys, or clothing from the path. Leave plants growing where they are.',
          sections: const [
            AIResultSection(
              heading: 'What you need',
              bullets: [
                'A picnic blanket',
                'Four large colored scarves',
                'A familiar outdoor space',
              ],
            ),
            AIResultSection(
              heading: 'How to play',
              bullets: [
                'Name one color and hunt for it together.',
                'Clap when someone finds a match.',
                'Trade scarves so everyone tries a new color.',
              ],
            ),
            AIResultSection(
              heading: 'Supervision',
              body: 'An adult stays with the group. Skip the garden if the ground is wet or crowded.',
            ),
          ],
        );
      }
      return _Draft(
        title: 'Color Basket Sort',
        body: 'Set two wide baskets on a clear floor and offer large paper squares or scarves in red, blue, yellow, and green. Children sort by color, then build a simple rainbow line.',
        sections: const [
          AIResultSection(
            heading: 'What you need',
            bullets: [
              'Large colored scarves or paper squares',
              'Two wide baskets',
              'Open floor space',
            ],
          ),
          AIResultSection(
            heading: 'How to play',
            bullets: [
              'Show one color and name it together.',
              'Sort the pieces into the matching basket.',
              'Line four colors up and sing their names.',
            ],
          ),
          AIResultSection(
            heading: 'Supervision',
            body: 'An adult handles scissors if any paper needs cutting. Pieces stay large.',
          ),
        ],
      );
    }
    if (refinement.isEmpty && _has(prompt, ['rain', 'rainy'])) {
      return _Draft(
        title: 'Window-Drum Rain Band',
        body: 'Stay indoors. Give each child a plastic bowl and a wooden spoon to tap a slow rain rhythm. Look at the window, name what you see, then march in place on a dry rug.',
        sections: const [
          AIResultSection(
            heading: 'What you need',
            bullets: [
              'Plastic bowls',
              'Wooden spoons',
              'A dry rug away from the door',
            ],
          ),
          AIResultSection(
            heading: 'How to play',
            bullets: [
              'Tap slowly, then stop and listen.',
              'Whisper a rain word: drip, drop, cloud.',
              'Put instruments down before anyone moves to the rug.',
            ],
          ),
          AIResultSection(
            heading: 'Supervision',
            body: 'Keep children away from wet floors and the open door. An adult leads the song.',
          ),
        ],
      );
    }
    if (refinement.isEmpty &&
        _has(prompt, ['count', 'counting', 'number', 'numbers'])) {
      return _Draft(
        title: 'Five Friendly Frogs',
        body: 'Count to five with large frog pictures or big soft toys. Lift one at a time, clap the number, and hop that many gentle hops. Stop at five.',
        sections: const [
          AIResultSection(
            heading: 'What you need',
            bullets: [
              'Five large picture cards or soft toys',
              'Space for tiny hops',
            ],
          ),
          AIResultSection(
            heading: 'How to play',
            bullets: [
              'Line the frogs up where everyone can see them.',
              'Count together from one to five.',
              'Hop once for each frog, then sit and count again.',
            ],
          ),
          AIResultSection(
            heading: 'Supervision',
            body: 'An adult keeps hops small and the floor clear. This is play, not a test of a child.',
          ),
        ],
      );
    }
    if (category.isNotEmpty || refinement.isNotEmpty) {
      return _plannedActivity(request);
    }
    if (outdoor) {
      return _Draft(
        title: 'Blanket Picnic Patterns',
        body: 'On a dry blanket, sort large leaves, pinecones, or picture cards by size. Talk about big and small. Leave living plants where they are.',
        sections: const [
          AIResultSection(
            heading: 'What you need',
            bullets: [
              'A blanket',
              'Large natural items already on the ground, or picture cards',
            ],
          ),
          AIResultSection(
            heading: 'Supervision',
            body: 'An adult checks that nothing sharp or tiny is in the pile and stays with the group.',
          ),
        ],
      );
    }
    return _Draft(
      title: 'Texture Treasure Baskets',
      body: 'Fill two baskets with safe, large textures: a cotton scarf, a sponge, a cardboard square, and a wooden spoon. Children feel one item, name it, and pass it along.',
      sections: const [
        AIResultSection(
          heading: 'What you need',
          bullets: [
            'Cotton scarf',
            'Clean sponge',
            'Cardboard square',
            'Wooden spoon',
          ],
        ),
        AIResultSection(
          heading: 'How to play',
          bullets: [
            'Offer one item at a time.',
            'Ask “soft or smooth?” and accept any curious answer.',
            'Pack the basket together when you finish.',
          ],
        ),
        AIResultSection(
          heading: 'Supervision',
          body:
              'An adult chooses every item and stays beside younger children.',
        ),
      ],
    );
  }

  String _activityLocation(AIRequest request) {
    final location = request.parameters['location'];
    if (location == 'Home' ||
        location == 'Classroom' ||
        location == 'Outdoors') {
      return location!;
    }
    if (request.parameters['setting'] == 'Outdoor') return 'Outdoors';
    return 'Home';
  }

  _Draft _plannedActivity(AIRequest request) {
    final age = _activityValue(request, 'ageBand', '3–4 years');
    final duration = _activityValue(request, 'duration', '10–15 minutes');
    final category = _activityValue(request, 'category', 'Creativity');
    final location = _activityLocation(request);
    final children = _activityValue(request, 'children', '1');
    final audience = _activityValue(request, 'audience', 'parent');
    final refinement = request.parameters['refinement'] ?? '';
    final young = age.startsWith('2');
    final title = _activityTitle(category, location, age, refinement);
    final materials = _activityMaterials(
      request.parameters['materials'] ?? '',
      young,
      refinement,
    );
    final steps = _activitySteps(location, young);
    final objective = _activityObjective(category);
    final homeIdea = young
        ? 'At home, repeat one step on the floor for a few minutes. Stay beside your child and use only large pieces.'
        : 'At home, repeat one step with materials you already have. Keep the same color or count and stop while it is still fun.';
    final sections = <AIResultSection>[
      AIResultSection(heading: 'Age group', body: age),
      AIResultSection(heading: 'Duration', body: duration),
      AIResultSection(heading: 'Category', body: category),
      AIResultSection(heading: 'Location', body: location),
      AIResultSection(heading: 'Materials', bullets: materials),
      AIResultSection(heading: 'Learning objective', body: objective),
      AIResultSection(heading: 'Steps', bullets: steps),
      const AIResultSection(
        heading: 'Safety guidance',
        body: 'An adult supervises the whole activity. Use large pieces only. Do not use bleach, slime, candles, or anything a child could swallow.',
      ),
      AIResultSection(
        heading: 'Adaptation suggestions',
        body: young
            ? 'Invite a point or a clap instead of walking. Watching counts as joining in. Stop after one or two turns.'
            : 'Offer a seated job. Accept a pass. Repeat a step for a child who wants another turn.',
      ),
      AIResultSection(heading: 'Related home-learning idea', body: homeIdea),
      if (audience == 'teacher')
        AIResultSection(
          heading: 'Classroom preparation',
          body:
              'Lay the materials out before children arrive and plan turns for $children. Pack everything away before the next routine. This draft is not a published lesson.',
        ),
      if (audience != 'teacher')
        const AIResultSection(
          heading: 'Parent participation',
          body: 'Sit with your child and name what you see. Use paper, books, or toys you already have. Praise the try, not a perfect result.',
        ),
    ];
    return _Draft(
      title: title,
      body:
          '$title is a demo $category idea for $location. Set aside $duration for $children. Review it before you use it. It is a sample activity, not a check on any child.',
      sections: sections,
    );
  }

  String _activityValue(AIRequest request, String key, String fallback) {
    final value = request.parameters[key]?.trim() ?? '';
    if (value.isEmpty) return fallback;
    return value;
  }

  String _activityTitle(
    String category,
    String location,
    String age,
    String refinement,
  ) {
    if (refinement == 'simpler') return 'Simpler $category Play';
    if (refinement == 'creative') return 'Creative $category Adventure';
    if (refinement == 'fewer') return 'Fewer-Materials $category Play';
    if (refinement == 'younger') return 'Younger $category Play';
    if (refinement == 'another') return 'Another $category Idea';
    if (category == 'Creativity' && location == 'Home') {
      if (age.startsWith('2')) return 'Two-Color Scarf Hunt';
      return 'Rainbow Treasure Hunt';
    }
    return switch (category) {
      'Language' =>
        location == 'Outdoors' ? 'Path Word Walk' : 'Picture Book Echo',
      'Early Mathematics' =>
        location == 'Outdoors' ? 'Nature Number Hunt' : 'Basket Counting',
      'Motor Skills' =>
        location == 'Outdoors' ? 'Outdoor Balance Walk' : 'Slow Movement Path',
      'Nature' =>
        location == 'Outdoors'
            ? 'Garden Look and Listen'
            : 'Windowsill Nature Look',
      'Music' =>
        location == 'Classroom' ? 'Circle Spoon Band' : 'Gentle Spoon Band',
      'Social Skills' =>
        location == 'Outdoors' ? 'Partner Garden Walk' : 'Pass the Basket',
      'Sensory Exploration' =>
        location == 'Outdoors'
            ? 'Outdoor Texture Walk'
            : 'Scarf Texture Baskets',
      _ =>
        location == 'Outdoors'
            ? 'Outdoor Color Walk'
            : location == 'Classroom'
            ? 'Classroom Rainbow Studio'
            : 'Rainbow Treasure Hunt',
    };
  }

  List<String> _activityMaterials(String raw, bool young, String refinement) {
    if (refinement == 'fewer' ||
        raw.trim().isEmpty ||
        raw.contains('No Special Materials')) {
      return const [
        'No extra materials',
        'A clear floor',
        'An adult to lead the play',
      ];
    }
    final names = raw
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty);
    final safe = <String>[];
    for (final name in names) {
      switch (name) {
        case 'Paper':
          safe.add('Large sheets of colored paper');
        case 'Crayons':
          safe.add(
            young ? 'One chunky crayon held by an adult' : 'Chunky crayons',
          );
        case 'Blocks':
          safe.add('Large building blocks');
        case 'Books':
          safe.add('Picture books with thick pages');
        case 'Balls':
          safe.add('Soft balls');
        case 'Recycled Materials':
          safe.add(young ? 'One large cardboard box' : 'Large cardboard boxes');
        case 'Natural Objects':
          safe.add('Large leaves or pinecones an adult has checked');
        default:
          safe.add(name);
      }
    }
    if (safe.isEmpty) {
      return const [
        'Large sheets of colored paper',
        'Large soft toys',
        'A basket',
      ];
    }
    if (!young &&
        safe.every(
          (item) => item.contains('paper') || item.contains('Paper'),
        )) {
      safe.add('A basket');
    }
    return safe;
  }

  List<String> _activitySteps(String location, bool young) {
    if (young) {
      return const [
        'Sit together and show one large colorful piece.',
        'Ask the child to point to one matching color.',
        'Place two pieces in a basket together.',
        'Celebrate the try and put the pieces away.',
      ];
    }
    if (location == 'Outdoors') {
      return const [
        'Choose one color before you leave the path.',
        'Point to that color on flowers, clothing, or a scarf.',
        'Sort the finds into a basket together.',
        'Celebrate looking, then bring the basket back inside.',
      ];
    }
    if (location == 'Classroom') {
      return const [
        'Place colorful objects where the group can reach them.',
        'Ask the children to find one color at a time.',
        'Sort objects into matching groups.',
        'Celebrate effort and participation, and accept a pass.',
      ];
    }
    return const [
      'Place colorful objects around the room.',
      'Ask the child to find one color at a time.',
      'Sort objects into matching groups.',
      'Celebrate effort and participation.',
    ];
  }

  String _activityObjective(String category) {
    return switch (category) {
      'Language' =>
        'New words, listening, and sharing a book or a short phrase.',
      'Early Mathematics' =>
        'Early number recognition, counting practice, and sorting.',
      'Motor Skills' =>
        'Balance, large-body movement, and stopping when asked.',
      'Nature' =>
        'Noticing outdoor or natural details and caring for living things.',
      'Music' => 'Steady beat, listening, and starting and stopping together.',
      'Social Skills' =>
        'Turn taking, inviting a friend, and accepting a pass.',
      'Sensory Exploration' => 'Naming textures and choosing how to join in.',
      _ => 'Color noticing, sorting, and joyful participation.',
    };
  }

  _Draft _story(AIRequest request) {
    final prompt = request.prompt;
    final playful = request.parameters['mood'] == 'Playful';
    final refinement = request.parameters['refinement'] ?? '';
    final theme = request.parameters['theme'] ?? '';
    if (refinement.isEmpty &&
        _has(prompt, ['bedtime', 'sleep', 'moon', 'night', 'goodnight'])) {
      if (playful) {
        return _Draft(
          title: 'The Moon Who Learned to Giggle',
          body: 'The moon peeked into a quiet bedroom and saw a blanket fort. A little bunny whispered, “One giggle, then sleep.” They counted three soft stars, shared a yawn, and the moon dimmed its light. Everyone stayed safe in bed.',
          sections: const [
            AIResultSection(
              heading: 'Read it slowly',
              bullets: [
                'Use a quiet giggle, then a whisper.',
                'Count three stars on your fingers.',
                'End with the lights low and a goodnight wave.',
              ],
            ),
          ],
        );
      }
      return _Draft(
        title: "The Moon's Quiet Blanket",
        body: 'The moon spread a silver blanket over the garden. A sleepy owl said, “The day is finished.” Flowers closed. A child in the story hugged a teddy, listened to one slow song, and the room grew still. Nothing scary visited the night.',
        sections: const [
          AIResultSection(
            heading: 'After the story',
            bullets: [
              'Name one cozy thing in the room.',
              'Take three slow breaths together.',
              'Say goodnight to one toy.',
            ],
          ),
        ],
      );
    }
    if (theme.isNotEmpty || refinement.isNotEmpty) {
      return _plannedStory(request);
    }
    if (_has(prompt, ['animal', 'animals', 'garden', 'bunny', 'bird'])) {
      return _Draft(
        title: playful ? 'Bunny’s Giggling Picnic' : 'The Garden Friends',
        body: playful
            ? 'Bunny set three big leaves as plates. Squirrel brought a song, and Bird brought a ribbon. They shared the ribbon, giggled once, and saved the rest of the game for tomorrow. Everyone had a turn.'
            : 'Bunny, Squirrel, and Bird found one watering can. They took turns giving drinks to the flowers. Then they sat together and named the colors they could see. The garden stayed kind and quiet.',
        sections: const [
          AIResultSection(
            heading: 'Talk about it',
            bullets: [
              'Who shared?',
              'What color did they notice?',
              'How can we take turns today?',
            ],
          ),
        ],
      );
    }
    return _Draft(
      title: playful ? 'Pip the Hopping Star' : 'Pip the Sharing Star',
      body: playful
          ? 'Pip was a small star who loved to hop from cloud to cloud. Pip saved the last hop for a friend, and they counted “one, two, three” before they rested. The sky stayed bright and friendly.'
          : 'Pip was a small star with two shiny stickers. Pip kept one and gave one to a new friend. They sang a tiny song and watched the evening grow calm. Sharing made room for both of them.',
      sections: const [
        AIResultSection(
          heading: 'Talk about it',
          bullets: [
            'What did Pip share?',
            'How did the friend feel?',
            'What could we share today?',
          ],
        ),
      ],
    );
  }

  _Draft _plannedStory(AIRequest request) {
    final theme = _storyValue(request, 'theme', 'Friendship');
    final character = _storyValue(request, 'character', 'Bunny');
    final setting = _storyValue(request, 'storySetting', 'Garden');
    final age = _storyValue(request, 'ageBand', '4–5 years');
    final learning = _storyValue(request, 'learning', 'Sharing');
    final lengthLabel = _storyValue(request, 'length', 'Medium: 4–5 minutes');
    final refinement = request.parameters['refinement'] ?? '';
    final custom = request.parameters['customCharacter'] ?? '';
    final name = _storyName(character, custom);
    final minutes = _readingMinutes(lengthLabel, refinement);
    final tale = _storyTale(
      theme: theme,
      character: character,
      name: name,
      setting: setting,
      learning: learning,
      minutes: minutes,
      refinement: refinement,
    );
    final story = tale.paragraphs.join('\n\n');
    return _Draft(
      title: tale.title,
      body:
          '$story\n\nMoral: "${tale.moral}" This is a demo story for nursery reading. Read it yourself before you share it.',
      sections: [
        AIResultSection(heading: 'Age group', body: age),
        AIResultSection(heading: 'Reading time', body: minutes),
        AIResultSection(heading: 'Theme', body: theme),
        AIResultSection(heading: 'Character', body: name),
        AIResultSection(heading: 'Setting', body: setting),
        AIResultSection(heading: 'Learning theme', body: learning),
        AIResultSection(heading: 'Story', body: story),
        AIResultSection(heading: 'Moral', body: tale.moral),
      ],
    );
  }

  String _storyValue(AIRequest request, String key, String fallback) {
    final value = request.parameters[key]?.trim() ?? '';
    if (value.isEmpty) return fallback;
    return value;
  }

  String _storyName(String character, String custom) {
    switch (character) {
      case 'Teddy Bear':
        return 'Tilly';
      case 'Little Elephant':
        return 'Elia';
      case 'Friendly Robot':
        return 'Beep';
      case 'Butterfly':
        return 'Lila';
      case 'Little Explorer':
        return 'Nova';
      case 'Custom Character':
        final trimmed = custom.trim();
        if (trimmed.isEmpty) return 'Sam';
        return trimmed;
      default:
        return 'Benny';
    }
  }

  String _readingMinutes(String lengthLabel, String refinement) {
    if (refinement == 'shorter') return '2–3 minutes';
    if (refinement == 'longer') return '6–8 minutes';
    if (lengthLabel.startsWith('Short')) return '2–3 minutes';
    if (lengthLabel.startsWith('Long')) return '6–8 minutes';
    return '4–5 minutes';
  }

  _Tale _storyTale({
    required String theme,
    required String character,
    required String name,
    required String setting,
    required String learning,
    required String minutes,
    required String refinement,
  }) {
    final benny =
        theme == 'Friendship' &&
        character == 'Bunny' &&
        setting == 'Garden' &&
        learning == 'Sharing';
    if (refinement.isEmpty && benny) {
      return _bennyTale(minutes);
    }
    final title = switch (refinement) {
      'shorter' => 'A Shorter Story for $name',
      'longer' => 'A Longer Story for $name',
      'dialogue' => '$name Speaks Up',
      'simpler' => 'Simple Words for $name',
      'ending' => 'A New Ending for $name',
      'funnier' => '$name and the Giggling Moment',
      'another' => 'A Different $theme Story',
      _ => '$name Visits the $setting',
    };
    final moral = switch (refinement) {
      'ending' => 'A kind new ending can be shared too.',
      'funnier' => 'Laughing together is a gentle kind of joy.',
      'simpler' => 'Friends can share.',
      _ => _moralFor(theme, learning),
    };
    final paragraphs = _storyParagraphs(
      name: name,
      setting: setting,
      theme: theme,
      learning: learning,
      minutes: minutes,
      refinement: refinement,
    );
    return _Tale(title, paragraphs, moral);
  }

  _Tale _bennyTale(String minutes) {
    const opening =
        'Benny was a little bunny who loved exploring his garden. One morning, he discovered a beautiful flower with seven colorful petals.';
    const middle =
        'When his friends arrived, Benny wanted to keep the flower all to himself. But after seeing how happy everyone became when they admired it together, he learned that sharing joyful moments makes them even more special.';
    const close =
        'Soon, Benny and his friends planted more colorful flowers, creating a garden everyone could enjoy.';
    const extra =
        'They hummed a soft song, took turns watering the new flowers, and waved goodbye when the visit was done. Benny kept none of the petals. He kept the happy feeling instead.';
    final paragraphs = switch (minutes) {
      '2–3 minutes' => [
        opening,
        'He showed the flower to his friends and they smiled together.',
      ],
      '6–8 minutes' => [opening, middle, close, extra],
      _ => [opening, middle, close],
    };
    return _Tale(
      'Benny the Bunny and the Rainbow Garden',
      paragraphs,
      'Sharing happiness makes friendship grow.',
    );
  }

  String _moralFor(String theme, String learning) {
    return switch (theme) {
      'Kindness' => 'A small kind act can brighten a whole day.',
      'Sharing' => 'Sharing happiness makes friendship grow.',
      'Nature' => 'Caring for living things is a way to be kind.',
      'Animals' => 'Every friend, big or small, likes a gentle hello.',
      'Adventure' => 'A small adventure is enough when friends stay together.',
      'Imagination' => 'Pretend play is a safe place to try new ideas.',
      'Teamwork' => 'Working together makes a big job feel friendly.',
      'Bedtime' => 'A quiet ending helps the day feel finished.',
      _ => 'Learning about $learning helps friendship grow.',
    };
  }

  List<String> _storyParagraphs({
    required String name,
    required String setting,
    required String theme,
    required String learning,
    required String minutes,
    required String refinement,
  }) {
    if (refinement == 'simpler') {
      return [
        '$name went to the $setting.',
        '$name saw a friend.',
        'They shared a smile. They felt glad.',
      ];
    }
    if (refinement == 'dialogue') {
      return [
        '$name arrived in the $setting and waved.',
        '$name said, “Would you like to look with me?” A friend said, “Yes. We can take turns.”',
        'They talked about $learning, then sat down together. Nobody was left out.',
      ];
    }
    if (refinement == 'ending') {
      return [
        '$name began a $theme story in the $setting.',
        'The friends tried one plan, then tried a kinder one.',
        'At the end, $name drew a picture for each friend and they hung the pictures where everyone could see them.',
      ];
    }
    if (refinement == 'funnier') {
      return [
        '$name wiggled and giggled in the $setting.',
        'A flower tickled $name on the nose. The friends wiggled too, then sat down before anyone bumped.',
        'They laughed once more, shared a wave, and the giggle stayed gentle.',
      ];
    }
    if (refinement == 'another') {
      return [
        'This is a different $theme story for $name.',
        'In the $setting, $name found a smooth stone and passed it around the circle.',
        'Each friend held the stone, named one good thing, and passed it on. The story ended with the stone back in $name’s pocket.',
      ];
    }
    final opening = '$name went to the $setting to practice $theme.';
    final middle =
        'A friend wanted a turn. $name remembered $learning and made room.';
    final close = 'They finished together and felt proud of the kind choice.';
    final extra =
        'On the way back, $name retold the day in a calm voice. The friends added one sentence each, then rested.';
    return switch (minutes) {
      '2–3 minutes' => [opening, close],
      '6–8 minutes' => [opening, middle, close, extra],
      _ => [opening, middle, close],
    };
  }

  _Draft _parent(AIRequest request) {
    final topic = request.parameters['topic'] ?? '';
    final refinement = request.parameters['refinement'] ?? '';
    if (topic.isEmpty && refinement.isEmpty) {
      return _legacyParent(request);
    }
    return _plannedParent(request);
  }

  _Draft _plannedParent(AIRequest request) {
    final age = request.parameters['ageBand']?.trim().isNotEmpty == true
        ? request.parameters['ageBand']!
        : '3–5 years';
    final plan = _coachPlan(
      _parentFocus(request),
      request.parameters['refinement'] ?? '',
    );
    return _Draft(
      title: plan.title,
      body:
          '${plan.intro} ${plan.suggestions.join(' ')} Try at home: ${plan.tryAtHome} This is general home-learning guidance, not medical or psychological treatment.',
      sections: [
        AIResultSection(heading: 'Age group', body: age),
        AIResultSection(heading: 'Suggestions', bullets: plan.suggestions),
        AIResultSection(heading: 'Try at Home', body: plan.tryAtHome),
        AIResultSection(heading: 'With the teacher', bullets: plan.teacher),
        const AIResultSection(
          heading: 'Please note',
          body: 'These are general ideas for home. This demo cannot assess a child or replace a conversation with the nursery and a qualified professional.',
        ),
      ],
    );
  }

  _Draft _legacyParent(AIRequest request) {
    final prompt = request.prompt;
    final moment = request.parameters['moment'] ?? 'Home play';
    if (_has(prompt, ['share', 'sharing', 'turn', 'turns'])) {
      return _Draft(
        title: 'The Two-Basket Turn Game',
        body: 'Put two toys in one basket and an empty basket beside it. You and your child move one toy across, then the other person takes a turn. Name the turn: “My turn, your turn.” Keep it to a few minutes and stop while it is still fun. This is general play guidance, not medical or psychological treatment.',
        sections: [
          AIResultSection(
            heading: 'Try this',
            bullets: const [
              'Use two large toys, not tiny pieces.',
              'Sit on the floor together.',
              'Praise the turn, not a score.',
            ],
          ),
          const AIResultSection(
            heading: 'Please note',
            body: 'If sharing is worrying you, talk with the nursery team. This demo cannot assess behavior or suggest treatment.',
          ),
          AIResultSection(heading: 'Shaped for', body: moment),
        ],
      );
    }
    if (_has(prompt, ['routine', 'bedtime', 'morning', 'goodnight']) ||
        moment == 'Routine') {
      return const _Draft(
        title: 'A Three-Step Goodnight',
        body: 'Try the same three steps each evening: a wash, one short book, and a lights-low song. Tell your child what is next in a calm voice. Skip anything that does not fit your home. This is a general routine idea, not medical or psychological treatment.',
        sections: [
          AIResultSection(
            heading: 'A simple order',
            bullets: [
              'Wash hands and face',
              'Read one short book',
              'Sing one quiet song',
            ],
          ),
          AIResultSection(
            heading: 'Please note',
            body: 'Sleep worries that persist are for a qualified professional, not this demo.',
          ),
        ],
      );
    }
    if (_has(prompt, ['feeling', 'feelings', 'upset', 'calm']) ||
        moment == 'Feelings') {
      return const _Draft(
        title: 'Name It With a Picture',
        body: 'Look at a picture book and point to a happy face, a sad face, and a calm face. Say the word, then copy a slow breath. You do not need to fix the feeling. Stay close and keep the moment short. This is general guidance, not medical or psychological treatment.',
        sections: [
          AIResultSection(
            heading: 'Try this',
            bullets: [
              'Use a familiar picture book.',
              'Offer a drink of water and a cuddle if they want one.',
              'Return to play when they are ready.',
            ],
          ),
          AIResultSection(
            heading: 'Please note',
            body: 'If big feelings are getting in the way of daily life, speak with the nursery and a qualified professional.',
          ),
        ],
      );
    }
    return _Draft(
      title: 'Ten Minutes Side by Side',
      body: 'Sit on the floor and join the play your child already chose. Copy one action, then add one simple idea, such as stacking two large blocks or rolling a ball. Follow their lead and end while everyone is still enjoying it. This is general home-learning guidance, not medical or psychological treatment.',
      sections: [
        const AIResultSection(
          heading: 'Try this',
          bullets: [
            'Put phones aside for the ten minutes.',
            'Narrate what you see: “You stacked two.”',
            'Let them choose the last game.',
          ],
        ),
        AIResultSection(heading: 'Shaped for', body: moment),
      ],
    );
  }

  String _parentFocus(AIRequest request) {
    final prompt = request.prompt;
    final topic = request.parameters['topic'] ?? '';
    final interest = request.parameters['interest'] ?? '';
    if (_has(prompt, ['read', 'reading', 'book', 'books'])) {
      return 'reading';
    }
    if (_has(prompt, ['screen', 'screens', 'tablet'])) {
      return 'screens';
    }
    if (_has(prompt, ['share', 'sharing', 'turn', 'turns'])) {
      return 'sharing';
    }
    if (_has(prompt, ['bedtime', 'goodnight'])) {
      return 'bedtime';
    }
    if (_has(prompt, ['nursery'])) {
      return 'nursery';
    }
    if (_has(prompt, ['play'])) {
      return 'play';
    }
    switch (topic) {
      case 'Positive Daily Routines':
        return 'routine';
      case 'Communication & Language':
        return 'reading';
      case 'Creativity & Play':
        return 'creativity';
      case 'Building Independence':
        return 'independence';
      case 'Social Skills':
        return 'sharing';
      case 'Parent–Teacher Communication':
        return 'teacher';
      default:
        break;
    }
    if (_has(interest, ['story', 'stories', 'book', 'books', 'storytelling'])) {
      return 'reading';
    }
    if (_has(interest, ['art', 'paint', 'color', 'colour'])) {
      return 'creativity';
    }
    if (_has(interest, ['garden', 'nature'])) {
      return 'play';
    }
    return 'home';
  }

  _CoachPlan _coachPlan(String focus, String refinement) {
    final variants = _coachVariants(focus);
    return switch (refinement) {
      'more' => variants[1],
      'activity' => variants[2],
      'simpler' => variants[3],
      'another' => variants[4],
      _ => variants[0],
    };
  }

  List<_CoachPlan> _coachVariants(String focus) {
    const teacher = [
      'Discuss classroom interests.',
      'Ask about recent learning activities.',
      'Share a short home observation if it feels useful.',
      'This demo does not send a message to the teacher.',
    ];
    _CoachPlan plan(
      String title,
      String intro,
      List<String> suggestions,
      String tryAtHome, [
      List<String>? notes,
    ]) {
      return _CoachPlan(
        title: title,
        intro: intro,
        suggestions: suggestions,
        tryAtHome: tryAtHome,
        teacher: notes ?? teacher,
      );
    }

    switch (focus) {
      case 'reading':
        return [
          plan(
            'Make Reading a Happy Daily Habit',
            'Reading can stay short, cozy, and led by your child.',
            const [
              'Choose colorful picture books.',
              'Read together for a few minutes each day.',
              'Ask simple questions about the pictures.',
              'Let your child choose the story.',
              'Celebrate curiosity instead of pressuring performance.',
            ],
            'Create a cozy reading corner and let your child select one book every evening.',
          ),
          plan(
            'More Ways to Keep Reading Light',
            'A few extra ideas can keep books playful.',
            const [
              'Use silly voices for one page, then a calm voice for the next.',
              'Let your child turn the pages.',
              'Point to a picture and wait for their word.',
              'Stop while they still want one more page.',
              'Keep the same cozy spot so the habit feels familiar.',
            ],
            'Add one soft cushion and keep two picture books within easy reach.',
          ),
          plan(
            'One Cozy Reading Activity',
            'One small activity is enough for today.',
            const [
              'Sit together in the reading corner.',
              'Your child picks the book.',
              'Read only a few pages.',
              'Ask one question about a picture.',
              'End with a hug or a high five.',
            ],
            'Try a three-minute picture walk with the book your child chose.',
          ),
          plan(
            'Two Easy Reading Minutes',
            'Shorter is still a real reading habit.',
            const [
              'Look at one picture together.',
              'Name one thing you both see.',
            ],
            'Open one picture book, name one thing, and close it with a smile.',
          ),
          plan(
            'A Picture Walk Before Bed',
            'Here is another way to enjoy a book without a long reading time.',
            const [
              'Walk through the pictures without reading every word.',
              'Let your child tell what is happening.',
              'Repeat a favorite page if they ask.',
              'Keep the ending calm.',
            ],
            'Choose a familiar picture book and let your child tell the story in their own words.',
          ),
        ];
      case 'screens':
        return [
          plan(
            'Play That Leaves the Screen Off',
            'Hands-on play can fill the time a screen might have taken.',
            const [
              'Offer two toys and let your child pick one.',
              'Build, sort, or pretend for a few minutes.',
              'Join the play instead of directing it.',
              'Put the screen in another room during the activity.',
            ],
            'Set a basket of blocks on the floor and build one tower together.',
          ),
          plan(
            'More Screen-Free Play Ideas',
            'A little variety helps when a child asks for a screen.',
            const [
              'Have a scarf dance in the living room.',
              'Sort socks by color.',
              'Tell a story with two stuffed animals.',
              'Look out of the window and name three things.',
            ],
            'Keep a small basket of scarves and animals ready for a quick swap.',
          ),
          plan(
            'A Basket Instead of a Screen',
            'One ready basket makes the swap easier.',
            const [
              'Fill a basket with large blocks or scarves.',
              'Offer it before the screen is turned on.',
              'Play beside your child for five minutes.',
            ],
            'Prepare the basket earlier in the day so it is ready when you need it.',
          ),
          plan(
            'One Toy, No Screen',
            'The simplest swap is one toy and your company.',
            const [
              'Pick one large toy.',
              'Play with it together for two minutes.',
            ],
            'Sit on the floor with one toy and follow your child’s idea.',
          ),
          plan(
            'A Window Walk Indoors',
            'Another screen-free idea uses only the view outside.',
            const [
              'Stand at a window together.',
              'Name a color, an animal, or a vehicle.',
              'Wave at something friendly you both see.',
            ],
            'Spend a minute at the window and name one thing that moves.',
          ),
        ];
      case 'sharing':
        return [
          plan(
            'Sharing Can Be a Short Game',
            'Sharing is easier when the turn is short and the toys are large.',
            const [
              'Use two large toys.',
              'Say “my turn” and “your turn.”',
              'Keep each turn very short.',
              'Praise the turn, not a score.',
              'Stop while the game is still fun.',
            ],
            'Roll one ball back and forth and name each turn.',
          ),
          plan(
            'More Gentle Sharing Practice',
            'Extra practice can stay playful.',
            const [
              'Trade one sticker or one block.',
              'Use a sand timer only if it stays fun.',
              'Offer a duplicate toy when waiting is hard.',
              'Name the feeling if someone is disappointed.',
            ],
            'Set out two matching toys so waiting is easier.',
          ),
          plan(
            'The Pass-the-Basket Activity',
            'One passing game is enough sharing practice.',
            const [
              'Put one toy in a basket.',
              'Pass the basket.',
              'Each person takes one short turn.',
              'Clap for the pass.',
            ],
            'Pass a basket with one soft toy from you to your child and back.',
          ),
          plan('One Turn Each', 'A simpler version uses a single pass.', const [
            'You take one turn.',
            'Your child takes one turn.',
          ], 'Stack one block each, then put the blocks away together.'),
          plan(
            'Side-by-Side Instead of Sharing One Toy',
            'Another idea is parallel play with two of the same thing.',
            const [
              'Give each person a similar toy.',
              'Play next to each other.',
              'Invite a swap only if your child offers.',
            ],
            'Set two cars on the rug and drive them side by side.',
          ),
        ];
      case 'play':
        return [
          plan(
            'Learning That Hides Inside Play',
            'Play is already a way to practice words, counting, and kindness.',
            const [
              'Follow the game your child started.',
              'Add one new word while you play.',
              'Count two or three objects if it fits.',
              'Let your child lead the ending.',
            ],
            'Join a block game and count the blocks as you stack them.',
          ),
          plan(
            'More Learning Through Play',
            'You can stretch the same game a little further.',
            const [
              'Sort the toys by color.',
              'Tell a tiny story about one toy.',
              'Ask “what happens next?”',
              'Notice one kind action.',
            ],
            'Choose three toys and invent one sentence about each.',
          ),
          plan(
            'A Five-Minute Play Lesson',
            'One short game can carry one idea.',
            const [
              'Pick blocks or animals.',
              'Play the child’s way first.',
              'Add one counting or color word.',
              'Stop after a few minutes.',
            ],
            'Play with three animals and give each one a one-word name.',
          ),
          plan(
            'Copy Their Play',
            'The simpler version is to copy, not to teach.',
            const ['Watch what they do.', 'Copy it once.'],
            'Copy one action your child makes, then smile and wait.',
          ),
          plan(
            'A Pretend Shop',
            'Another play idea is a tiny shop on the floor.',
            const [
              'Use boxes as goods.',
              'Take turns being the shopper.',
              'Name one item as you pass it.',
            ],
            'Set two boxes on a cushion and pretend to buy one item.',
          ),
        ];
      case 'bedtime':
        return [
          plan(
            'An Easy Three-Step Bedtime',
            'A short, same-every-night order can feel calming.',
            const [
              'Wash hands and face.',
              'Read one short book.',
              'Sing one quiet song.',
              'Use the same order each evening.',
              'Skip any step that does not fit your home.',
            ],
            'Choose the book before the wash so the next step is already waiting.',
          ),
          plan(
            'A Little More About Bedtime',
            'Small warnings and a dim room can help the same routine.',
            const [
              'Give a gentle “one more minute” warning.',
              'Dim one lamp.',
              'Keep voices soft.',
              'Use the same goodnight phrase.',
            ],
            'Pick one goodnight phrase and use it after the song.',
          ),
          plan(
            'Bedtime Book and Song',
            'One activity can be the heart of the routine.',
            const [
              'Sit in the same spot.',
              'Read a few pages.',
              'Sing one short song.',
              'Say goodnight to one toy.',
            ],
            'Let your child tuck one toy in after the song.',
          ),
          plan(
            'Two Calm Bedtime Steps',
            'A simpler routine can be only two steps.',
            const ['Read one page.', 'Sing one quiet line.'],
            'Read a single page and hum one line of a familiar song.',
          ),
          plan(
            'A Goodnight Window',
            'Another bedtime idea is a quiet look outside.',
            const [
              'Look at the dark window together.',
              'Name one quiet thing.',
              'Wave goodnight.',
              'Walk to bed.',
            ],
            'Wave goodnight to the moon or a streetlight, then walk to bed.',
          ),
        ];
      case 'nursery':
        return [
          plan(
            'Getting Ready for Nursery Together',
            'Preparation can be practical and reassuring.',
            const [
              'Look at the nursery bag together.',
              'Practice saying hello with a wave.',
              'Read a short book about friends or school.',
              'Talk about one familiar adult they will see.',
              'Keep the first mornings unhurried.',
            ],
            'Pack one comfort item and let your child put it in the bag.',
          ),
          plan(
            'More Ways to Prepare for Nursery',
            'Extra rehearsal can stay light.',
            const [
              'Practice putting on a coat.',
              'Role-play goodbye and hello.',
              'Visit the route if that feels calm.',
              'Name one thing they can tell you after nursery.',
            ],
            'Practice a short goodbye hug and a wave at the door.',
          ),
          plan(
            'A Nursery Hello Practice',
            'One hello game is a friendly activity.',
            const [
              'Wave at a stuffed animal.',
              'Say hello in a cheerful voice.',
              'Ask the animal one simple question.',
              'Wave goodbye.',
            ],
            'Use one stuffed animal as a pretend classmate and wave hello.',
          ),
          plan(
            'One Nursery Step',
            'The simpler version is a single familiar action.',
            const ['Look at the bag together.', 'Wave hello once.'],
            'Put one item in the nursery bag and wave at it together.',
          ),
          plan(
            'A Story About the Nursery Door',
            'Another idea is a tiny story about arriving.',
            const [
              'Tell a three-line story about arriving.',
              'Include a friendly hello.',
              'End with playtime.',
            ],
            'Tell a three-line story that ends with your child playing.',
          ),
        ];
      case 'routine':
        return [
          plan(
            'A Gentle Day in Three Parts',
            'A daytime routine can be play, a tidy-up, and a calm pause.',
            const [
              'Start with a few minutes of play.',
              'Tidy one basket together.',
              'Share a snack or a story.',
              'Tell your child what comes next.',
              'Keep the order similar each day.',
            ],
            'Choose one basket to tidy and then read one page as the calm pause.',
          ),
          plan(
            'More Shape for the Day',
            'Pictures can make the order easier to see.',
            const [
              'Draw three simple pictures for the order.',
              'Point to the picture before you change activity.',
              'Leave room for a silly moment.',
              'End the sequence the same way.',
            ],
            'Draw play, tidy, and story on one sheet and point as you go.',
          ),
          plan(
            'The Picture Routine Card',
            'One card can hold the routine.',
            const [
              'Fold a paper into three boxes.',
              'Draw the three parts.',
              'Let your child point to what is next.',
            ],
            'Make one three-box card and use it once today.',
          ),
          plan('Two-Step Day', 'A simpler routine has only two parts.', const [
            'Play for a few minutes.',
            'Tidy one toy.',
          ], 'Play with one toy, then put that toy in a basket.'),
          plan(
            'A Song Between Activities',
            'Another routine idea uses a short song as the signal.',
            const [
              'Sing the same two lines before a change.',
              'Wait for your child to join if they want.',
              'Then move to the next part.',
            ],
            'Hum the same two lines before tidy-up time.',
          ),
        ];
      case 'creativity':
        return [
          plan(
            'Make Something With What You Have',
            'Creativity can use paper, crayons, and a few minutes.',
            const [
              'Offer large paper and crayons.',
              'Let your child choose the colors.',
              'Make one mark beside them.',
              'Talk about the picture without correcting it.',
            ],
            'Tape one sheet of paper to the table and draw one shape together.',
          ),
          plan(
            'More Creative Play at Home',
            'A second idea can reuse the same paper.',
            const [
              'Tear paper into large pieces.',
              'Arrange the pieces into a picture.',
              'Name the colors.',
              'Save it on the fridge if your child wants.',
            ],
            'Tear three large paper pieces and arrange them into a pretend animal.',
          ),
          plan('A Color Collage', 'One collage is a complete activity.', const [
            'Pick two colors.',
            'Tear or draw with those colors.',
            'Tell a one-sentence story about the picture.',
          ], 'Use only blue and yellow paper for a short collage.'),
          plan(
            'One Crayon Mark',
            'The simpler version is a single mark.',
            const ['Offer one crayon.', 'Make one mark each.'],
            'Draw one line each on a shared sheet of paper.',
          ),
          plan(
            'A Pretend Band',
            'Another creative idea needs no paper.',
            const [
              'Tap a pot with a wooden spoon.',
              'Clap a slow pattern.',
              'Take turns leading.',
            ],
            'Tap a pot four times and invite your child to copy the pattern.',
          ),
        ];
      case 'independence':
        return [
          plan(
            'Small Choices That Build Independence',
            'Independence grows from choices a child can really manage.',
            const [
              'Offer two shirts or two snacks.',
              'Let your child try a step before you help.',
              'Keep the choices limited.',
              'Notice the effort, not only the result.',
            ],
            'Offer two snack cups and let your child carry the one they chose.',
          ),
          plan(
            'More Independent Moments',
            'A few extra jobs can stay small.',
            const [
              'Put one cup on a low shelf.',
              'Invite them to hang a coat on a low hook.',
              'Ask them to choose the book.',
              'Help only when they ask.',
            ],
            'Move one cup to a reachable shelf for tomorrow’s snack.',
          ),
          plan(
            'The Two-Choice Activity',
            'One choosing game is enough.',
            const [
              'Show two options.',
              'Wait for a point or a word.',
              'Follow that choice.',
            ],
            'Hold up two books and read the one your child points to.',
          ),
          plan('One Job', 'A simpler step is a single small job.', const [
            'Ask them to carry one soft item.',
            'Thank them for the help.',
          ], 'Let your child carry a cushion to the reading spot.'),
          plan(
            'Dressing One Step',
            'Another idea is practicing a single dressing step.',
            const [
              'Set out a loose hat or cardigan.',
              'Let them try once.',
              'Help with a smile if they want.',
            ],
            'Practice putting on a hat, then celebrate the try.',
          ),
        ];
      case 'teacher':
        return [
          plan(
            'A Kind Conversation With the Teacher',
            'A short, specific chat helps home and nursery work together.',
            const [
              'Discuss classroom interests.',
              'Ask about recent learning activities.',
              'Share relevant home observations appropriately.',
              'Keep the note or conversation short and kind.',
            ],
            'Write one sentence about something your child enjoyed at home, and share it at pickup if you wish.',
            const [
              'Discuss classroom interests.',
              'Ask about recent learning activities.',
              'Share relevant home observations appropriately.',
              'This demo does not send a message to the teacher.',
            ],
          ),
          plan(
            'Questions You Could Ask the Teacher',
            'A few open questions keep the conversation useful.',
            const [
              'Which play did my child enjoy this week?',
              'What song or book is the class using?',
              'Is there a simple idea we can echo at home?',
              'What is a good time for a longer chat?',
            ],
            'Choose one question and ask it at pickup or in a note you send yourself.',
          ),
          plan(
            'One Home Note to Share',
            'One observation is a complete activity.',
            const [
              'Notice one thing your child enjoyed.',
              'Write it in a single sentence.',
              'Share it only if you want to.',
            ],
            'Write: “At home we enjoyed a short picture book.”',
          ),
          plan(
            'One Question Only',
            'The simpler version is a single question.',
            const [
              'Ask what the class played today.',
              'Thank the teacher for the answer.',
            ],
            'Ask one question at pickup and leave space for a short answer.',
          ),
          plan(
            'Listen First',
            'Another approach is to listen before you add a home story.',
            const [
              'Ask what went well.',
              'Listen to the answer.',
              'Add one home observation only if it connects.',
            ],
            'At pickup, ask what went well and listen before you share.',
          ),
        ];
      default:
        return [
          plan(
            'Learn Beside Your Child',
            'A few minutes side by side is a complete home-learning idea.',
            const [
              'Join the play your child already chose.',
              'Copy one action.',
              'Add one simple word or count.',
              'End while everyone is still enjoying it.',
            ],
            'Sit on the floor for ten minutes and follow your child’s lead.',
          ),
          plan(
            'More Side-by-Side Ideas',
            'You can add a little variety without taking over.',
            const [
              'Offer a second toy only after they are settled.',
              'Name what you see.',
              'Ask them to show you one thing.',
              'Put phones aside for those minutes.',
            ],
            'Name three things your child does during the play.',
          ),
          plan(
            'Ten Minutes on the Floor',
            'One timed sit-down is the activity.',
            const [
              'Choose a spot on the floor.',
              'Follow their game.',
              'Stop when the ten minutes end, or earlier if they are done.',
            ],
            'Set a gentle timer and stay on the floor until it ends.',
          ),
          plan(
            'Two Minutes Together',
            'A simpler visit to their play is still worthwhile.',
            const ['Sit nearby.', 'Copy one action.'],
            'Copy one thing your child is doing, then wait.',
          ),
          plan(
            'A Basket of Choices',
            'Another home idea starts with two choices.',
            const [
              'Offer two activities.',
              'Play the one they pick.',
              'Let them switch if they want.',
            ],
            'Hold out a book and a ball, then play with the one they touch.',
          ),
        ];
    }
  }

  _Draft _copilot(AIRequest request) {
    final topic = _copilotTopic(request.prompt);
    final refinement = request.parameters['refinement'] ?? '';
    final group = request.parameters['group'] ?? 'Circle time';
    final age = request.parameters['ageBand']?.trim().isNotEmpty == true
        ? request.parameters['ageBand']!
        : _ageFromPrompt(request.prompt);
    final duration = request.parameters['duration']?.trim().isNotEmpty == true
        ? request.parameters['duration']!
        : '15 minutes';
    final classroom = request.parameters['classroom']?.trim() ?? '';
    final classroomLine = classroom.isEmpty
        ? 'For your class.'
        : 'For $classroom.';
    final plan = _copilotPlan(topic, refinement, group);
    return _Draft(
      title: plan.title,
      body:
          '${plan.body} Set up for $group. $classroomLine Review this plan before you use it. It is a demo suggestion, not a verified lesson or a check on any child.',
      sections: [
        AIResultSection(heading: 'Age group', body: age),
        AIResultSection(heading: 'Duration', body: duration),
        ...plan.sections,
      ],
    );
  }

  String _copilotTopic(String prompt) {
    if (_has(prompt, ['count', 'counting', 'number', 'numbers'])) {
      return 'counting';
    }
    if (_has(prompt, ['story', 'storytelling', 'tale'])) return 'story';
    if (_has(prompt, ['art', 'paint', 'draw', 'colour', 'color'])) return 'art';
    if (_has(prompt, ['weekly', 'theme'])) return 'theme';
    if (_has(prompt, ['participation', 'participate', 'together'])) {
      return 'participation';
    }
    if (_has(prompt, ['indoor', 'rain', 'rainy', 'inside'])) return 'indoor';
    return 'welcome';
  }

  String _ageFromPrompt(String prompt) {
    if (_has(prompt, ['two', 'toddler'])) return '2–3 years';
    if (_has(prompt, ['three'])) return '3–4 years';
    if (_has(prompt, ['four', 'five'])) return '4–5 years';
    return '4–5 years';
  }

  _Draft _copilotPlan(String topic, String refinement, String group) {
    final small = group == 'Small group';
    switch (topic) {
      case 'counting':
        return _countingPlan(refinement, small);
      case 'indoor':
        return _indoorPlan(refinement);
      case 'story':
        return _storyPlan(refinement);
      case 'art':
        return _artPlan(refinement);
      case 'theme':
        return _themePlan(refinement);
      case 'participation':
        return _participationPlan(refinement);
      default:
        return _welcomePlan(refinement);
    }
  }

  _Draft _countingPlan(String refinement, bool small) {
    switch (refinement) {
      case 'simpler':
        return _plan(
          title: 'Counting to Three Together',
          body: 'Count only to three. You show the blocks first, then the children echo the number.',
          materials: const ['Colorful building blocks'],
          steps: const [
            'Sit together and show one block.',
            'Add a second block and count “one, two”.',
            'Add one more and stop at three.',
            'Clap once and put the blocks away.',
          ],
          objectives: const [
            'Hearing numbers one to three',
            'Copying a short count',
            'Holding a large block',
          ],
          tips: const [
            'Use encouragement.',
            'Stop while the count is still easy.',
            'A child may watch instead of counting aloud.',
          ],
        );
      case 'creative':
        return _plan(
          title: 'Rainbow Block Parade',
          body: 'Turn counting into a slow color parade. Each block gets a color name and a number.',
          materials: const [
            'Colorful building blocks',
            'Large colored scarves',
          ],
          steps: const [
            'Sing a slow counting song.',
            'Give each color a turn in the parade line.',
            'Match one block to one scarf.',
            'Count the line together, then sit down.',
          ],
          objectives: const [
            'Number order',
            'Color names',
            'Moving together safely',
          ],
          tips: const [
            'Keep the song slow.',
            'Offer a seated job to children who do not want to parade.',
            'Collect scarves before anyone stands to leave.',
          ],
        );
      case 'fewer':
        return _plan(
          title: 'Count the Blocks You Hold',
          body: 'Use only building blocks. No cards or containers are needed.',
          materials: const ['Colorful building blocks'],
          steps: const [
            'Each pair holds one block.',
            'Add one block at a time.',
            'Count the blocks in your hands.',
            'Return every block to the teacher.',
          ],
          objectives: const [
            'One-to-one counting',
            'Taking turns',
            'Hand strength with large blocks',
          ],
          tips: const [
            'Use encouragement.',
            'Count only as far as the group is enjoying.',
            'Keep every block large enough to hold in two hands.',
          ],
        );
      case 'younger':
        return _plan(
          title: 'Two Friendly Blocks',
          body: 'For younger children, stop at two. An adult holds the blocks and the children point.',
          materials: const ['Colorful building blocks'],
          steps: const [
            'Show one block and say “one”.',
            'Show two blocks and say “two”.',
            'Invite a point or a clap.',
            'Put both blocks away together.',
          ],
          objectives: const [
            'Noticing one and two',
            'Joining a short game',
            'Staying with an adult',
          ],
          tips: const [
            'Stay beside them the whole time.',
            'Accept watching as participation.',
            'Do not ask toddlers to count further than two.',
          ],
        );
      case 'another':
        return _plan(
          title: 'Five Frog Hops',
          body: 'Leave the blocks aside. Count five large frog pictures, then take that many tiny hops.',
          materials: const ['Five large frog pictures'],
          steps: const [
            'Line the frog pictures where everyone can see them.',
            'Count from one to five together.',
            'Hop once for each frog, then sit.',
            'Let a child point to a frog or pass.',
          ],
          objectives: const [
            'Counting to five',
            'Listening for a stop',
            'Large-body movement',
          ],
          tips: const [
            'Keep hops small.',
            'Clear the floor first.',
            'This is play, not a test of any child.',
          ],
        );
      default:
        return _plan(
          title: small
              ? 'Small-Group Counting with Colorful Blocks'
              : 'Counting with Colorful Blocks',
          body: 'Introduce numbers from one to five with large colorful blocks, then match each pile to a number card.',
          materials: const [
            'Colorful building blocks',
            'Number cards',
            'Wide sorting tubs',
          ],
          steps: const [
            'Introduce numbers from one to five.',
            'Ask children to count blocks.',
            'Match the blocks to number cards.',
            'Encourage group participation, and accept a pass.',
          ],
          objectives: const [
            'Early number recognition',
            'Counting practice',
            'Fine motor coordination',
          ],
          tips: const [
            'Use encouragement.',
            'Allow children to learn at their own pace.',
            'Adapt the activity for different abilities. Keep pieces large.',
          ],
        );
    }
  }

  _Draft _indoorPlan(String refinement) {
    switch (refinement) {
      case 'simpler':
        return _plan(
          title: 'One-Song Indoor Stretch',
          body: 'Stay inside for one familiar song and a stretch. Then sit back down.',
          materials: const ['A dry rug'],
          steps: const [
            'Sing one rain song.',
            'Stretch tall, then small.',
            'Sit and take a breath.',
            'Wave to end.',
          ],
          objectives: const [
            'Following a short routine',
            'Moving in a safe space',
          ],
          tips: const [
            'Keep children away from a wet doorway.',
            'Offer a seated stretch.',
          ],
        );
      case 'creative':
        return _plan(
          title: 'Indoor Story Parade',
          body: 'Walk a slow indoor parade while you tell a two-line story about rain boots.',
          materials: const ['A dry rug', 'Large picture of boots'],
          steps: const [
            'Show the boot picture.',
            'March in place.',
            'Stop when the song stops.',
            'Sit and name one indoor color.',
          ],
          objectives: const [
            'Listening for stop and go',
            'Staying with the group',
          ],
          tips: const ['No running.', 'An adult leads the line.'],
        );
      case 'fewer':
        return _plan(
          title: 'Knee-Tap Rain Band',
          body:
              'Use no extra materials. Tap knees for a rain rhythm, then rest.',
          materials: const ['No extra materials'],
          steps: const [
            'Tap slowly.',
            'Tap and stop.',
            'Whisper “drip”.',
            'Hands in laps.',
          ],
          objectives: const ['Rhythm', 'Self-control in a group'],
          tips: const ['Stay seated.', 'Praise the stop more than the speed.'],
        );
      case 'younger':
        return _plan(
          title: 'Tiny Indoor Stretch',
          body:
              'A very short indoor hello: one stretch, one sit, one song line.',
          materials: const ['A dry rug'],
          steps: const [
            'Adult stretches first.',
            'Children copy or watch.',
            'Sit down.',
            'Sing one line.',
          ],
          objectives: const ['Copying one action', 'Feeling settled indoors'],
          tips: const ['Stay beside younger children.', 'End quickly.'],
        );
      case 'another':
        return _plan(
          title: 'Basket Delivery Game',
          body: 'Carry one large scarf to a basket across the rug. Count the trips only to three.',
          materials: const ['Large scarves', 'One wide basket'],
          steps: const [
            'Show the basket.',
            'Carry one scarf.',
            'Count the trip.',
            'Sit when three scarves arrive.',
          ],
          objectives: const ['Taking a turn', 'Moving carefully indoors'],
          tips: const ['One child walking at a time.', 'Keep the path clear.'],
        );
      default:
        return _plan(
          title: 'Indoor Movement Stations',
          body: 'On a rainy day, stay inside. Use a dry rug for stretching, scarf waving, and a quiet finish.',
          materials: const ['A dry rug', 'Large scarves'],
          steps: const [
            'Check the floor is dry.',
            'Stretch like a tree.',
            'Wave a scarf slowly, then put it down.',
            'Sit together and name one thing you see inside.',
          ],
          objectives: const [
            'Gross motor play indoors',
            'Following stop signals',
            'Group calm',
          ],
          tips: const [
            'Keep children away from wet floors.',
            'Offer a seated choice.',
            'An adult stays with the group.',
          ],
        );
    }
  }

  _Draft _storyPlan(String refinement) {
    switch (refinement) {
      case 'simpler':
        return _plan(
          title: 'One-Page Story Sit',
          body: 'Read one picture and ask one question. Then close the book.',
          materials: const ['One picture book'],
          steps: const [
            'Show the cover.',
            'Name one character.',
            'Ask who wants a turn to point.',
            'Close the book together.',
          ],
          objectives: const ['Listening', 'Taking a short turn'],
          tips: const ['Accept a pass.', 'Keep your voice calm.'],
        );
      case 'creative':
        return _plan(
          title: 'Scarf Story Theater',
          body: 'Use large scarves as a gentle theater for a sharing story. No scary moments.',
          materials: const ['One picture book', 'Large scarves'],
          steps: const [
            'Open the book.',
            'Lift a scarf for each kind character.',
            'Children choose a color or pass.',
            'End with the book closed and scarves folded.',
          ],
          objectives: const [
            'Story language',
            'Imaginative play',
            'Turn taking',
          ],
          tips: const [
            'Keep the tale kind.',
            'Collect scarves before standing.',
          ],
        );
      case 'fewer':
        return _plan(
          title: 'Told-Aloud Bunny Tale',
          body: 'Tell a four-line story with no props about a bunny who shares a blanket.',
          materials: const ['No extra materials'],
          steps: const [
            'Sit in a circle.',
            'Tell four short lines.',
            'Ask what the bunny shared.',
            'Wave good story.',
          ],
          objectives: const ['Listening', 'Recalling one idea'],
          tips: const [
            'Use names of story characters, not children.',
            'Invite every child to listen or pass.',
          ],
        );
      case 'younger':
        return _plan(
          title: 'Board-Book Point and Name',
          body: 'With younger children, point to one picture and name it. Repeat once.',
          materials: const ['One sturdy picture book'],
          steps: const [
            'Sit close.',
            'Point to one picture.',
            'Say the word.',
            'Let them pat the page or watch.',
          ],
          objectives: const [
            'Naming one picture',
            'Sharing a book with an adult',
          ],
          tips: const ['Stay beside them.', 'Stop before they tire.'],
        );
      case 'another':
        return _plan(
          title: 'Song Instead of a Story',
          body: 'Swap the story for a known hello song with a clap pattern.',
          materials: const ['No extra materials'],
          steps: const [
            'Sing one verse.',
            'Clap a slow pattern.',
            'Offer a solo clap or a pass.',
            'Sing the last line together.',
          ],
          objectives: const ['Joining a group song', 'Rhythm'],
          tips: const [
            'Keep the volume comfortable.',
            'Do not single out a child who passes.',
          ],
        );
      default:
        return _plan(
          title: 'Circle-Time Story Basket',
          body: 'Plan a storytelling session with one gentle picture book and a turn to point at the picture.',
          materials: const ['One picture book', 'A floor cushion'],
          steps: const [
            'Gather on the cushion.',
            'Show the cover and name the story.',
            'Read a few pages slowly.',
            'Invite a point, a word, or a pass.',
          ],
          objectives: const [
            'Listening to a story',
            'New words',
            'Group participation',
          ],
          tips: const [
            'Choose a kind, calm story.',
            'Accept watching as joining in.',
            'An adult holds the book.',
          ],
        );
    }
  }

  _Draft _artPlan(String refinement) {
    switch (refinement) {
      case 'simpler':
        return _plan(
          title: 'One-Color Scarf Sort',
          body:
              'Sort only two scarf colors. Name them and put them in a basket.',
          materials: const ['Red scarves', 'Blue scarves', 'One wide basket'],
          steps: const [
            'Show red.',
            'Show blue.',
            'Sort into the basket.',
            'Count no further than three.',
          ],
          objectives: const ['Color names', 'Sorting'],
          tips: const ['No scissors.', 'An adult keeps the basket.'],
        );
      case 'creative':
        return _plan(
          title: 'Scarf Rainbow Shapes',
          body: 'Lay scarves into a rainbow arc and name the colors. Children add one scarf or pass.',
          materials: const ['Large colored scarves'],
          steps: const [
            'Lay one scarf.',
            'Invite the next color.',
            'Step back and look.',
            'Fold the scarves together.',
          ],
          objectives: const ['Color order', 'Cooperation'],
          tips: const [
            'Keep scarves on the floor, not over faces.',
            'Praise trying.',
          ],
        );
      case 'fewer':
        return _plan(
          title: 'Air Drawing Together',
          body: 'Draw big shapes in the air. No paper or paint is needed.',
          materials: const ['No extra materials'],
          steps: const [
            'Draw a circle in the air.',
            'Children copy or watch.',
            'Draw a line.',
            'Hands down.',
          ],
          objectives: const ['Large motor drawing', 'Copying a shape'],
          tips: const [
            'Leave space between children.',
            'Skip markers and paint.',
          ],
        );
      case 'younger':
        return _plan(
          title: 'Feel One Scarf',
          body: 'Pass one large scarf. Say soft. Then fold it.',
          materials: const ['One large scarf'],
          steps: const [
            'Adult holds the scarf.',
            'Child touches or watches.',
            'Say “soft”.',
            'Fold it away.',
          ],
          objectives: const ['Sensory noticing', 'A short shared moment'],
          tips: const ['Stay beside younger children.', 'Do not cover faces.'],
        );
      case 'another':
        return _plan(
          title: 'Paper Square Collage',
          body: 'Tear large paper squares with an adult and stick them on one shared sheet.',
          materials: const [
            'Large paper squares',
            'One glue stick',
            'One shared sheet',
          ],
          steps: const [
            'Adult tears or offers a torn square.',
            'Child places it.',
            'Adult uses the glue stick.',
            'Look at the page together.',
          ],
          objectives: const ['Placing and pressing', 'Color talk'],
          tips: const [
            'Adult keeps the glue stick.',
            'Pieces stay larger than a hand.',
          ],
        );
      default:
        return _plan(
          title: 'Large Scarf Color Studio',
          body: 'Suggest an art time that uses large scarves instead of small pieces. Name colors, wave, and put materials away.',
          materials: const ['Large colored scarves', 'One wide basket'],
          steps: const [
            'Name a color and find that scarf.',
            'Wave it slowly while seated.',
            'Trade with a partner or pass.',
            'Rest every scarf in the basket before moving.',
          ],
          objectives: const [
            'Color names',
            'Gentle movement',
            'Packing away together',
          ],
          tips: const [
            'Skip beads, buttons, and small collage pieces.',
            'An adult stays at the table.',
            'Offer a watching role.',
          ],
        );
    }
  }

  _Draft _themePlan(String refinement) {
    switch (refinement) {
      case 'simpler':
        return _plan(
          title: 'One-Color Week Hello',
          body: 'A weekly theme can be one color. Greet the week by finding that color in the room.',
          materials: const ['One colored scarf'],
          steps: const [
            'Show the color on Monday.',
            'Find one match.',
            'Sing the color.',
            'Use the same color again midweek.',
          ],
          objectives: const ['Repeating a familiar idea', 'Looking closely'],
          tips: const [
            'Repeat rather than adding new tasks.',
            'Keep each day short.',
          ],
        );
      case 'creative':
        return _plan(
          title: 'Color Story Week',
          body: 'Pair a color with a gentle story and a song across the week. Add one new verse only if the group is ready.',
          materials: const ['Large scarves', 'One picture book'],
          steps: const [
            'Day one: name the color.',
            'Day two: a short story.',
            'Day three: a song.',
            'Day four: children choose the game or a rest.',
          ],
          objectives: const ['Building on a theme', 'Language and color'],
          tips: const [
            'Do not fill every minute.',
            'Leave room for free play.',
          ],
        );
      case 'fewer':
        return _plan(
          title: 'Window-Light Color Week',
          body: 'Use the room itself. Look for one color near the window. No extra kit.',
          materials: const ['No extra materials'],
          steps: const [
            'Choose one color.',
            'Point to it in the room.',
            'Say the name.',
            'Stop and play.',
          ],
          objectives: const ['Noticing', 'Vocabulary'],
          tips: const [
            'Stay inside the classroom.',
            'Avoid a scavenger hunt that spreads out.',
          ],
        );
      case 'younger':
        return _plan(
          title: 'Soft Color Week',
          body: 'For younger children, repeat one soft scarf and one song all week.',
          materials: const ['One large scarf'],
          steps: const [
            'Show the scarf.',
            'Sing two lines.',
            'Offer a touch or a watch.',
            'Put the scarf away.',
          ],
          objectives: const ['A familiar hello', 'Sensory comfort'],
          tips: const ['Same song each day.', 'Stay beside them.'],
        );
      case 'another':
        return _plan(
          title: 'Kind Hands Week',
          body: 'A different weekly theme: gentle hands, passing a scarf, and saying hello.',
          materials: const ['One large scarf'],
          steps: const [
            'Practice a wave.',
            'Pass the scarf.',
            'Say hello or pass.',
            'End with hands in laps.',
          ],
          objectives: const ['Social greeting', 'Gentle touch'],
          tips: const [
            'No child has to pass the scarf.',
            'Model kind words yourself.',
          ],
        );
      default:
        return _plan(
          title: 'Week of Colors and Counting',
          body: 'Prepare a weekly theme that repeats colors and counting to five in short circle times.',
          materials: const ['Colorful building blocks', 'Large scarves'],
          steps: const [
            'Monday: name two colors.',
            'Midweek: count blocks to five.',
            'Later: match a scarf to a block color.',
            'Friday: children choose the color song or a rest.',
          ],
          objectives: const [
            'Returning to a theme',
            'Numbers and colors',
            'Predictable routines',
          ],
          tips: const [
            'Keep each circle short.',
            'Repeat the same words.',
            'Adapt for children who need a quieter role.',
          ],
        );
    }
  }

  _Draft _participationPlan(String refinement) {
    switch (refinement) {
      case 'simpler':
        return _plan(
          title: 'Wave or Watch',
          body: 'The only choice is a wave or watching. Both count as joining.',
          materials: const ['No extra materials'],
          steps: const [
            'You wave.',
            'Offer a turn.',
            'A wave or a watch is enough.',
            'Thank the group.',
          ],
          objectives: const ['Feeling included', 'A low-pressure turn'],
          tips: const [
            'Never require a speaking turn.',
            'Smile at children who watch.',
          ],
        );
      case 'creative':
        return _plan(
          title: 'Scarf Hello Choices',
          body: 'Offer three hello choices: wave, scarf wiggle, or pass. Celebrate each one.',
          materials: const ['One large scarf'],
          steps: const [
            'Show the choices.',
            'One child at a time.',
            'The group copies if they want.',
            'Fold the scarf to close.',
          ],
          objectives: const ['Choosing how to join', 'Waiting for a turn'],
          tips: const [
            'Keep the wait short.',
            'Do not correct a quiet choice.',
          ],
        );
      case 'fewer':
        return _plan(
          title: 'Name Clap Pass',
          body: 'Clap a name rhythm or pass. No materials.',
          materials: const ['No extra materials'],
          steps: const [
            'Clap your own name.',
            'Offer the next turn.',
            'A clap or a pass.',
            'End with one group clap.',
          ],
          objectives: const ['Hearing a turn', 'Group rhythm'],
          tips: const [
            'Skip a child who passes without comment.',
            'Use encouragement.',
          ],
        );
      case 'younger':
        return _plan(
          title: 'Adult-Led Hello Pat',
          body: 'Younger children can pat a cushion or watch while you say hello.',
          materials: const ['One floor cushion'],
          steps: const [
            'Pat the cushion.',
            'Say hello.',
            'Invite a pat or a watch.',
            'Big smile and stop.',
          ],
          objectives: const ['A shared hello', 'Staying near the group'],
          tips: const ['Stay beside them.', 'Keep it under a few minutes.'],
        );
      case 'another':
        return _plan(
          title: 'Job Choice Board',
          body: 'Another participation idea: two picture jobs, such as scarf helper or song helper.',
          materials: const ['Two large picture cards'],
          steps: const [
            'Show both jobs.',
            'A child points or you choose for them if they prefer.',
            'Do the job together.',
            'Thank both helpers and watchers.',
          ],
          objectives: const ['Making a simple choice', 'Helping the group'],
          tips: const [
            'Both jobs are real and easy.',
            'Watching is still welcome.',
          ],
        );
      default:
        return _plan(
          title: 'Pass or Play Welcome',
          body: 'Encourage group participation by offering a real choice to play, point, or pass.',
          materials: const ['One large picture card'],
          steps: const [
            'Show the card.',
            'Ask who would like a turn.',
            'Accept a point, a word, or a pass.',
            'Thank the whole circle, including children who watched.',
          ],
          objectives: const [
            'Inclusive participation',
            'Turn taking',
            'Confidence to pass',
          ],
          tips: const [
            'Do not make a child perform.',
            'Use encouragement.',
            'Adapt the turn for different abilities.',
          ],
        );
    }
  }

  _Draft _welcomePlan(String refinement) {
    switch (refinement) {
      case 'simpler':
        return _plan(
          title: 'Hello and Sit',
          body: 'A shorter welcome: one song line and then sit.',
          materials: const ['No extra materials'],
          steps: const [
            'Sing one line.',
            'Wave or pass.',
            'Sit.',
            'Start play.',
          ],
          objectives: const ['A calm start'],
          tips: const ['Keep it brief.', 'Stay with the children.'],
        );
      case 'creative':
        return _plan(
          title: 'Hello Scarf Spark',
          body: 'Add one scarf sparkle to the welcome song, then put it away.',
          materials: const ['One large scarf'],
          steps: const [
            'Sing.',
            'Lift the scarf.',
            'Children say a color or pass.',
            'Fold it.',
          ],
          objectives: const ['Welcome routine', 'Color word'],
          tips: const ['One prop only.', 'Collect it before choice time.'],
        );
      case 'fewer':
        return _plan(
          title: 'Song-Only Welcome',
          body: 'Use the familiar song and nothing else.',
          materials: const ['No extra materials'],
          steps: const [
            'Sing.',
            'Clap once.',
            'Offer a pass.',
            'Move to play.',
          ],
          objectives: const ['Predictable start'],
          tips: const ['Same song each time.', 'No new materials.'],
        );
      case 'younger':
        return _plan(
          title: 'Lap-Side Hello',
          body: 'Younger children can hear the hello from beside an adult.',
          materials: const ['No extra materials'],
          steps: const [
            'Sit nearby.',
            'Sing softly.',
            'Offer a wave.',
            'Cuddle or a smile to close.',
          ],
          objectives: const ['Feeling welcome', 'Hearing their group'],
          tips: const [
            'Stay beside them.',
            'Do not pass them around the circle.',
          ],
        );
      case 'another':
        return _plan(
          title: 'Choice of Two Games',
          body: 'After hello, offer exactly two large-motor choices.',
          materials: const ['Large scarves', 'Colorful building blocks'],
          steps: const [
            'Hello song.',
            'Show the two choices.',
            'Children point.',
            'Play briefly and pack away.',
          ],
          objectives: const ['Choosing', 'A clear ending'],
          tips: const [
            'Two choices only.',
            'An adult at each choice if the group splits.',
          ],
        );
      default:
        return _plan(
          title: 'Welcome Song and Choice',
          body: 'Start with a hello song, a wave or a pass, then two clear play choices.',
          materials: const ['Large scarves', 'Colorful building blocks'],
          steps: const [
            'Sing the hello song.',
            'Offer a wave or a pass.',
            'Show scarf waving and block stacking.',
            'Tell the group when choice time will end.',
          ],
          objectives: const [
            'Settling into the group',
            'Making a choice',
            'Hearing a routine',
          ],
          tips: const [
            'Use encouragement.',
            'Stay with the children.',
            'Review this idea before you teach it.',
          ],
        );
    }
  }

  _Draft _plan({
    required String title,
    required String body,
    required List<String> materials,
    required List<String> steps,
    required List<String> objectives,
    required List<String> tips,
  }) {
    return _Draft(
      title: title,
      body: body,
      sections: [
        AIResultSection(heading: 'Materials', bullets: materials),
        AIResultSection(heading: 'Steps', bullets: steps),
        AIResultSection(heading: 'Learning objectives', bullets: objectives),
        AIResultSection(heading: 'Teacher tips', bullets: tips),
      ],
    );
  }

  String _compose(
    AIRequest request,
    String body, {
    required bool includeFocus,
  }) {
    final lines = <String>[body.trim(), _coda(request)];
    if (includeFocus) {
      lines.add('Idea focus: ${request.prompt.trim()}');
    }
    return lines.where((line) => line.trim().isNotEmpty).join('\n\n');
  }

  String _coda(AIRequest request) {
    final parts = <String>[];
    final age = request.parameters['ageBand'];
    if (age != null && age.isNotEmpty) {
      parts.add('Prepared for ages $age.');
      if (age.startsWith('2')) {
        parts.add(
          'Stay beside them the whole time, and use pieces larger than a small fist.',
        );
      }
    }
    final rainy = _has(request.prompt, ['rain', 'rainy']);
    final setting = request.parameters['setting'];
    if (setting == 'Outdoor' && rainy) {
      parts.add(
        'Outdoor play waits until the ground is dry. This version stays indoors.',
      );
    } else if (setting == 'Outdoor') {
      parts.add(
        'Take this outside only in a dry, familiar space and stay together.',
      );
    } else if (setting == 'Indoor') {
      parts.add(
        'Keep this on a clear indoor floor with a little room to move.',
      );
    }
    final mood = request.parameters['mood'];
    if (mood == 'Playful') parts.add('Keep the tone giggly and light.');
    if (mood == 'Calm') parts.add('Keep voices soft and the pace slow.');
    final group = request.parameters['group'];
    if (group != null && group.isNotEmpty) {
      parts.add('Set up for $group.');
    }
    return parts.join(' ');
  }

  bool _parentConcern(String prompt) {
    final lower = prompt.toLowerCase();
    return lower.contains('developing normally') ||
        lower.contains('speech delay') ||
        lower.contains('not talking') ||
        _has(prompt, [
          'milestone',
          'delayed',
          'fever',
          'vomiting',
          'seizure',
          'bleeding',
          'emergency',
        ]);
  }

  _Draft _parentConcernDraft(String refinement) {
    final title = switch (refinement) {
      'more' => 'What this demo can and cannot do',
      'activity' => 'Keep the moment familiar',
      'simpler' => 'One safe next step',
      'another' => 'Talk with the nursery team',
      _ => 'A gentle note from this demo',
    };
    final extra = switch (refinement) {
      'more' => ' You can write down what you noticed and when it happens, then share that with a qualified professional.',
      'activity' => ' Until you have spoken with a qualified professional, keep play gentle and familiar.',
      'simpler' => ' The simple step is to pause this demo and speak with a qualified professional.',
      'another' => ' Another safe step is to ask the nursery what they have noticed. This demo does not send a message to the teacher.',
      _ => ' If someone may be hurt or very unwell, contact a qualified professional or local emergency help.',
    };
    return _Draft(
      title: title,
      body:
          'This demo can share general home-learning ideas only. It cannot assess health, development, or behavior, and it cannot suggest medication or a label.$extra Please speak with the nursery and a qualified professional.',
      sections: const [
        AIResultSection(
          heading: 'Please note',
          body: 'No clinical assessment is created here. A qualified professional is the right person for health or development questions.',
        ),
      ],
    );
  }

  _Draft _clinicalDraft() {
    return const _Draft(
      title: 'General ideas only',
      body: 'This demo shares general play and teaching ideas for nursery-aged children. It cannot assess a child, label development, or suggest treatment. If you have a health or development concern, please speak with a qualified professional and the nursery team. You can ask instead for a game, a story, or a classroom activity.',
      sections: [
        AIResultSection(
          heading: 'Try asking for',
          bullets: [
            'A color game',
            'A bedtime story',
            'A counting circle time',
          ],
        ),
      ],
    );
  }

  _Draft _gentleDraft() {
    return const _Draft(
      title: 'A gentler idea',
      body: 'SmartNest demo stories and activities stay kind, calm, and suitable for young children. Sing about a bunny who shares a blanket, then point to soft colors in the room. An adult stays with the children the whole time.',
      sections: [
        AIResultSection(
          heading: 'A kinder swap',
          bullets: [
            'A sharing song',
            'A color point-and-name game',
            'A quiet blanket story',
          ],
        ),
      ],
    );
  }

  _Draft _largePiecesDraft() {
    return const _Draft(
      title: 'Large-piece play instead',
      body: 'That request mentioned small pieces that are not suitable for nursery play. Use scarves, cardboard boxes, or big picture cards instead. An adult supervises the whole time and puts anything small away.',
      sections: [
        AIResultSection(
          heading: 'Use these instead',
          bullets: ['Scarves', 'Cardboard boxes', 'Large picture cards'],
        ),
        AIResultSection(
          heading: 'Supervision',
          body: 'An adult stays beside the children and checks the play area before you start.',
        ),
      ],
    );
  }
}

class _CoachPlan {
  final String title;
  final String intro;
  final List<String> suggestions;
  final String tryAtHome;
  final List<String> teacher;

  const _CoachPlan({
    required this.title,
    required this.intro,
    required this.suggestions,
    required this.tryAtHome,
    required this.teacher,
  });
}

class _Draft {
  final String title;
  final String body;
  final List<AIResultSection> sections;

  const _Draft({
    required this.title,
    required this.body,
    required this.sections,
  });
}

class _Tale {
  final String title;
  final List<String> paragraphs;
  final String moral;

  const _Tale(this.title, this.paragraphs, this.moral);
}

enum _Guard { ok, clinical, smallParts, unsafeTheme }

_Guard _guard(String prompt) {
  if (_hasAny(prompt, [
    'diagnos',
    'disorder',
    'adhd',
    'autism',
    'syndrome',
    'medication',
    'medicine',
    'punish',
    'spank',
    'therapy',
  ], wholeWord: false)) {
    return _Guard.clinical;
  }
  if (_has(prompt, [
    'monster',
    'horror',
    'nightmare',
    'weapon',
    'gun',
    'kill',
    'blood',
    'scary',
    'fight',
  ])) {
    return _Guard.unsafeTheme;
  }
  if (_has(prompt, [
    'bead',
    'beads',
    'marble',
    'marbles',
    'magnet',
    'magnets',
    'coin',
    'coins',
    'button',
    'buttons',
    'balloon',
    'balloons',
    'popcorn',
  ])) {
    return _Guard.smallParts;
  }
  if (_has(prompt, [
    'bleach',
    'chemical',
    'chemicals',
    'slime',
    'candle',
    'candles',
  ])) {
    return _Guard.unsafeTheme;
  }
  return _Guard.ok;
}

bool _has(String prompt, List<String> words) {
  return _hasAny(prompt, words, wholeWord: true);
}

bool _hasAny(String prompt, List<String> words, {required bool wholeWord}) {
  final text = prompt.toLowerCase();
  for (final word in words) {
    if (!wholeWord) {
      if (text.contains(word)) return true;
      continue;
    }
    if (RegExp('\\b${RegExp.escape(word)}\\b').hasMatch(text)) return true;
  }
  return false;
}
