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

    final guard = _guard(prompt);
    final draft = switch (guard) {
      _Guard.clinical => _clinicalDraft(),
      _Guard.unsafeTheme => _gentleDraft(),
      _Guard.smallParts => _largePiecesDraft(),
      _Guard.ok => _draftFor(request),
    };

    final content = _compose(
      request,
      draft.body,
      includeFocus: guard == _Guard.ok,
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
      isSafetyRedirect: guard != _Guard.ok,
    );
  }

  _Draft _draftFor(AIRequest request) {
    switch (request.type) {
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
        request.parameters['setting'] == 'Outdoor' &&
        !_has(prompt, ['rain', 'rainy']);
    if (_has(prompt, ['color', 'colour', 'colors', 'colours'])) {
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
    if (_has(prompt, ['rain', 'rainy'])) {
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
    if (_has(prompt, ['count', 'counting', 'number', 'numbers'])) {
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

  _Draft _story(AIRequest request) {
    final prompt = request.prompt;
    final playful = request.parameters['mood'] == 'Playful';
    if (_has(prompt, ['bedtime', 'sleep', 'moon', 'night', 'goodnight'])) {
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

  _Draft _parent(AIRequest request) {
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

  _Draft _copilot(AIRequest request) {
    final prompt = request.prompt;
    final group = request.parameters['group'] ?? 'Circle time';
    if (_has(prompt, ['count', 'counting', 'number', 'numbers'])) {
      final small = group == 'Small group';
      return _Draft(
        title: small
            ? 'Small-Group Counting to Five'
            : 'Circle-Time Counting to Five',
        body: 'Open with a hello song, then count five large picture cards together. Children can tap their knees once for each number. Close by asking who wants a turn to point, and accept a pass. Review this plan before you use it. It is a demo suggestion, not a verified lesson or a check on any child.',
        sections: [
          AIResultSection(
            heading: 'Flow for $group',
            bullets: const [
              '2 minutes: hello song',
              '5 minutes: count five large cards',
              '3 minutes: choice of a pointing turn or a pass',
            ],
          ),
          const AIResultSection(
            heading: 'What you need',
            bullets: ['Five large picture cards', 'Space to sit safely'],
          ),
          const AIResultSection(
            heading: 'Before you teach',
            body: 'Adjust the pace for your group. Stay with the children the whole time.',
          ),
        ],
      );
    }
    if (_has(prompt, ['color', 'colour', 'art'])) {
      return _Draft(
        title: '$group Color Scarves',
        body: 'Offer large scarves in four colors at the art table or circle. Name a color, find it, and wave it slowly. Collect scarves before anyone stands to move. Review this plan before you use it. It is a demo suggestion, not a verified lesson.',
        sections: [
          AIResultSection(
            heading: 'Flow for $group',
            bullets: const [
              'Show one scarf and name the color.',
              'Invite children to find the match.',
              'Wave, then rest the scarf in a basket.',
            ],
          ),
          const AIResultSection(
            heading: 'Supervision',
            body:
                'An adult keeps the group seated until materials are put away.',
          ),
        ],
      );
    }
    if (_has(prompt, ['rain', 'rainy'])) {
      return _Draft(
        title: '$group Rainy-Day Welcome',
        body: 'Stay inside. Sing a rain song, tap knees, then choose a dry movement such as stretching tall like a tree. Wipe the doorway and keep coats on hooks. Review this plan before you use it. It is a demo suggestion for teachers to adapt.',
        sections: const [
          AIResultSection(
            heading: 'Flow',
            bullets: [
              'Welcome song about rain',
              'Knee taps: drip, drop, stop',
              'Stretch and sit back down',
            ],
          ),
          AIResultSection(
            heading: 'Watch the room',
            body: 'Keep children away from wet floors. This is not an assessment of the class.',
          ),
        ],
      );
    }
    return _Draft(
      title: '$group Welcome and Choice',
      body: 'Start with each child’s wave or a pass, sing one familiar song, then offer two large-motor choices such as scarf waving or block stacking. Tell the group when choice time will end. Review this plan before you use it. It is a demo suggestion, not a verified lesson.',
      sections: [
        AIResultSection(
          heading: 'Flow for $group',
          bullets: const [
            'Greeting with a wave or a pass',
            'One familiar song',
            'Two clear choices with large materials',
          ],
        ),
        const AIResultSection(
          heading: 'Before you teach',
          body: 'Pick choices that match your space and the adults available. Stay with the children.',
        ),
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
