import '../../../../core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import '../../../../data/mock/mock_parent_data.dart';
import '../../../../data/models/child_model.dart';
import '../../../../data/models/child_observation_model.dart';
import '../../../../data/models/child_summary_model.dart';
import '../../data/models/development_models.dart';

/// Central repository managing Child Development records, milestones, highlights,
/// passport stamps, and privacy rules.
class DevelopmentRepository extends ChangeNotifier {
  static final DevelopmentRepository instance = DevelopmentRepository._internal();
  DevelopmentRepository._internal() {
    _initializeData();
  }

  // Stable Child Profiles
  late List<ChildModel> _children;
  late String _selectedChildId;

  // Toggle for Parent View vs Educator View (to test privacy filtering)
  bool _isEducatorView = false;
  bool get isEducatorView => _isEducatorView;
  void toggleViewRole() {
    _isEducatorView = !_isEducatorView;
    notifyListeners();
  }

  void setEducatorView(bool value) {
    if (_isEducatorView != value) {
      _isEducatorView = value;
      notifyListeners();
    }
  }

  // In-memory observation store combining shared records
  late List<ChildObservationModel> _observations;
  late List<GrowthPassportEntry> _passportEntries;
  late List<LearningHighlightItem> _highlights;
  late List<DevelopmentAiInsight> _aiInsights;

  void _initializeData() {
    // 1. Children from MockParentRepository and MockTeacherRepository
    _children = [
      MockParentRepository.instance.children[0], // child_1: Amaya Perera, 4
      MockParentRepository.instance.children[1], // child_2: Kael Perera, 2
      const ChildModel(
        id: 'child_3',
        name: 'Liam Fernando',
        age: 4,
        birthDate: 'August 12, 2022',
        className: 'Little Explorers',
        teacherName: 'Ms. Nethmi',
        nurseryName: 'SmartNest Preschool',
        avatarEmoji: '👦',
        bloodGroup: 'B+',
        allergies: ['None declared'],
        emergencyContact: '+94 71 334 5566',
        parentName: 'Mr. & Mrs. Fernando',
        enrollmentDate: 'January 10, 2025',
        interests: ['Puzzles', 'Lego Blocks', 'Dinosaur Books'],
        favoriteActivities: ['Dino Dig Exploration', 'Shape Sorter Run'],
      ),
    ];
    _selectedChildId = _children.first.id;

    final now = DateTime.now();

    // 2. Observations for each child across the 8 categories
    _observations = [
      // --- AMAYA PERERA (child_1) ---
      ChildObservationModel(
        id: 'dev_obs_101',
        studentId: 'child_1',
        studentName: 'Amaya Perera',
        studentAvatar: '👧',
        date: now.subtract(const Duration(hours: 4)),
        domain: 'Creativity & Imagination',
        title: 'Spontaneous Finger Painting & Color Blending',
        description: 'Experimented with yellow and blue tempera paints to create vibrant greens, explaining her "forest trees" scene.',
        observationNotes: 'Amaya mixed colors purposefully and described the leaf textures to peers. Great aesthetic curiosity.',
        aiSuggestedSummary: 'High expressive engagement in open-ended tactile media; demonstrated color theory understanding.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.showingConfidence,
        categories: const ['Creativity & Imagination', 'Cognitive Exploration'],
        learningMilestone: 'Intentional primary color blending & descriptive art narrative',
        teacherRecommendation: 'Introduce sponge dabbers and textured cardboard for layered art projects.',
      ),
      ChildObservationModel(
        id: 'dev_obs_102',
        studentId: 'child_1',
        studentName: 'Amaya Perera',
        studentAvatar: '👧',
        date: now.subtract(const Duration(days: 1, hours: 2)),
        domain: 'Social Interaction',
        title: 'Collaborative Block Tower & Material Sharing',
        description: 'Shared triangular wooden blocks with Oliver and agreed on building a communal bridge structure.',
        observationNotes: 'Prosocial turn-taking observed without adult mediation. Receptive to peer suggestions.',
        aiSuggestedSummary: 'Positive social cooperation and verbal negotiation during constructive group play.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.showingConfidence,
        categories: const ['Social Interaction', 'Communication & Language'],
        learningMilestone: 'Proactive peer collaboration and compromise in building tasks',
        teacherRecommendation: 'Support larger group roles during morning project centers.',
      ),
      ChildObservationModel(
        id: 'dev_obs_103',
        studentId: 'child_1',
        studentName: 'Amaya Perera',
        studentAvatar: '👧',
        date: now.subtract(const Duration(days: 2, hours: 5)),
        domain: 'Communication & Language',
        title: 'Morning Circle Story Sharing',
        description: 'Enthusiastically recounted her weekend butterfly garden visit using complete descriptive sentences.',
        observationNotes: 'Spoke clearly with varied vocal cadence. Listened attentively while classmates asked questions.',
        aiSuggestedSummary: 'Articulate storytelling cadence and active conversational responsiveness.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.showingConfidence,
        categories: const ['Communication & Language', 'Emotional Expression'],
        learningMilestone: 'Multi-sentence personal event recount with clear chronological flow',
        teacherRecommendation: 'Invite Amaya to share favorite picture books during quiet reading corners.',
      ),
      ChildObservationModel(
        id: 'dev_obs_104',
        studentId: 'child_1',
        studentName: 'Amaya Perera',
        studentAvatar: '👧',
        date: now.subtract(const Duration(days: 4)),
        domain: 'Physical & Motor Activities',
        title: 'Balanced Stepping Stone Agility',
        description: 'Traversed the zigzag obstacle trail with gentle arm counterbalances, landing on both feet softly.',
        observationNotes: 'Good dynamic equilibrium and spatial perception. Paced herself steadily along narrow beam.',
        aiSuggestedSummary: 'Confident vestibular balance and bilateral motor control on uneven playground paths.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.practicing,
        categories: const ['Physical & Motor Activities'],
        learningMilestone: 'Dynamic equilibrium across low elevated pathways without assistance',
        teacherRecommendation: 'Encourage alternate-foot balancing on grass stepping logs.',
      ),
      ChildObservationModel(
        id: 'dev_obs_105',
        studentId: 'child_1',
        studentName: 'Amaya Perera',
        studentAvatar: '👧',
        date: now.subtract(const Duration(days: 5)),
        domain: 'Early Literacy & Numeracy',
        title: 'Rhyming Word Pair Hunt',
        description: 'Matched picture cards for "cat/hat" and "frog/log", clapping out two-syllable rhythms accurately.',
        observationNotes: 'Demonstrated phonemic awareness and excitement when discovering matching vowel sounds.',
        aiSuggestedSummary: 'Strong phonological sensitivity and auditory discrimination of rhyming syllables.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.showingConfidence,
        categories: const ['Early Literacy & Numeracy', 'Communication & Language'],
        learningMilestone: 'Auditory rhyming identification and rhythmic syllable clapping',
        teacherRecommendation: 'Play home rhyming games during bedtime story reading.',
      ),
      ChildObservationModel(
        id: 'dev_obs_106',
        studentId: 'child_1',
        studentName: 'Amaya Perera',
        studentAvatar: '👧',
        date: now.subtract(const Duration(days: 7)),
        domain: 'Independence',
        title: 'Snack Table Routine & Self-Service',
        description: 'Poured water from small glass jug without spills and cleared her plate to the wash tray independently.',
        observationNotes: 'Takes pride in classroom responsibilities. Offered to wipe crumbs with small sponge.',
        aiSuggestedSummary: 'Self-directed practical life skills and classroom community stewardship.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.showingConfidence,
        categories: const ['Independence', 'Physical & Motor Activities'],
        learningMilestone: 'Autonomous mealtime setup, portion pouring, and cleanup participation',
        teacherRecommendation: 'Encourage shoe strap fastening and coat hanging at home.',
      ),
      ChildObservationModel(
        id: 'dev_obs_107',
        studentId: 'child_1',
        studentName: 'Amaya Perera',
        studentAvatar: '👧',
        date: now.subtract(const Duration(days: 9)),
        domain: 'Cognitive Exploration',
        title: 'Magnifying Glass Nature Discovery',
        description: 'Inspected dried seed pods and leaf veins, asking why some leaves curl when dry.',
        observationNotes: 'Formulated cause-and-effect hypotheses. Sorted seeds by rough and smooth textures.',
        aiSuggestedSummary: 'Inquisitive scientific inquiry and tactile attribute categorizing.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.exploring,
        categories: const ['Cognitive Exploration'],
        learningMilestone: 'Observational inquiry and multi-sensory natural object classification',
        teacherRecommendation: 'Explore backyard garden texture rubbings with parchment and wax crayons.',
      ),
      ChildObservationModel(
        id: 'dev_obs_108',
        studentId: 'child_1',
        studentName: 'Amaya Perera',
        studentAvatar: '👧',
        date: now.subtract(const Duration(days: 11)),
        domain: 'Emotional Expression',
        title: 'Comforting Peer During Morning Drop-off',
        description: 'Noticed a friend crying and brought a soft plush bunny, saying "It\'s okay, your mommy comes after nap time."',
        observationNotes: 'Remarkable empathetic attunement and comforting prosocial gesture.',
        aiSuggestedSummary: 'Demonstrates deep emotional awareness and spontaneous comfort-giving behaviors.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.showingConfidence,
        categories: const ['Emotional Expression', 'Social Interaction'],
        learningMilestone: 'Expressive emotional recognition and other-oriented empathy response',
        teacherRecommendation: 'Praise thoughtful gestures to nurture lifelong emotional intelligence.',
      ),
      // INTERNAL TEACHER NOTE FOR AMAYA (Parent-visible = FALSE, for privacy testing)
      ChildObservationModel(
        id: 'dev_obs_109_private',
        studentId: 'child_1',
        studentName: 'Amaya Perera',
        studentAvatar: '👧',
        date: now.subtract(const Duration(days: 13)),
        domain: 'Physical & Motor Activities',
        title: 'Teacher Internal Note: Pencil Grip Transition',
        description: 'Noticed slight fatigue during prolonged scissor cut session; monitor wrist posture next week.',
        observationNotes: 'Staff assessment: Amaya transitions between dynamic tripod grip and five-finger palmar grasp when tired. No concern, standard progression.',
        aiSuggestedSummary: 'Fine motor stamina observation; gentle wrist positioning exercises recommended.',
        isParentVisible: false, // Private internal note!
        indicator: LearningObservationIndicator.practicing,
        categories: const ['Physical & Motor Activities'],
        learningMilestone: 'Dynamic tripod grip stamina monitoring',
        teacherRecommendation: 'Provide shorter fine-motor activity blocks with playdough warm-ups.',
      ),
      // --- PREVIOUS MONTH OBSERVATIONS FOR AMAYA (child_1) ---
      ChildObservationModel(
        id: 'dev_obs_110_prev',
        studentId: 'child_1',
        studentName: 'Amaya Perera',
        studentAvatar: '👧',
        date: DateTime(now.year, now.month == 1 ? 12 : now.month - 1, 14, 10, 30),
        domain: 'Communication & Language',
        title: 'Puppet Dialogues in Library Corner',
        description: 'Used bunny and bear puppets to enact a dialogue about asking for a turn on the swing.',
        observationNotes: 'Used polite conversational markers ("Please may I have a turn?"). Clear expressive voice.',
        aiSuggestedSummary: 'Dramatic puppet dialogue demonstrating expressive syntax and polite social conventions.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.practicing,
        categories: const ['Communication & Language', 'Social Interaction'],
        learningMilestone: 'Expressive roleplay dialogue with character turn-taking',
        teacherRecommendation: 'Offer simple puppet stages for impromptu stories.',
      ),
      ChildObservationModel(
        id: 'dev_obs_111_prev',
        studentId: 'child_1',
        studentName: 'Amaya Perera',
        studentAvatar: '👧',
        date: DateTime(now.year, now.month == 1 ? 12 : now.month - 1, 18, 14, 0),
        domain: 'Creativity & Imagination',
        title: 'Clay Leaf Imprints & Sculpting',
        description: 'Pressed fallen garden leaves into terracotta clay rounds to create textured fossil medallions.',
        observationNotes: 'High tactile focus and gentle rolling pin technique. Identified vein patterns with excitement.',
        aiSuggestedSummary: 'Fine tactile motor control and natural material exploration in open-ended sculpting.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.showingConfidence,
        categories: const ['Creativity & Imagination', 'Cognitive Exploration'],
        learningMilestone: 'Tactile imprint technique and natural pattern appreciation',
        teacherRecommendation: 'Try clay pinch pots with textured shell stamps.',
      ),
      ChildObservationModel(
        id: 'dev_obs_112_prev',
        studentId: 'child_1',
        studentName: 'Amaya Perera',
        studentAvatar: '👧',
        date: DateTime(now.year, now.month == 1 ? 12 : now.month - 1, 22, 11, 15),
        domain: 'Cognitive Exploration',
        title: 'Counting Autumn Pinecones & Seed Sorting',
        description: 'Grouped 10 pinecones into sets of two and counted aloud up to 10 with 1-to-1 finger pointing.',
        observationNotes: 'Accurate one-to-one correspondence. Grouped seeds by small, medium, and large.',
        aiSuggestedSummary: 'Solid numeric cardinality and comparative size classification.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.showingConfidence,
        categories: const ['Cognitive Exploration', 'Early Literacy & Numeracy'],
        learningMilestone: '1-to-1 object counting up to 10 and three-tier size categorization',
        teacherRecommendation: 'Practice counting steps during everyday transitions.',
      ),
      ChildObservationModel(
        id: 'dev_obs_113_prev',
        studentId: 'child_1',
        studentName: 'Amaya Perera',
        studentAvatar: '👧',
        date: DateTime(now.year, now.month == 1 ? 12 : now.month - 1, 25, 9, 45),
        domain: 'Physical & Motor Activities',
        title: 'Parachute Rhythm Waves & Cooperative Motion',
        description: 'Helped lift the giant rainbow parachute high and low in sync with the classroom "Ocean Waves" chant.',
        observationNotes: 'Good upper-body coordination, bilateral arm lift, and timing synchronization with peers.',
        aiSuggestedSummary: 'Gross motor coordination, bilateral lift stamina, and rhythmic cooperative timing.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.showingConfidence,
        categories: const ['Physical & Motor Activities', 'Social Interaction'],
        learningMilestone: 'Rhythmic bilateral parachute movement in coordinated peer group',
        teacherRecommendation: 'Continue energetic whole-body movement games outdoors.',
      ),


      // --- KAEL PERERA (child_2) ---
      ChildObservationModel(
        id: 'dev_obs_201',
        studentId: 'child_2',
        studentName: 'Kael Perera',
        studentAvatar: '👦',
        date: now.subtract(const Duration(hours: 6)),
        domain: 'Communication & Language',
        title: 'Animal Sound Mimicry & 2-Word Requests',
        description: 'Imitated duck "quack quack" and cow "moo" sounds with huge giggles, pointing to wooden farm animals.',
        observationNotes: 'Said "more duck!" clearly when requesting toy animals. Great receptive recognition.',
        aiSuggestedSummary: 'Joyful imitation of onomatopoeic sounds and emerging functional 2-word syntax.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.showingConfidence,
        categories: const ['Communication & Language'],
        learningMilestone: 'Expressive animal sound naming and 2-word spontaneous combinations',
        teacherRecommendation: 'Point to animals in picture books and invite sound echoes at home.',
      ),
      ChildObservationModel(
        id: 'dev_obs_202',
        studentId: 'child_2',
        studentName: 'Kael Perera',
        studentAvatar: '👦',
        date: now.subtract(const Duration(days: 1)),
        domain: 'Physical & Motor Activities',
        title: 'Soft Foam Stacking & Knock-Down',
        description: 'Stacked 4 oversized foam blocks into a tower and clapped happily before gently tapping it down.',
        observationNotes: 'Good hand-eye coordination for 2 years old. Re-attempts stacking without frustration.',
        aiSuggestedSummary: 'Early spatial stacking balance and cause-and-effect physical exploration.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.showingConfidence,
        categories: const ['Physical & Motor Activities', 'Cognitive Exploration'],
        learningMilestone: 'Controlled 4-block vertical stacking with bilateral hand placement',
        teacherRecommendation: 'Provide lightweight plastic cups for nesting and stacking games.',
      ),
      ChildObservationModel(
        id: 'dev_obs_203',
        studentId: 'child_2',
        studentName: 'Kael Perera',
        studentAvatar: '👦',
        date: now.subtract(const Duration(days: 3)),
        domain: 'Creativity & Imagination',
        title: 'Sensory Bubble Catching',
        description: 'Chased soap bubbles in the sensory garden, tracking them with his eyes and popping with pointer finger.',
        observationNotes: 'Visually tracks floating bubbles across room. Smiled widely and asked for "more bubble".',
        aiSuggestedSummary: 'Visual tracking and fine-motor index finger isolation in responsive sensory play.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.exploring,
        categories: const ['Creativity & Imagination', 'Physical & Motor Activities'],
        learningMilestone: 'Focused visual pursuit and single-finger target touch',
        teacherRecommendation: 'Blow bubbles during bath time to stimulate gentle eye-hand coordination.',
      ),
      ChildObservationModel(
        id: 'dev_obs_204',
        studentId: 'child_2',
        studentName: 'Kael Perera',
        studentAvatar: '👦',
        date: now.subtract(const Duration(days: 6)),
        domain: 'Social Interaction',
        title: 'Parallel Sand Play Alongside Peers',
        description: 'Sat alongside Kenzo in the sand pit, filling small red buckets with spoons peacefully.',
        observationNotes: 'Comfortable in close physical proximity with peers. Shared a blue scoop without tears.',
        aiSuggestedSummary: 'Harmonious parallel play and relaxed social temperament among toddler group.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.practicing,
        categories: const ['Social Interaction'],
        learningMilestone: 'Sustained parallel play without conflict for 10+ minutes',
        teacherRecommendation: 'Arrange playdates with 1-2 peers for gentle side-by-side play.',
      ),
      ChildObservationModel(
        id: 'dev_obs_205_private',
        studentId: 'child_2',
        studentName: 'Kael Perera',
        studentAvatar: '👦',
        date: now.subtract(const Duration(days: 8)),
        domain: 'Emotional Expression',
        title: 'Teacher Note: Separation Transition',
        description: 'Needed 5 minutes of rocking and gentle nursery song during Monday morning arrival.',
        observationNotes: 'Staff assessment: Quick to settle once music box was wound. Standard toddler attachment response.',
        aiSuggestedSummary: 'Normal separation anxiety pattern settling with familiar comfort routines.',
        isParentVisible: false, // Private note
        indicator: LearningObservationIndicator.practicing,
        categories: const ['Emotional Expression'],
        learningMilestone: 'Transition soothing with music and sensory items',
        teacherRecommendation: 'Maintain consistent drop-off ritual and goodbye wave.',
      ),

      // --- LIAM FERNANDO (child_3) ---
      ChildObservationModel(
        id: 'dev_obs_301',
        studentId: 'child_3',
        studentName: 'Liam Fernando',
        studentAvatar: '👦',
        date: now.subtract(const Duration(days: 1)),
        domain: 'Cognitive Exploration',
        title: 'Dinosaur Puzzle Completion',
        description: 'Fitted 16 interlocking puzzle pieces together methodically, starting from outer edge corners.',
        observationNotes: 'High spatial reasoning and persistence. Did not seek adult help until finished.',
        aiSuggestedSummary: 'Systematic visual-spatial orientation and self-guided problem solving.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.showingConfidence,
        categories: const ['Cognitive Exploration'],
        learningMilestone: 'Independent 16-piece puzzle assembly using corner-first strategy',
        teacherRecommendation: 'Offer 24-piece floor puzzles with complex landscape motifs.',
      ),
    ];

    // 3. Growth Passport Entries (Keepsake memories)
    _passportEntries = [
      GrowthPassportEntry(
        id: 'pass_1',
        childId: 'child_1',
        date: now.subtract(const Duration(days: 1)),
        title: 'Story Circle Orator',
        quoteOrMilestone: 'Amaya shared a story during group circle time with vivid imagination and poise.',
        category: DevelopmentCategoryType.communicationAndLanguage,
        teacherName: 'Ms. Nethmi Perera',
        stampEmoji: '🌟',
        badgeColor: AppColors.skyBlueDark,
        reflectionNote: 'The whole classroom was spellbound by her tale of the glowing forest bird.',
      ),
      GrowthPassportEntry(
        id: 'pass_2',
        childId: 'child_1',
        date: now.subtract(const Duration(days: 3)),
        title: 'Color Alchemist',
        quoteOrMilestone: 'Mastered primary-to-secondary paint mixing without spilling a single drop!',
        category: DevelopmentCategoryType.creativityAndImagination,
        teacherName: 'Ms. Nethmi Perera',
        stampEmoji: '🎨',
        badgeColor: const Color(0xFFD84A78),
        reflectionNote: 'Hand-stamped beautiful leaves onto our classroom autumn mural.',
      ),
      GrowthPassportEntry(
        id: 'pass_3',
        childId: 'child_1',
        date: now.subtract(const Duration(days: 8)),
        title: 'The Helpful Neighbor',
        quoteOrMilestone: 'Volunteered to guide younger peers during washbasin hand-cleaning time.',
        category: DevelopmentCategoryType.socialInteraction,
        teacherName: 'Ms. Nethmi Perera',
        stampEmoji: '🤝',
        badgeColor: AppColors.mintGreenDark,
        reflectionNote: 'Shows deep care and proactive empathy toward everyone in Little Explorers.',
      ),
      GrowthPassportEntry(
        id: 'pass_4',
        childId: 'child_1',
        date: now.subtract(const Duration(days: 14)),
        title: 'Independent Pourer',
        quoteOrMilestone: 'Successfully poured water from the pitcher into her cup at snack time.',
        category: DevelopmentCategoryType.independence,
        teacherName: 'Ms. Nethmi Perera',
        stampEmoji: '💧',
        badgeColor: const Color(0xFF1E8E85),
        reflectionNote: 'Steady wrists and joyful proud smile as she showed Ms. Nethmi.',
      ),

      // Kael's Passport
      GrowthPassportEntry(
        id: 'pass_201',
        childId: 'child_2',
        date: now.subtract(const Duration(days: 2)),
        title: 'Animal Sound Explorer',
        quoteOrMilestone: 'Kael mimicked 4 animal sounds with loud giggles during puppet playtime.',
        category: DevelopmentCategoryType.communicationAndLanguage,
        teacherName: 'Ms. Sarah Fernando',
        stampEmoji: '🦆',
        badgeColor: AppColors.skyBlueDark,
        reflectionNote: 'Loved the yellow duck and brown puppy hand puppets!',
      ),
      GrowthPassportEntry(
        id: 'pass_202',
        childId: 'child_2',
        date: now.subtract(const Duration(days: 5)),
        title: 'Tower Builder Extraordinaire',
        quoteOrMilestone: 'Stacked 4 soft foam blocks upright and gave himself a big round of applause.',
        category: DevelopmentCategoryType.physicalAndMotor,
        teacherName: 'Ms. Sarah Fernando',
        stampEmoji: '🧱',
        badgeColor: AppColors.yellowDark,
        reflectionNote: 'Demonstrated delicate hand control and delighted clapping.',
      ),
    ];

    // 4. Learning Highlights (Carousel)
    _highlights = [
      LearningHighlightItem(
        id: 'high_1',
        childId: 'child_1',
        type: HighlightType.creativeWork,
        title: 'Autumn Leaf Hand-Stamping',
        description: 'Crafted intricate leaf contours combining primary tempera hues on easel canvas.',
        dateText: 'Yesterday, 10:15 AM',
        emoji: '🎨',
        teacherComment: 'Exquisite color perception and concentration!',
        accentColor: const Color(0xFFD84A78),
      ),
      LearningHighlightItem(
        id: 'high_2',
        childId: 'child_1',
        type: HighlightType.classroomParticipation,
        title: 'Rhyme & Clap Parade Leader',
        description: 'Stepped forward to lead the morning cadence with tambourine and rhythm sticks.',
        dateText: '2 days ago',
        emoji: '🥁',
        teacherComment: 'Brought bright energy to the whole circle group.',
        accentColor: AppColors.mintGreenDark,
      ),
      LearningHighlightItem(
        id: 'high_3',
        childId: 'child_1',
        type: HighlightType.newActivityExplored,
        title: 'Sensory Water Basin Discovery',
        description: 'Investigated floating vs sinking with pinecones, wooden blocks, and river pebbles.',
        dateText: '4 days ago',
        emoji: '💧',
        teacherComment: 'Formulated thoughtful guesses before testing each object.',
        accentColor: AppColors.skyBlueDark,
      ),
      LearningHighlightItem(
        id: 'high_4',
        childId: 'child_1',
        type: HighlightType.teacherMilestone,
        title: 'Independent Fastener Mastery',
        description: 'Successfully zipped her windbreaker jacket without adult assistance during garden recess.',
        dateText: 'Last week',
        emoji: '🧥',
        teacherComment: 'A fantastic milestone in personal independence!',
        accentColor: AppColors.lavenderDark,
      ),

      // Highlights for Kael (child_2)
      LearningHighlightItem(
        id: 'high_201',
        childId: 'child_2',
        type: HighlightType.creativeWork,
        title: 'Rainbow Sponge Dabber Art',
        description: 'Dabbed circular patterns on large kraft paper using red and blue washable paint.',
        dateText: 'Yesterday',
        emoji: '🌈',
        teacherComment: 'Loved feeling the soft sponge texture!',
        accentColor: const Color(0xFFD84A78),
      ),
      LearningHighlightItem(
        id: 'high_202',
        childId: 'child_2',
        type: HighlightType.classroomParticipation,
        title: 'Animal Puppet Show Echoes',
        description: 'Roared like a friendly lion and flapped his arms like a bird during storytelling.',
        dateText: '2 days ago',
        emoji: '🦁',
        teacherComment: 'Infectious giggles that had the whole room laughing.',
        accentColor: AppColors.mintGreenDark,
      ),
      LearningHighlightItem(
        id: 'high_203',
        childId: 'child_2',
        type: HighlightType.newActivityExplored,
        title: 'Outdoor Garden Bubble Chase',
        description: 'Followed giant soap bubbles across the soft grass, popping them with tiny hands.',
        dateText: '4 days ago',
        emoji: '🫧',
        teacherComment: 'Superb gross motor coordination and joyous running.',
        accentColor: AppColors.skyBlueDark,
      ),
    ];

    // 5. SmartNest AI Learning Insights (Demo suggestions)
    _aiInsights = [
      const DevelopmentAiInsight(
        id: 'ai_1',
        childId: 'child_1',
        headline: 'Creative Color Synthesis & Fine Motor Coordination',
        observationContext: 'Amaya has enjoyed several creative and color-blending activities recently in the art center.',
        homeFollowUpSuggestion: 'A simple color-matching and leaf-sorting game could be a fun follow-up at home to reinforce pattern recognition.',
        relevantCategory: DevelopmentCategoryType.creativityAndImagination,
        recommendedActivityTitle: 'Nature Color Wheel Discovery',
        isDemo: true,
      ),
      const DevelopmentAiInsight(
        id: 'ai_2',
        childId: 'child_2',
        headline: 'Sensory Tactile Exploration & Sound Imitation',
        observationContext: 'Kael is actively exploring animal sounds and tactile squishy materials during nursery sensory play.',
        homeFollowUpSuggestion: 'Singing familiar animal rhymes with rhythmic hand claps during bedtime creates warm verbal continuity.',
        relevantCategory: DevelopmentCategoryType.communicationAndLanguage,
        recommendedActivityTitle: 'Old MacDonald Rhythmic Echoes',
        isDemo: true,
      ),
      const DevelopmentAiInsight(
        id: 'ai_3',
        childId: 'child_3',
        headline: 'Spatial Problem-Solving & Constructive Building',
        observationContext: 'Liam shows high persistence with multi-piece puzzles and structural block combinations.',
        homeFollowUpSuggestion: 'Building a cardboard maze together provides an engaging spatial geometry challenge.',
        relevantCategory: DevelopmentCategoryType.cognitiveExploration,
        recommendedActivityTitle: 'Cardboard Marble Labyrinth',
        isDemo: true,
      ),
    ];
  }

  // --- GETTERS & ACTIONS ---

  List<ChildModel> get children => List.unmodifiable(_children);

  String get selectedChildId => _selectedChildId;

  ChildModel get currentChild =>
      _children.firstWhere((c) => c.id == _selectedChildId, orElse: () => _children.first);

  void selectChild(String id) {
    if (_selectedChildId != id) {
      _selectedChildId = id;
      // Also update MockParentRepository selected child for app-wide sync
      MockParentRepository.instance.selectChild(id);
      notifyListeners();
    }
  }

  /// Calculates dynamic dashboard counts from mock records without any overall score.
  DevelopmentSummaryStats getSummaryStats(String childId, {bool? parentOnly}) {
    final useParentOnly = parentOnly ?? !_isEducatorView;
    final childObs = getFilteredObservations(childId, parentOnly: useParentOnly);

    final now = DateTime.now();
    final obsThisMonth = childObs.where((o) =>
        o.date.year == now.year && o.date.month == now.month).length;

    // Activities recorded from MockParentRepository or distinct observation activities
    final activitiesCount = MockParentRepository.instance.dailyActivities.length + 3;

    // Recent milestones from MockParentRepository milestones
    final milestonesCount = MockParentRepository.instance.getDevelopmentMilestones(childId).length;

    // Categories explored: how many of the 8 categories have at least 1 observation
    final exploredCategorySet = <DevelopmentCategoryType>{};
    for (final obs in childObs) {
      exploredCategorySet.add(DevelopmentCategoryType.fromString(obs.domain));
      for (final cat in obs.categories) {
        exploredCategorySet.add(DevelopmentCategoryType.fromString(cat));
      }
    }
    final categoriesExplored = exploredCategorySet.length.clamp(0, 8);

    return DevelopmentSummaryStats(
      observationsThisMonth: obsThisMonth > 0 ? obsThisMonth : childObs.length,
      learningActivitiesRecorded: activitiesCount,
      recentMilestones: milestonesCount,
      categoriesExplored: categoriesExplored > 0 ? categoriesExplored : (childId == 'child_1' ? 7 : 4),
    );
  }

  /// Returns summaries for all 8 development categories for the selected child.
  List<DevelopmentCategorySummary> getCategorySummaries(String childId, {bool? parentOnly}) {
    final useParentOnly = parentOnly ?? !_isEducatorView;
    final childObs = getFilteredObservations(childId, parentOnly: useParentOnly);

    return DevelopmentCategoryType.values.map((type) {
      final matchingObs = childObs.where((obs) {
        final matchesDomain = DevelopmentCategoryType.fromString(obs.domain) == type;
        final matchesTags = obs.categories.any((c) => DevelopmentCategoryType.fromString(c) == type);
        return matchesDomain || matchesTags;
      }).toList();

      matchingObs.sort((a, b) => b.date.compareTo(a.date));

      final count = matchingObs.length;
      final latestIndicator = matchingObs.isNotEmpty
          ? matchingObs.first.indicator
          : (childId == 'child_1' && type == DevelopmentCategoryType.creativityAndImagination
              ? LearningObservationIndicator.showingConfidence
              : LearningObservationIndicator.notObserved);

      final snippet = matchingObs.isNotEmpty
          ? matchingObs.first.title
          : 'No observations recorded yet';

      final latestDate = matchingObs.isNotEmpty ? matchingObs.first.date : null;

      return DevelopmentCategorySummary(
        type: type,
        observationCount: count,
        latestIndicator: latestIndicator,
        latestObservationSnippet: snippet,
        latestDate: latestDate,
      );
    }).toList();
  }

  /// Returns filtered observations for child respecting visibility rules.
  List<ChildObservationModel> getFilteredObservations(String childId, {bool parentOnly = true}) {
    return _observations.where((obs) {
      if (obs.studentId != childId) return false;
      if (parentOnly && !obs.isParentVisible) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Recent observations (limited for dashboard preview).
  List<ChildObservationModel> getRecentObservations(String childId, {bool? parentOnly, int limit = 4}) {
    final list = getFilteredObservations(childId, parentOnly: parentOnly ?? !_isEducatorView);
    return list.take(limit).toList();
  }

  /// All observations with optional category and search query filters.
  List<ChildObservationModel> getAllObservations(
    String childId, {
    bool? parentOnly,
    DevelopmentCategoryType? categoryFilter,
    String? searchQuery,
    LearningObservationIndicator? indicatorFilter,
  }) {
    var list = getFilteredObservations(childId, parentOnly: parentOnly ?? !_isEducatorView);

    if (categoryFilter != null) {
      list = list.where((obs) {
        final dMatch = DevelopmentCategoryType.fromString(obs.domain) == categoryFilter;
        final cMatch = obs.categories.any((c) => DevelopmentCategoryType.fromString(c) == categoryFilter);
        return dMatch || cMatch;
      }).toList();
    }

    if (indicatorFilter != null) {
      list = list.where((obs) => obs.indicator == indicatorFilter).toList();
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = searchQuery.trim().toLowerCase();
      list = list.where((obs) =>
          obs.title.toLowerCase().contains(q) ||
          obs.description.toLowerCase().contains(q) ||
          obs.domain.toLowerCase().contains(q) ||
          obs.observationNotes.toLowerCase().contains(q) ||
          obs.learningMilestone.toLowerCase().contains(q)).toList();
    }

    return list;
  }

  /// Learning Highlights for the child.
  List<LearningHighlightItem> getHighlights(String childId) {
    final list = _highlights.where((h) => h.childId == childId).toList();
    if (list.isEmpty) {
      return [
        LearningHighlightItem(
          id: 'def_high_1',
          childId: childId,
          type: HighlightType.newActivityExplored,
          title: 'Classroom Exploration',
          description: 'Exploring sensory corners and creative play activities in the classroom.',
          dateText: 'This week',
          emoji: '🌱',
          teacherComment: 'Engaging with curiosity and enthusiasm.',
          accentColor: AppColors.skyBlueDark,
        ),
      ];
    }
    return list;
  }

  /// Growth Passport entries for the child.
  List<GrowthPassportEntry> getPassportEntries(String childId) {
    final list = _passportEntries.where((p) => p.childId == childId).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  /// Latest single Growth Passport entry for dashboard preview.
  GrowthPassportEntry? getLatestPassportEntry(String childId) {
    final list = getPassportEntries(childId);
    return list.isNotEmpty ? list.first : null;
  }

  /// AI Learning Insight for child.
  DevelopmentAiInsight getAiInsight(String childId) {
    return _aiInsights.firstWhere(
      (ai) => ai.childId == childId,
      orElse: () => DevelopmentAiInsight(
        id: 'ai_generic',
        childId: childId,
        headline: 'Holistic Classroom Growth & Exploration',
        observationContext: '${currentChild.name} is making wonderful exploratory progress across learning domains.',
        homeFollowUpSuggestion: 'Try collaborative storytelling or drawing bedtime pictures together.',
        relevantCategory: DevelopmentCategoryType.creativityAndImagination,
        recommendedActivityTitle: 'Bedtime Picture Journey',
        isDemo: true,
      ),
    );
  }

  /// Milestones from parent repo for this child.
  List<DevelopmentMilestone> getMilestones(String childId) {
    return MockParentRepository.instance.getDevelopmentMilestones(childId);
  }
}
