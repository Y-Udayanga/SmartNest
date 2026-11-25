import '../../../../core/theme/app_colors.dart';
import '../../../../core/config/dashboard_data_policy.dart';

import 'package:flutter/material.dart';

import '../../../../data/mock/mock_parent_data.dart';
import '../../../../data/models/child_model.dart';
import '../../../../data/models/child_observation_model.dart';
import '../../../../data/models/child_summary_model.dart';
import '../../data/models/development_models.dart';
import 'development_monthly_report_repository.dart';
import 'development_recommendation_repository.dart';
import 'growth_passport_repository.dart';
import 'scoped_development_repository.dart';

/// Central repository managing Child Development records, milestones, highlights,
/// passport stamps, and privacy rules.
class DevelopmentRepository extends ChangeNotifier {
  static final DevelopmentRepository instance = DevelopmentRepository.create(
    startEmpty: !DashboardDataPolicy.useFixtures,
  );

  /// Creates an isolated instance of [DevelopmentRepository] (useful for tests and live scopes).
  DevelopmentRepository.create({bool startEmpty = false}) {
    if (startEmpty) {
      _isLiveMode = true;
      _children = [];
      _selectedChildId = '';
      _observations = [];
      _passportEntries = [];
      _highlights = [];
      _aiInsights = [];
      _classroomActivities = {};
      _homeSuggestions = {};
      _teacherFeedbacks = {};
    } else {
      _initializeData();
    }
  }

  // Live Mode & Async Loading State
  bool _isLiveMode = false;
  bool get isLiveMode => _isLiveMode;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _hasPermissionError = false;
  bool get hasPermissionError => _hasPermissionError;

  ScopedDevelopmentRepository? _scopedRepo;
  GrowthPassportRepository? _passportRepo;
  DevelopmentMonthlyReportRepository? _reportRepo;
  DevelopmentRecommendationRepository? _recommendationRepo;
  DevelopmentIdentityProvider? _identityProvider;

  ScopedDevelopmentRepository? get scopedRepo => _scopedRepo;
  GrowthPassportRepository? get passportRepo => _passportRepo;
  DevelopmentMonthlyReportRepository? get reportRepo => _reportRepo;
  DevelopmentRecommendationRepository? get recommendationRepo =>
      _recommendationRepo;

  // Stable Child Profiles
  late List<ChildModel> _children;
  late String _selectedChildId;

  // Toggle for Parent View vs Educator View (to test privacy filtering)
  bool _isEducatorView = false;
  bool get isEducatorView => _isEducatorView;
  void toggleViewRole() {
    if (_isLiveMode) return;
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
  late Map<DevelopmentCategoryType, List<CategoryActivityExample>>
  _classroomActivities;
  late Map<DevelopmentCategoryType, List<CategoryHomeSuggestion>>
  _homeSuggestions;
  late Map<DevelopmentCategoryType, CategoryTeacherFeedback> _teacherFeedbacks;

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
        date: DateTime(now.year, now.month, now.day, 10, 30),
        domain: 'Creativity & Imagination',
        title: 'Spontaneous Finger Painting & Color Blending',
        description: 'Experimented with yellow and blue tempera paints to create vibrant greens, explaining her "forest trees" scene.',
        observationNotes: 'Amaya mixed colors purposefully and described the leaf textures to peers. Great aesthetic curiosity.',
        aiSuggestedSummary: 'High expressive engagement in open-ended tactile media; demonstrated color theory understanding.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.showingConfidence,
        categories: const ['Creativity & Imagination', 'Cognitive Exploration'],
        learningMilestone:
            'Intentional primary color blending & descriptive art narrative',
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
        learningMilestone:
            'Proactive peer collaboration and compromise in building tasks',
        teacherRecommendation:
            'Support larger group roles during morning project centers.',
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
        teacherRecommendation:
            'Encourage alternate-foot balancing on grass stepping logs.',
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
        categories: const [
          'Early Literacy & Numeracy',
          'Communication & Language',
        ],
        learningMilestone:
            'Auditory rhyming identification and rhythmic syllable clapping',
        teacherRecommendation:
            'Play home rhyming games during bedtime story reading.',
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
        teacherRecommendation:
            'Encourage shoe strap fastening and coat hanging at home.',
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
        date: DateTime(
          now.year,
          now.month == 1 ? 12 : now.month - 1,
          14,
          10,
          30,
        ),
        domain: 'Communication & Language',
        title: 'Puppet Dialogues in Library Corner',
        description: 'Used bunny and bear puppets to enact a dialogue about asking for a turn on the swing.',
        observationNotes: 'Used polite conversational markers ("Please may I have a turn?"). Clear expressive voice.',
        aiSuggestedSummary: 'Dramatic puppet dialogue demonstrating expressive syntax and polite social conventions.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.practicing,
        categories: const ['Communication & Language', 'Social Interaction'],
        learningMilestone:
            'Expressive roleplay dialogue with character turn-taking',
        teacherRecommendation:
            'Offer simple puppet stages for impromptu stories.',
      ),
      ChildObservationModel(
        id: 'dev_obs_111_prev',
        studentId: 'child_1',
        studentName: 'Amaya Perera',
        studentAvatar: '👧',
        date: DateTime(
          now.year,
          now.month == 1 ? 12 : now.month - 1,
          18,
          14,
          0,
        ),
        domain: 'Creativity & Imagination',
        title: 'Clay Leaf Imprints & Sculpting',
        description: 'Pressed fallen garden leaves into terracotta clay rounds to create textured fossil medallions.',
        observationNotes: 'High tactile focus and gentle rolling pin technique. Identified vein patterns with excitement.',
        aiSuggestedSummary: 'Fine tactile motor control and natural material exploration in open-ended sculpting.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.showingConfidence,
        categories: const ['Creativity & Imagination', 'Cognitive Exploration'],
        learningMilestone:
            'Tactile imprint technique and natural pattern appreciation',
        teacherRecommendation:
            'Try clay pinch pots with textured shell stamps.',
      ),
      ChildObservationModel(
        id: 'dev_obs_112_prev',
        studentId: 'child_1',
        studentName: 'Amaya Perera',
        studentAvatar: '👧',
        date: DateTime(
          now.year,
          now.month == 1 ? 12 : now.month - 1,
          22,
          11,
          15,
        ),
        domain: 'Cognitive Exploration',
        title: 'Counting Autumn Pinecones & Seed Sorting',
        description: 'Grouped 10 pinecones into sets of two and counted aloud up to 10 with 1-to-1 finger pointing.',
        observationNotes: 'Accurate one-to-one correspondence. Grouped seeds by small, medium, and large.',
        aiSuggestedSummary:
            'Solid numeric cardinality and comparative size classification.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.showingConfidence,
        categories: const [
          'Cognitive Exploration',
          'Early Literacy & Numeracy',
        ],
        learningMilestone: '1-to-1 object counting up to 10 and three-tier size categorization',
        teacherRecommendation:
            'Practice counting steps during everyday transitions.',
      ),
      ChildObservationModel(
        id: 'dev_obs_113_prev',
        studentId: 'child_1',
        studentName: 'Amaya Perera',
        studentAvatar: '👧',
        date: DateTime(
          now.year,
          now.month == 1 ? 12 : now.month - 1,
          25,
          9,
          45,
        ),
        domain: 'Physical & Motor Activities',
        title: 'Parachute Rhythm Waves & Cooperative Motion',
        description: 'Helped lift the giant rainbow parachute high and low in sync with the classroom "Ocean Waves" chant.',
        observationNotes: 'Good upper-body coordination, bilateral arm lift, and timing synchronization with peers.',
        aiSuggestedSummary: 'Gross motor coordination, bilateral lift stamina, and rhythmic cooperative timing.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.showingConfidence,
        categories: const ['Physical & Motor Activities', 'Social Interaction'],
        learningMilestone:
            'Rhythmic bilateral parachute movement in coordinated peer group',
        teacherRecommendation:
            'Continue energetic whole-body movement games outdoors.',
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
        categories: const [
          'Physical & Motor Activities',
          'Cognitive Exploration',
        ],
        learningMilestone: 'Controlled 4-block vertical stacking with bilateral hand placement',
        teacherRecommendation:
            'Provide lightweight plastic cups for nesting and stacking games.',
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
        categories: const [
          'Creativity & Imagination',
          'Physical & Motor Activities',
        ],
        learningMilestone:
            'Focused visual pursuit and single-finger target touch',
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
        learningMilestone:
            'Sustained parallel play without conflict for 10+ minutes',
        teacherRecommendation:
            'Arrange playdates with 1-2 peers for gentle side-by-side play.',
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
        teacherRecommendation:
            'Maintain consistent drop-off ritual and goodbye wave.',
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
        learningMilestone:
            'Independent 16-piece puzzle assembly using corner-first strategy',
        teacherRecommendation:
            'Offer 24-piece floor puzzles with complex landscape motifs.',
      ),
    ];

    // 4. Classroom Activity Examples (per early learning category)
    _classroomActivities = {
      DevelopmentCategoryType.communicationAndLanguage: const [
        CategoryActivityExample(
          id: 'act_comm_1',
          title: 'Story Circle & Puppet Dialogues',
          emoji: '📚',
          duration: '30 mins',
          description: 'Interactive storytelling with character puppets, predictive questions, and group recall.',
          materials: [
            'Plush story puppets',
            'Illustrated picture book',
            'Circle mat',
          ],
          learningFocus: [
            'Expressive vocabulary',
            'Conversational turn-taking',
            'Story sequencing',
          ],
          category: DevelopmentCategoryType.communicationAndLanguage,
          teacherNote: 'Children loved voicing the character puppets and answering open-ended story questions.',
        ),
        CategoryActivityExample(
          id: 'act_comm_2',
          title: 'Picture Description & Mystery Bag',
          emoji: '🔍',
          duration: '25 mins',
          description: 'Exploring sensory objects hidden in a velvet pouch and describing their tactile attributes aloud.',
          materials: [
            'Velvet mystery bag',
            'Textured geometric shapes',
            'Descriptive cue cards',
          ],
          learningFocus: [
            'Sensory adjective use',
            'Auditory listening',
            'Descriptive clarity',
          ],
          category: DevelopmentCategoryType.communicationAndLanguage,
          teacherNote: 'Prompted rich multi-word phrases such as "bumpy and cold" or "soft like a cloud".',
        ),
        CategoryActivityExample(
          id: 'act_comm_3',
          title: 'Echo Songs & Call-and-Response',
          emoji: '🎵',
          duration: '20 mins',
          description: 'Rhythmic chanting with hand claps and rhyming phrases to build phonological cadence.',
          materials: ['Rhythm egg shakers', 'Chant rhyme cards'],
          learningFocus: [
            'Phonemic awareness',
            'Rhythmic repetition',
            'Auditory imitation',
          ],
          category: DevelopmentCategoryType.communicationAndLanguage,
          teacherNote: 'Reinforced natural syllables and speech cadence through joyful melodic echoes.',
        ),
      ],
      DevelopmentCategoryType.socialInteraction: const [
        CategoryActivityExample(
          id: 'act_soc_1',
          title: 'Cooperative Block Castle Architecture',
          emoji: '🏰',
          duration: '35 mins',
          description: 'Small groups collaborate to plan and construct a large wooden castle with shared block arches.',
          materials: [
            'Hardwood block set',
            'Mini wooden vehicles',
            'Teamwork planning mat',
          ],
          learningFocus: [
            'Peer collaboration',
            'Material sharing',
            'Verbal negotiation',
          ],
          category: DevelopmentCategoryType.socialInteraction,
          teacherNote: 'Encouraged problem-solving when towers wobbled, fostering calm peer teamwork.',
        ),
        CategoryActivityExample(
          id: 'act_soc_2',
          title: 'Parachute Ball Wave Play',
          emoji: '🌈',
          duration: '25 mins',
          description: 'Working together in a giant circle to keep lightweight rainbow foam balls dancing on the parachute.',
          materials: ['Multi-color parachute', 'Soft foam balls'],
          learningFocus: [
            'Group synchronization',
            'Social responsiveness',
            'Cooperative enjoyment',
          ],
          category: DevelopmentCategoryType.socialInteraction,
          teacherNote: 'High collective giggles and wonderful rhythm synchronization across the whole class.',
        ),
        CategoryActivityExample(
          id: 'act_soc_3',
          title: 'Friendship Tea Party & Sharing Mat',
          emoji: '🤝',
          duration: '20 mins',
          description: 'Taking turns pouring pretend tea, offering snack plates to neighbors, and polite greetings.',
          materials: [
            'Pastel wooden tea set',
            'Felt snacks',
            'Woven picnic cloth',
          ],
          learningFocus: [
            'Prosocial courtesy',
            'Sharing reciprocity',
            'Peer empathy',
          ],
          category: DevelopmentCategoryType.socialInteraction,
          teacherNote: 'Great opportunity for practicing polite requests and joyful hospitality among friends.',
        ),
      ],
      DevelopmentCategoryType.emotionalExpression: const [
        CategoryActivityExample(
          id: 'act_emot_1',
          title: 'Feelings Puppet Theater & Emotion Cards',
          emoji: '🎭',
          duration: '25 mins',
          description: 'Using handheld expression cards (happy, sad, calm, surprised) to identify how story characters feel.',
          materials: [
            'Emotion mirror boards',
            'Felt emotion faces',
            'Character scenarios',
          ],
          learningFocus: [
            'Emotion labeling',
            'Empathetic attunement',
            'Self-awareness',
          ],
          category: DevelopmentCategoryType.emotionalExpression,
          teacherNote: 'Children readily connected facial cues with personal feelings and comforted puppets.',
        ),
        CategoryActivityExample(
          id: 'act_emot_2',
          title: 'Calm Down Corner & Glitter Sensory Bottles',
          emoji: '🧘',
          duration: '20 mins',
          description: 'Mindful relaxation with swirling slow-fall sensory glitter bottles and calming breathing plushies.',
          materials: [
            'Sensory swirl bottles',
            'Weighted plush sloth',
            'Soft chime timer',
          ],
          learningFocus: [
            'Self-regulation',
            'Calming strategies',
            'Emotional recovery',
          ],
          category: DevelopmentCategoryType.emotionalExpression,
          teacherNote: 'Provides a safe, nurturing retreat whenever big emotions or fatigue arise.',
        ),
        CategoryActivityExample(
          id: 'act_emot_3',
          title: 'Mood Dance with Silk Scarves',
          emoji: '💃',
          duration: '25 mins',
          description: 'Moving lightly with colorful silk scarves to slow, upbeat, and gentle instrumental music.',
          materials: ['Rainbow silk scarves', 'Instrumental tempo tracks'],
          learningFocus: [
            'Expressive somatic movement',
            'Mood awareness',
            'Creative release',
          ],
          category: DevelopmentCategoryType.emotionalExpression,
          teacherNote: 'Allowed free physical expression of joy and peaceful relaxation.',
        ),
      ],
      DevelopmentCategoryType.physicalAndMotor: const [
        CategoryActivityExample(
          id: 'act_phys_1',
          title: 'Zigzag Stepping Stone Obstacle Trail',
          emoji: '🏃',
          duration: '30 mins',
          description: 'Traversing textured balance river stones, low curved beams, and soft landing pads.',
          materials: [
            'Tactile non-slip balance stones',
            'Mini foam balance beam',
          ],
          learningFocus: [
            'Dynamic equilibrium',
            'Bilateral coordination',
            'Vestibular balance',
          ],
          category: DevelopmentCategoryType.physicalAndMotor,
          teacherNote: 'Children showed great body awareness and celebrated soft two-foot landings.',
        ),
        CategoryActivityExample(
          id: 'act_phys_2',
          title: 'Tweezer Bead & Pom-Pom Sorting',
          emoji: '🤏',
          duration: '20 mins',
          description: 'Using wooden pincer tongs to grasp fluffy pom-poms and deposit them into color-matched test tubes.',
          materials: [
            'Wooden toddler tongs',
            'Color pom-poms',
            'Wooden sorting stand',
          ],
          learningFocus: [
            'Pincer grasp strength',
            'Hand-eye coordination',
            'Finger isolation',
          ],
          category: DevelopmentCategoryType.physicalAndMotor,
          teacherNote: 'Builds finger endurance and precision necessary for pencil control and tool use.',
        ),
        CategoryActivityExample(
          id: 'act_phys_3',
          title: 'Soft Ball Roll & Target Toss',
          emoji: '⚽',
          duration: '25 mins',
          description: 'Two-handed chest passes, gentle bowling into foam pins, and underhand target beanbag tosses.',
          materials: [
            'Lightweight squishy foam balls',
            'Numbered cloth target cones',
          ],
          learningFocus: [
            'Visual-motor tracking',
            'Bilateral arm throw',
            'Spatial depth estimation',
          ],
          category: DevelopmentCategoryType.physicalAndMotor,
          teacherNote:
              'Encouraged coordination and joyful gross motor confidence.',
        ),
      ],
      DevelopmentCategoryType.cognitiveExploration: const [
        CategoryActivityExample(
          id: 'act_cog_1',
          title: 'Shape Matching & Pattern Grid Discovery',
          emoji: '🧩',
          duration: '25 mins',
          description: 'Matching geometric wooden tiles to pattern cards and creating repeating AB and AABB sequences.',
          materials: ['Wooden pattern blocks', 'Laminated design cards'],
          learningFocus: [
            'Pattern recognition',
            'Spatial reasoning',
            'Visual discrimination',
          ],
          category: DevelopmentCategoryType.cognitiveExploration,
          teacherNote: 'Children discovered how two triangles combine to form a diamond or square.',
        ),
        CategoryActivityExample(
          id: 'act_cog_2',
          title: 'Water Sink or Float Prediction Lab',
          emoji: '💧',
          duration: '30 mins',
          description: 'Testing leaves, pebbles, corks, and coins in a transparent water basin after making predictions.',
          materials: [
            'Clear water basin',
            'Assorted test objects',
            'Yes/No floating chart',
          ],
          learningFocus: [
            'Scientific prediction',
            'Cause-and-effect inquiry',
            'Material density curiosity',
          ],
          category: DevelopmentCategoryType.cognitiveExploration,
          teacherNote: 'Sparked deep curiosity when heavy-looking wood floats while tiny coins sink.',
        ),
        CategoryActivityExample(
          id: 'act_cog_3',
          title: 'Magnifying Lens Nature Textures',
          emoji: '🔍',
          duration: '25 mins',
          description: 'Inspecting tree bark, dried leaves, feather quills, and seed pods under child-safe magnifying glasses.',
          materials: [
            'Child-safe magnifying glasses',
            'Natural specimen trays',
            'Texture rubbing papers',
          ],
          learningFocus: [
            'Observational inquiry',
            'Detail inspection',
            'Classification by attribute',
          ],
          category: DevelopmentCategoryType.cognitiveExploration,
          teacherNote: 'Children formulated questions about why veins on leaves branch like tree limbs.',
        ),
      ],
      DevelopmentCategoryType.creativityAndImagination: const [
        CategoryActivityExample(
          id: 'act_creat_1',
          title: 'Finger Painting & Texture Discovery',
          emoji: '🎨',
          duration: '35 mins',
          description: 'Hands-on exploration of washable non-toxic tempera paints on textured butcher paper rolls.',
          materials: [
            'Tempera paint jars',
            'Textured sea sponges',
            'Kraft paper rolls',
            'Smocks',
          ],
          learningFocus: [
            'Tactile exploration',
            'Color blending',
            'Freeform artistic expression',
          ],
          category: DevelopmentCategoryType.creativityAndImagination,
          teacherNote: 'Allowed children to discover color mixing through spontaneous tactile play.',
        ),
        CategoryActivityExample(
          id: 'act_creat_2',
          title: 'Playdough Sculpting & Animal Impressing',
          emoji: '🐘',
          duration: '30 mins',
          description: 'Rolling, pinching, and sculpting scented organic playdough with wooden stamps and cutters.',
          materials: [
            'Homemade chamomile playdough',
            'Wooden animal stamps',
            'Mini rolling pins',
          ],
          learningFocus: [
            '3D form creation',
            'Hand strength',
            'Imaginative pretend design',
          ],
          category: DevelopmentCategoryType.creativityAndImagination,
          teacherNote: 'Children narrated stories about the miniature animals they molded from clay.',
        ),
        CategoryActivityExample(
          id: 'act_creat_3',
          title: 'Costume Pretend Grocery Market',
          emoji: '🛒',
          duration: '30 mins',
          description: 'Dramatic roleplay with aprons, woven shopping baskets, fabric veggies, and toy checkout scales.',
          materials: [
            'Felt fruits and veggies',
            'Wooden register',
            'Cloth tote bags',
          ],
          learningFocus: [
            'Dramatic pretend play',
            'Social role modeling',
            'Imaginative dialogue',
          ],
          category: DevelopmentCategoryType.creativityAndImagination,
          teacherNote: 'Wonderful open-ended pretend exchanges between shoppers and shopkeepers.',
        ),
      ],
      DevelopmentCategoryType.independence: const [
        CategoryActivityExample(
          id: 'act_indep_1',
          title: 'Snack Table Self-Service & Pouring',
          emoji: '🥛',
          duration: '20 mins',
          description: 'Children pour their own water from mini glass pitchers and use tongs to choose fruit slices.',
          materials: [
            'Child-sized glass pitchers',
            'Wooden tongs',
            'Wash cloth sponges',
          ],
          learningFocus: [
            'Self-help autonomy',
            'Fine motor pouring control',
            'Practical life habits',
          ],
          category: DevelopmentCategoryType.independence,
          teacherNote: 'Children feel great pride when successfully serving themselves and wiping spills.',
        ),
        CategoryActivityExample(
          id: 'act_indep_2',
          title: 'Shoe Strap & Button Dressing Station',
          emoji: '👟',
          duration: '15 mins',
          description: 'Practicing large wooden buttons, velcro straps, and snap fasteners on dressing practice frames.',
          materials: [
            'Wooden dressing frames',
            'Velcro practice shoes',
            'Large button smocks',
          ],
          learningFocus: [
            'Self-dressing mastery',
            'Task persistence',
            'Bilateral finger precision',
          ],
          category: DevelopmentCategoryType.independence,
          teacherNote: 'Fosters confidence when children can fasten their own coats for outdoor time.',
        ),
        CategoryActivityExample(
          id: 'act_indep_3',
          title: 'Classroom Tool Cleanup Challenge',
          emoji: '🧹',
          duration: '15 mins',
          description: 'Sorting art brushes, returning wooden blocks to labeled silhouette shelves, and dusting mats.',
          materials: ['Picture-labeled bins', 'Mini wooden brooms', 'Dustpans'],
          learningFocus: [
            'Community responsibility',
            'Categorization',
            'Order and care of environment',
          ],
          category: DevelopmentCategoryType.independence,
          teacherNote: 'Children happily sing the tidy-up tune and take ownership of our shared room.',
        ),
      ],
      DevelopmentCategoryType.earlyLiteracyAndNumeracy: const [
        CategoryActivityExample(
          id: 'act_lit_1',
          title: 'Sandpaper Letter Tracing & Phonics',
          emoji: '🔤',
          duration: '25 mins',
          description: 'Tracing sandpaper letter cards with index fingers while saying phonetic sound echoes.',
          materials: [
            'Sandpaper letter cards',
            'Fine quartz sand trays',
            'Letter sound object figurines',
          ],
          learningFocus: [
            'Multi-sensory letter recognition',
            'Phonemic sound association',
            'Pre-writing motion',
          ],
          category: DevelopmentCategoryType.earlyLiteracyAndNumeracy,
          teacherNote: 'Tactile friction of sandpaper reinforces muscle memory for letter curves and strokes.',
        ),
        CategoryActivityExample(
          id: 'act_lit_2',
          title: 'Counting Pegs & Wooden Abacus',
          emoji: '🔢',
          duration: '20 mins',
          description: 'Placing numbered pegs into wooden count boards and sliding abacus beads from left to right.',
          materials: ['Numbered pegboards 1-10', 'Rainbow wooden abacus'],
          learningFocus: [
            'One-to-one correspondence',
            'Number cardinality',
            'Early quantity comparison',
          ],
          category: DevelopmentCategoryType.earlyLiteracyAndNumeracy,
          teacherNote: 'Helps bridge physical quantities with written numeral symbols playfully.',
        ),
        CategoryActivityExample(
          id: 'act_lit_3',
          title: 'Rhyming Picture Hunt & Syllable Claps',
          emoji: '📖',
          duration: '25 mins',
          description: 'Finding pairs of rhyming cards (sun/run, frog/log) and clapping out syllable counts with sticks.',
          materials: ['Rhyme picture cards', 'Wooden rhythm sticks'],
          learningFocus: [
            'Phonological sensitivity',
            'Syllable segmentation',
            'Auditory discrimination',
          ],
          category: DevelopmentCategoryType.earlyLiteracyAndNumeracy,
          teacherNote: 'Children celebrated each matching rhyming pair with loud rhythm claps.',
        ),
      ],
    };

    // 5. Home Learning Suggestions (2-3 per category)
    _homeSuggestions = {
      DevelopmentCategoryType.communicationAndLanguage: const [
        CategoryHomeSuggestion(
          id: 'home_comm_1',
          title: 'Bedtime Picture Book Retelling',
          emoji: '📖',
          duration: '15 mins',
          materials: 'Favorite illustrated picture book',
          instructions: 'Pause on a vibrant page and ask open-ended questions like "What do you think the rabbit will do next?" Let your child invent their own delightful ending.',
          category: DevelopmentCategoryType.communicationAndLanguage,
        ),
        CategoryHomeSuggestion(
          id: 'home_comm_2',
          title: 'I Spy Sound & Color Hunt',
          emoji: '🔍',
          duration: '10 mins',
          materials: 'Everyday living room objects',
          instructions: 'Say "I spy with my little eye something blue that starts with the sound /b/!" Take turns guessing and celebrating creative descriptions.',
          category: DevelopmentCategoryType.communicationAndLanguage,
        ),
        CategoryHomeSuggestion(
          id: 'home_comm_3',
          title: 'Family Photo Album Story',
          emoji: '📸',
          duration: '15 mins',
          materials: 'Family photo album or phone gallery',
          instructions: 'Look back at photos from a weekend walk or holiday. Ask your child to narrate who was there, what they ate, and what made them laugh the hardest.',
          category: DevelopmentCategoryType.communicationAndLanguage,
        ),
      ],
      DevelopmentCategoryType.socialInteraction: const [
        CategoryHomeSuggestion(
          id: 'home_soc_1',
          title: 'My Turn, Your Turn Ball Roll',
          emoji: '⚽',
          duration: '15 mins',
          materials: 'Soft plush ball or rolled clean socks',
          instructions: 'Sit on the carpet 4 feet apart and gently roll the ball back and forth, saying "My turn... your turn!" Builds natural conversational rhythm and turn-taking.',
          category: DevelopmentCategoryType.socialInteraction,
        ),
        CategoryHomeSuggestion(
          id: 'home_soc_2',
          title: 'Teddy Bear Tea Party & Picnic',
          emoji: '🧸',
          duration: '20 mins',
          materials: '2 stuffed animals, small cups, crackers',
          instructions: 'Host an imaginary tea party. Ask your child to make sure both teddy guests receive equal fruit slices and practice saying "Here you go, Teddy!"',
          category: DevelopmentCategoryType.socialInteraction,
        ),
        CategoryHomeSuggestion(
          id: 'home_soc_3',
          title: 'Living Room Blanket Fort Teamwork',
          emoji: '⛺',
          duration: '25 mins',
          materials: 'Couch cushions, lightweight sheet, clothes pegs',
          instructions: 'Collaborate on a cozy reading cave! Ask your child where to clip the sheet and work together to test which pillows make the best pillars.',
          category: DevelopmentCategoryType.socialInteraction,
        ),
      ],
      DevelopmentCategoryType.emotionalExpression: const [
        CategoryHomeSuggestion(
          id: 'home_emot_1',
          title: 'Emotion Mirror Faces Game',
          emoji: '🪞',
          duration: '10 mins',
          materials: 'Bathroom mirror or handheld mirror',
          instructions: 'Stand together and make happy, surprised, silly, and peaceful faces. Ask "How does your face feel when you are super excited?" Name emotions gently.',
          category: DevelopmentCategoryType.emotionalExpression,
        ),
        CategoryHomeSuggestion(
          id: 'home_emot_2',
          title: 'Tummy Teddy Belly Breathing',
          emoji: '🧸',
          duration: '10 mins',
          materials: 'Small light plush toy',
          instructions: 'Have your child lie on their back with a teddy resting on their stomach. Take slow deep breaths together, watching the teddy rise and fall like a gentle boat.',
          category: DevelopmentCategoryType.emotionalExpression,
        ),
        CategoryHomeSuggestion(
          id: 'home_emot_3',
          title: 'Draw What Calm Feels Like',
          emoji: '🖍️',
          duration: '15 mins',
          materials: 'Paper and favorite crayons',
          instructions: 'Put on soft instrumental music and invite your child to draw swirls or landscapes that feel warm and peaceful. Reassure them there are no wrong lines in art.',
          category: DevelopmentCategoryType.emotionalExpression,
        ),
      ],
      DevelopmentCategoryType.physicalAndMotor: const [
        CategoryHomeSuggestion(
          id: 'home_phys_1',
          title: 'Living Room Pillow Stepping Trail',
          emoji: '🛋️',
          duration: '20 mins',
          materials: 'Sofa cushions, painter tape lines',
          instructions: 'Place cushions on the floor as river stepping stones. Challenge your child to balance on one foot like a flamingo before stepping to the next pillow.',
          category: DevelopmentCategoryType.physicalAndMotor,
        ),
        CategoryHomeSuggestion(
          id: 'home_phys_2',
          title: 'Kitchen Tongs & Pasta Sorting',
          emoji: '🍝',
          duration: '15 mins',
          materials: 'Dry pasta shapes, egg carton, salad tongs',
          instructions: 'Challenge your child to use salad tongs or fingers to transfer rigatoni into each egg cup. Fantastic for hand grip strength and coordination.',
          category: DevelopmentCategoryType.physicalAndMotor,
        ),
        CategoryHomeSuggestion(
          id: 'home_phys_3',
          title: 'Sock Ball Laundry Basket Toss',
          emoji: '🧺',
          duration: '15 mins',
          materials: 'Rolled clean socks, laundry basket',
          instructions: 'Set a laundry basket 4 feet away. Practice gentle underhand throws, taking a step back after each successful toss into the basket.',
          category: DevelopmentCategoryType.physicalAndMotor,
        ),
      ],
      DevelopmentCategoryType.cognitiveExploration: const [
        CategoryHomeSuggestion(
          id: 'home_cog_1',
          title: 'Sink or Float Kitchen Basin Lab',
          emoji: '🌊',
          duration: '20 mins',
          materials: 'Bowl of water, coin, plastic spoon, apple slice, leaf',
          instructions: 'Before dropping each item in the water, ask: "Do you predict this will float or sink?" Test each item gently and talk about why heavy-looking wood floats.',
          category: DevelopmentCategoryType.cognitiveExploration,
        ),
        CategoryHomeSuggestion(
          id: 'home_cog_2',
          title: 'Color Scavenger Hunt & Size Lineup',
          emoji: '🎨',
          duration: '15 mins',
          materials: 'A sheet of colored construction paper (e.g. green)',
          instructions: 'Hand your child the paper and challenge them to find 3 green items in the room, then arrange them from shortest to tallest.',
          category: DevelopmentCategoryType.cognitiveExploration,
        ),
        CategoryHomeSuggestion(
          id: 'home_cog_3',
          title: 'Cardboard Box Shape Sorter',
          emoji: '📦',
          duration: '20 mins',
          materials: 'Shoebox lid, scissors (parent-guided), small toys',
          instructions: 'Cut a circle and square slot in the lid. Let your child find toys and blocks around the room that fit through each shape cutout.',
          category: DevelopmentCategoryType.cognitiveExploration,
        ),
      ],
      DevelopmentCategoryType.creativityAndImagination: const [
        CategoryHomeSuggestion(
          id: 'home_creat_1',
          title: 'Nature Texture Leaf Rubbings',
          emoji: '🍃',
          duration: '20 mins',
          materials: 'Fallen leaves, white paper, peeled wax crayons',
          instructions: 'Collect interesting textured leaves during an outdoor walk. Place them vein-side up under paper and rub gently with the side of a crayon to reveal patterns.',
          category: DevelopmentCategoryType.creativityAndImagination,
        ),
        CategoryHomeSuggestion(
          id: 'home_creat_2',
          title: 'Pots & Spoons Kitchen Orchestra',
          emoji: '🥁',
          duration: '15 mins',
          materials: 'Wooden spoon, metal pot, plastic bowl',
          instructions: 'Create soft and loud beats together, mimicking the sound of gentle raindrops, galloping horses, or a ticking clock.',
          category: DevelopmentCategoryType.creativityAndImagination,
        ),
        CategoryHomeSuggestion(
          id: 'home_creat_3',
          title: 'Cardboard Spaceship / Castle Adventure',
          emoji: '🚀',
          duration: '30 mins',
          materials: 'Delivery box, washable markers, stickers',
          instructions: 'Transform an everyday box into an imaginative vehicle or castle. Join your child in pretend roleplay adventures to outer space or fairy lands.',
          category: DevelopmentCategoryType.creativityAndImagination,
        ),
      ],
      DevelopmentCategoryType.independence: const [
        CategoryHomeSuggestion(
          id: 'home_indep_1',
          title: 'Snack Chef Self-Serving Station',
          emoji: '🍌',
          duration: '15 mins',
          materials: 'Peeled banana, child-safe dull butter knife, small plate',
          instructions: 'Show your child how to slice soft banana rounds and arrange them on the plate independently. Celebrate their self-reliance and motor pride.',
          category: DevelopmentCategoryType.independence,
        ),
        CategoryHomeSuggestion(
          id: 'home_indep_2',
          title: 'Shoe & Coat Dressing Song Challenge',
          emoji: '👟',
          duration: '10 mins',
          materials: 'Velcro shoes, lightweight jacket',
          instructions: 'Turn getting dressed into a fun song: "Arms in the sleeves, zip goes the zipper, velcro tap-tap!" Let them do the final fasten independently.',
          category: DevelopmentCategoryType.independence,
        ),
        CategoryHomeSuggestion(
          id: 'home_indep_3',
          title: 'Toy Category Clean-Up Race',
          emoji: '🧹',
          duration: '10 mins',
          materials: 'Two storage bins or cloth bags',
          instructions: 'Put on a 2-minute clean-up tune and challenge: "Let\'s see if all the red blocks can get back to their box before the music stops!"',
          category: DevelopmentCategoryType.independence,
        ),
      ],
      DevelopmentCategoryType.earlyLiteracyAndNumeracy: const [
        CategoryHomeSuggestion(
          id: 'home_lit_1',
          title: 'Flour Tray Finger Letter Tracing',
          emoji: '🌾',
          duration: '15 mins',
          materials: 'Shallow baking tray, thin dusting of flour',
          instructions: 'Gently trace straight lines, wavy ocean waves, and letter curves like \'S\' and \'O\' with pointer fingers, then shake the tray gently to reset.',
          category: DevelopmentCategoryType.earlyLiteracyAndNumeracy,
        ),
        CategoryHomeSuggestion(
          id: 'home_lit_2',
          title: 'Snack Math Counting Game',
          emoji: '🍇',
          duration: '10 mins',
          materials: 'Grapes, blueberries, or small crackers',
          instructions: 'Count snacks one-by-one: "We have 4 blueberries. If you eat 1, how many are left on the plate?" Celebrates emerging cardinality and subtraction.',
          category: DevelopmentCategoryType.earlyLiteracyAndNumeracy,
        ),
        CategoryHomeSuggestion(
          id: 'home_lit_3',
          title: 'Silly Rhyme Riddles',
          emoji: '🔤',
          duration: '10 mins',
          materials: 'No materials needed',
          instructions: 'Say: "I am thinking of a pet that rhymes with hat... meow! What is it?" Encourage your child to invent silly rhyming riddles for you to guess.',
          category: DevelopmentCategoryType.earlyLiteracyAndNumeracy,
        ),
      ],
    };

    // 6. Teacher Feedback per category
    _teacherFeedbacks = {
      DevelopmentCategoryType.communicationAndLanguage: CategoryTeacherFeedback(
        teacherName: 'Ms. Elena Rostova',
        teacherAvatar: '👩‍🏫',
        parentVisibleSummary: 'Amaya is an articulate and expressive communicator in our classroom. During story circle and small group projects, she shares her ideas with enthusiasm and listens attentively to peers. We love seeing her vocabulary and storytelling blossom!',
        educatorReflection: 'Curriculum Milestone: Level 4 Narrative Construction. Amaya demonstrates high receptive and expressive syntax. Continuing to scaffold peer conflict verbalization during unscripted free play stations.',
        date: now.subtract(const Duration(days: 2)),
      ),
      DevelopmentCategoryType.socialInteraction: CategoryTeacherFeedback(
        teacherName: 'Ms. Elena Rostova',
        teacherAvatar: '👩‍🏫',
        parentVisibleSummary: 'Amaya shows wonderful warmth and cooperation with classmates. She readily shares building materials and demonstrates patient turn-taking during group games.',
        educatorReflection: 'Staff Note: Prosocial development is robust. She naturally models inclusive behaviors for younger peers during morning arrival routines.',
        date: now.subtract(const Duration(days: 1)),
      ),
      DevelopmentCategoryType.emotionalExpression: CategoryTeacherFeedback(
        teacherName: 'Ms. Elena Rostova',
        teacherAvatar: '👩‍🏫',
        parentVisibleSummary: 'Amaya is developing remarkable empathetic attunement. When friends feel down, she notices quickly and offers comforting words or toys.',
        educatorReflection: 'Staff Assessment: Highly tuned emotional perception. Beginning to express personal frustration calmly using "I need a moment" strategy in quiet corner.',
        date: now.subtract(const Duration(days: 11)),
      ),
      DevelopmentCategoryType.physicalAndMotor: CategoryTeacherFeedback(
        teacherName: 'Ms. Elena Rostova',
        teacherAvatar: '👩‍🏫',
        parentVisibleSummary: 'Amaya shows great balance and energy on our outdoor obstacle trails. Her fine-motor dexterity with child scissors and art tools continues to progress steadily.',
        educatorReflection: 'Physical Progress: Gross motor equilibrium is advanced. Fine motor tripod grip shows occasional fatigue after 15 minutes of cutting; continue playdough warm-ups.',
        date: now.subtract(const Duration(days: 4)),
      ),
      DevelopmentCategoryType.cognitiveExploration: CategoryTeacherFeedback(
        teacherName: 'Ms. Elena Rostova',
        teacherAvatar: '👩‍🏫',
        parentVisibleSummary: 'Amaya is deeply curious about nature, patterns, and how things work. She loves exploring textures with magnifying lenses and asking thoughtful "why" questions.',
        educatorReflection: 'Cognitive Inquiry: Demonstrates logical sorting by multiple attributes (color + size). Ready for 3-part sequential pattern challenges.',
        date: now.subtract(const Duration(days: 9)),
      ),
      DevelopmentCategoryType.creativityAndImagination: CategoryTeacherFeedback(
        teacherName: 'Ms. Elena Rostova',
        teacherAvatar: '👩‍🏫',
        parentVisibleSummary: 'Amaya brings vibrant imagination to our art studio! She loves blending paint colors, sculpting with clay, and narrating stories behind every creation.',
        educatorReflection: 'Aesthetic Engagement: Outstanding color mixing intuition and narrative integration into 2D art projects. Excellent open-ended exploration.',
        date: DateTime(now.year, now.month, now.day, 10, 30),
      ),
      DevelopmentCategoryType.independence: CategoryTeacherFeedback(
        teacherName: 'Ms. Elena Rostova',
        teacherAvatar: '👩‍🏫',
        parentVisibleSummary: 'Amaya takes great pride in classroom responsibilities! She independently serves her snack, clears her plate, and helps tidy up work areas with a smile.',
        educatorReflection: 'Autonomy Development: High task persistence and pride in practical life routines. Fastens shoe velcro independently and hangs coat promptly on designated hook.',
        date: now.subtract(const Duration(days: 7)),
      ),
      DevelopmentCategoryType.earlyLiteracyAndNumeracy: CategoryTeacherFeedback(
        teacherName: 'Ms. Elena Rostova',
        teacherAvatar: '👩‍🏫',
        parentVisibleSummary: 'Amaya has shown exciting curiosity with letter sounds and rhyming games! She enjoys clapping out syllables and exploring counting pegs during free play.',
        educatorReflection: 'Pre-Literacy Metrics: Strong phonological awareness. Identifies initial consonant sounds for B, M, and S. Cardinality verified up to 10 with 1-to-1 correspondence.',
        date: now.subtract(const Duration(days: 5)),
      ),
    };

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
        reflectionNote:
            'Hand-stamped beautiful leaves onto our classroom autumn mural.',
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
        reflectionNote:
            'Steady wrists and joyful proud smile as she showed Ms. Nethmi.',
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
        reflectionNote:
            'Demonstrated delicate hand control and delighted clapping.',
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
        teacherComment:
            'Formulated thoughtful guesses before testing each object.',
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

  ChildModel get currentChild => _children.firstWhere(
    (c) => c.id == _selectedChildId,
    orElse: () => _children.isNotEmpty
        ? _children.first
        : const ChildModel(
            id: 'unknown',
            name: 'Student',
            age: 3,
            birthDate: '',
            className: 'Classroom',
            teacherName: 'Teacher',
            nurseryName: 'Nursery',
            avatarEmoji: '👧',
            bloodGroup: 'Unknown',
            allergies: [],
            emergencyContact: '',
            parentName: 'Parent',
          ),
  );

  void selectChild(String id) {
    if (_selectedChildId != id) {
      _selectedChildId = id;
      if (_isLiveMode) {
        loadLiveChildData(id);
      } else {
        // Also update MockParentRepository selected child for app-wide sync
        MockParentRepository.instance.selectChild(id);
        notifyListeners();
      }
    }
  }

  int _loadRevision = 0;

  /// Drops cached records when an account or nursery changes.
  void clearLiveData() {
    _loadRevision++;
    _children = [];
    _selectedChildId = '';
    _observations = [];
    _passportEntries = [];
    _highlights = [];
    _aiInsights = [];
    _classroomActivities = {};
    _homeSuggestions = {};
    _teacherFeedbacks = {};
    _isLoading = false;
    _errorMessage = null;
    _hasPermissionError = false;
    _isEducatorView = false;
    _isLiveMode = true;
    notifyListeners();
  }

  Future<void> loadLiveChildren() async {
    final scoped = _scopedRepo;
    if (scoped == null) return;
    final revision = ++_loadRevision;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final children = await scoped.loadChildren();
      if (revision != _loadRevision) return;
      _children = children;
      _isLoading = false;
      _errorMessage = null;
      if (children.isEmpty) {
        _selectedChildId = '';
        notifyListeners();
        return;
      }
      await loadLiveChildData(children.first.id);
    } catch (_) {
      if (revision != _loadRevision) return;
      _isLoading = false;
      _children = const [];
      _selectedChildId = '';
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// Configures live repository integration for development records.
  void configureLiveMode({
    required ScopedDevelopmentRepository scopedRepo,
    GrowthPassportRepository? passportRepo,
    DevelopmentMonthlyReportRepository? reportRepo,
    DevelopmentRecommendationRepository? recommendationRepo,
    DevelopmentIdentityProvider? identityProvider,
  }) {
    clearLiveData();
    _scopedRepo = scopedRepo;
    _passportRepo = passportRepo;
    _reportRepo = reportRepo;
    _recommendationRepo = recommendationRepo;
    _identityProvider = identityProvider;
    _isLiveMode = true;
    _isLoading = false;
    _errorMessage = null;
    _hasPermissionError = false;
    notifyListeners();
  }

  /// Sets loaded live state directly (useful for tests or emulator scenarios).
  void setLiveState({
    required List<ChildModel> children,
    required List<ChildObservationModel> observations,
    List<GrowthPassportEntry>? passports,
    List<DevelopmentAiInsight>? aiInsights,
    bool isEducator = false,
    bool isLoading = false,
    String? errorMessage,
    bool hasPermissionError = false,
  }) {
    _highlights = [];
    _classroomActivities = {};
    _homeSuggestions = {};
    _teacherFeedbacks = {};
    _children = children;
    if (children.isEmpty) _selectedChildId = '';
    if (children.isNotEmpty && !children.any((c) => c.id == _selectedChildId)) {
      _selectedChildId = children.first.id;
    }
    _observations = observations;
    _passportEntries = passports ?? [];
    _aiInsights = aiInsights ?? [];
    _isEducatorView = isEducator;
    _isLoading = isLoading;
    _errorMessage = errorMessage;
    _hasPermissionError = hasPermissionError;
    _isLiveMode = true;
    notifyListeners();
  }

  /// Loads live child development data for [studentId].
  Future<void> loadLiveChildData(String studentId) async {
    if (!_isLiveMode || _scopedRepo == null) return;

    final revision = ++_loadRevision;
    _isLoading = true;
    _aiInsights = [];
    _passportEntries = [];
    _observations = [];
    _errorMessage = null;
    _hasPermissionError = false;
    notifyListeners();

    try {
      final identity =
          await (_identityProvider?.verifiedIdentity() ??
              _scopedRepo!.identityProvider.verifiedIdentity());
      _isEducatorView = identity.role != DevelopmentAccessRole.parent;

      final children = await _scopedRepo!.loadChildren();
      final child = children.where((c) => c.id == studentId).firstOrNull;
      if (child == null) {
        throw StateError(
          'The signed-in user is not authorized for student $studentId.',
        );
      }

      List<ChildObservationModel> obs = [];
      try {
        obs = await _scopedRepo!.loadObservations(studentId);
      } catch (_) {}

      List<GrowthPassportEntry> passports = [];
      if (_passportRepo != null) {
        try {
          final rawPassports = await _passportRepo!.read(studentId);
          passports = rawPassports
              .map(
                (p) => GrowthPassportEntry(
                  id: p.id,
                  childId: p.studentId,
                  title: p.caption,
                  quoteOrMilestone: p.caption,
                  category: p.category,
                  teacherName: 'Teacher',
                  illustrationEmoji: '🌟',
                  badgeColor: AppColors.peachDark,
                  date: p.createdAt,
                  isParentVisible:
                      p.publicationState ==
                      GrowthPassportPublicationState.published,
                  isDraft:
                      p.publicationState == GrowthPassportPublicationState.draft,
                  linkedObservationId: p.sourceObservationId,
                ),
              )
              .toList();
        } catch (_) {}
      }

      List<DevelopmentAiInsight> insights = [];
      if (_recommendationRepo != null) {
        try {
          final recs = await _recommendationRepo!.getRecommendations(studentId);
          if (recs.isNotEmpty) {
            final firstRec = recs.first;
            insights = [
              DevelopmentAiInsight(
                id: firstRec.id,
                childId: studentId,
                headline: firstRec.title,
                observationContext: firstRec.description,
                homeFollowUpSuggestion: firstRec.homeFollowUpActivity,
                relevantCategory: firstRec.category,
                recommendedActivityTitle: firstRec.title,
                isDemo: false,
              ),
            ];
          }
        } catch (_) {}
      }

      if (revision != _loadRevision) return;
      _children = children;
      _selectedChildId = studentId;
      _observations = obs;
      _aiInsights = insights;
      _passportEntries = passports;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      if (revision != _loadRevision) return;
      _isLoading = false;
      final err = e.toString();
      if (err.contains('not authorized') ||
          err.contains('permission-denied') ||
          err.contains('StateError')) {
        _hasPermissionError = true;
        _errorMessage =
            'Access denied: You are not authorized to view development records for student $studentId.';
      } else {
        _errorMessage = 'Failed to load live child development records: $e';
      }
      notifyListeners();
    }
  }

  /// Disables live mode and restores demo / in-memory repository behavior.
  void resetToDemoMode() {
    if (!DashboardDataPolicy.useFixtures) {
      clearLiveData();
      return;
    }
    _isLiveMode = false;
    _scopedRepo = null;
    _passportRepo = null;
    _reportRepo = null;
    _recommendationRepo = null;
    _identityProvider = null;
    _isLoading = false;
    _errorMessage = null;
    _hasPermissionError = false;
    _initializeData();
    notifyListeners();
  }

  /// Calculates dynamic dashboard counts from mock records without any overall score.
  DevelopmentSummaryStats getSummaryStats(String childId, {bool? parentOnly}) {
    final useParentOnly = parentOnly ?? !_isEducatorView;
    final childObs = getFilteredObservations(
      childId,
      parentOnly: useParentOnly,
    );

    final now = DateTime.now();
    final obsThisMonth = childObs
        .where((o) => o.date.year == now.year && o.date.month == now.month)
        .length;

    // Activities recorded from MockParentRepository or distinct observation activities
    final activitiesCount = _isLiveMode
        ? childObs.map((o) => o.title).toSet().length
        : MockParentRepository.instance.dailyActivities.length + 3;

    // Recent milestones from MockParentRepository milestones
    final milestonesCount = _isLiveMode
        ? getPassportEntries(childId).length
        : MockParentRepository.instance
              .getDevelopmentMilestones(childId)
              .length;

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
      observationsThisMonth: obsThisMonth,
      learningActivitiesRecorded: activitiesCount,
      recentMilestones: milestonesCount,
      categoriesExplored: categoriesExplored,
    );
  }

  /// Returns summaries for all 8 development categories for the selected child.
  List<DevelopmentCategorySummary> getCategorySummaries(
    String childId, {
    bool? parentOnly,
  }) {
    final useParentOnly = parentOnly ?? !_isEducatorView;
    final childObs = getFilteredObservations(
      childId,
      parentOnly: useParentOnly,
    );

    return DevelopmentCategoryType.values.map((type) {
      final matchingObs = childObs.where((obs) {
        final matchesDomain =
            DevelopmentCategoryType.fromString(obs.domain) == type;
        final matchesTags = obs.categories.any(
          (c) => DevelopmentCategoryType.fromString(c) == type,
        );
        return matchesDomain || matchesTags;
      }).toList();

      matchingObs.sort((a, b) => b.date.compareTo(a.date));

      final count = matchingObs.length;
      final latestIndicator = matchingObs.isNotEmpty
          ? matchingObs.first.indicator
          : LearningObservationIndicator.notObserved;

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
  List<ChildObservationModel> getFilteredObservations(
    String childId, {
    bool parentOnly = true,
  }) {
    return _observations.where((obs) {
      if (obs.studentId != childId) return false;
      if (parentOnly && !obs.isParentVisible) return false;
      return true;
    }).toList()..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Recent observations (limited for dashboard preview).
  List<ChildObservationModel> getRecentObservations(
    String childId, {
    bool? parentOnly,
    int limit = 4,
  }) {
    final list = getFilteredObservations(
      childId,
      parentOnly: parentOnly ?? !_isEducatorView,
    );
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
    var list = getFilteredObservations(
      childId,
      parentOnly: parentOnly ?? !_isEducatorView,
    );

    if (categoryFilter != null) {
      list = list.where((obs) {
        final dMatch =
            DevelopmentCategoryType.fromString(obs.domain) == categoryFilter;
        final cMatch = obs.categories.any(
          (c) => DevelopmentCategoryType.fromString(c) == categoryFilter,
        );
        return dMatch || cMatch;
      }).toList();
    }

    if (indicatorFilter != null) {
      list = list.where((obs) => obs.indicator == indicatorFilter).toList();
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = searchQuery.trim().toLowerCase();
      list = list
          .where(
            (obs) =>
                obs.title.toLowerCase().contains(q) ||
                obs.description.toLowerCase().contains(q) ||
                obs.domain.toLowerCase().contains(q) ||
                obs.observationNotes.toLowerCase().contains(q) ||
                obs.learningMilestone.toLowerCase().contains(q),
          )
          .toList();
    }

    return list;
  }

  /// Learning Highlights for the child.
  List<LearningHighlightItem> getHighlights(String childId) {
    final list = _highlights.where((h) => h.childId == childId).toList();
    if (_isLiveMode) return list;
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
    if (!_isEducatorView) {
      list.removeWhere((entry) => !entry.isParentVisible || entry.isDraft);
    }
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  GrowthPassportEntry? getPassportEntry(String id) {
    for (final entry in _passportEntries) {
      if (entry.id == id &&
          (_isEducatorView || (entry.isParentVisible && !entry.isDraft))) {
        return entry;
      }
    }
    return null;
  }

  bool _isValidPassportLink(String? observationId, String childId) {
    if (observationId == null || observationId.isEmpty) return true;
    return _observations.any(
      (observation) =>
          observation.id == observationId && observation.studentId == childId,
    );
  }

  bool addPassportEntry(GrowthPassportEntry entry) {
    if (!_isEducatorView ||
        _passportEntries.any((existing) => existing.id == entry.id) ||
        !_children.any((child) => child.id == entry.childId) ||
        !_isValidPassportLink(entry.linkedObservationId, entry.childId)) {
      return false;
    }
    _passportEntries.add(entry.copyWith(isParentVisible: false));
    notifyListeners();
    return true;
  }

  bool updatePassportEntry(GrowthPassportEntry entry) {
    if (!_isEducatorView ||
        !_children.any((child) => child.id == entry.childId) ||
        !_isValidPassportLink(entry.linkedObservationId, entry.childId)) {
      return false;
    }
    final index = _passportEntries.indexWhere(
      (existing) => existing.id == entry.id,
    );
    if (index < 0) return false;
    _passportEntries[index] = entry;
    notifyListeners();
    return true;
  }

  bool removeDraftPassportEntry(String id) {
    if (!_isEducatorView) return false;
    final index = _passportEntries.indexWhere((entry) => entry.id == id);
    if (index < 0 || !_passportEntries[index].isDraft) return false;
    _passportEntries.removeAt(index);
    notifyListeners();
    return true;
  }

  bool setPassportVisibility(String id, bool visible) {
    if (!_isEducatorView) return false;
    final index = _passportEntries.indexWhere((entry) => entry.id == id);
    if (index < 0) return false;
    _passportEntries[index] = _passportEntries[index].copyWith(
      isParentVisible: visible,
      isDraft: false,
    );
    notifyListeners();
    return true;
  }

  /// Latest single Growth Passport entry for dashboard preview.
  GrowthPassportEntry? getLatestPassportEntry(String childId) {
    final list = getPassportEntries(childId);
    return list.isNotEmpty ? list.first : null;
  }

  bool hasAiInsight(String childId) =>
      _aiInsights.any((value) => value.childId == childId);

  /// AI Learning Insight for child.
  DevelopmentAiInsight getAiInsight(String childId) {
    if (_isLiveMode && !hasAiInsight(childId)) {
      return DevelopmentAiInsight(
        id: '',
        childId: childId,
        headline: 'No reviewed insights yet',
        observationContext: '',
        homeFollowUpSuggestion: '',
        relevantCategory: DevelopmentCategoryType.creativityAndImagination,
        recommendedActivityTitle: '',
        isDemo: false,
      );
    }
    return _aiInsights.firstWhere(
      (ai) => ai.childId == childId,
      orElse: () => DevelopmentAiInsight(
        id: 'ai_generic',
        childId: childId,
        headline: 'Holistic Classroom Growth & Exploration',
        observationContext:
            '${currentChild.name} is making wonderful exploratory progress across learning domains.',
        homeFollowUpSuggestion: 'Try collaborative storytelling or drawing bedtime pictures together.',
        relevantCategory: DevelopmentCategoryType.creativityAndImagination,
        recommendedActivityTitle: 'Bedtime Picture Journey',
        isDemo: true,
      ),
    );
  }

  /// Milestones from parent repo for this child.
  List<DevelopmentMilestone> getMilestones(String childId) {
    if (_isLiveMode) return const [];
    return MockParentRepository.instance.getDevelopmentMilestones(childId);
  }

  /// Classroom activity examples for an early learning category.
  List<CategoryActivityExample> getCategoryClassroomActivities(
    DevelopmentCategoryType category,
  ) {
    return _classroomActivities[category] ?? const [];
  }

  /// Home learning suggestions for an early learning category.
  List<CategoryHomeSuggestion> getCategoryHomeSuggestions(
    DevelopmentCategoryType category,
  ) {
    return _homeSuggestions[category] ?? const [];
  }

  /// Teacher feedback and pedagogical reflection for a category.
  CategoryTeacherFeedback getTeacherFeedback(
    String childId,
    DevelopmentCategoryType category,
  ) {
    final feedback = _teacherFeedbacks[category];
    if (feedback != null) return feedback;
    final now = DateTime.now();
    if (_isLiveMode) {
      return CategoryTeacherFeedback(
        teacherName: currentChild.teacherName,
        teacherAvatar: '👤',
        parentVisibleSummary: 'No teacher feedback has been recorded.',
        educatorReflection: 'No educator reflection has been recorded.',
        date: now,
      );
    }
    return CategoryTeacherFeedback(
      teacherName: currentChild.teacherName,
      teacherAvatar: '👩‍🏫',
      parentVisibleSummary:
          '${currentChild.name} is making wonderful exploratory progress in ${category.displayName}. We celebrate every step of learning!',
      educatorReflection: 'Classroom observations confirm steady engagement across core activities.',
      date: now.subtract(const Duration(days: 3)),
    );
  }

  /// Filtered observations for a specific category and date filter.
  List<ChildObservationModel> getCategoryFilteredObservations(
    String childId,
    DevelopmentCategoryType category, {
    DateFilterOption dateFilter = DateFilterOption.allRecords,
    bool? parentOnly,
  }) {
    final useParentOnly = parentOnly ?? !_isEducatorView;
    var list = getFilteredObservations(childId, parentOnly: useParentOnly);

    list = list.where((obs) {
      final matchesDomain =
          DevelopmentCategoryType.fromString(obs.domain) == category;
      final matchesTags = obs.categories.any(
        (c) => DevelopmentCategoryType.fromString(c) == category,
      );
      return matchesDomain || matchesTags;
    }).toList();

    final now = DateTime.now();
    list = list.where((obs) => dateFilter.matches(obs.date, now)).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  /// Overview statistics for a specific category and date filter.
  Map<String, dynamic> getCategoryOverviewStats(
    String childId,
    DevelopmentCategoryType category, {
    DateFilterOption dateFilter = DateFilterOption.allRecords,
    bool? parentOnly,
  }) {
    final obs = getCategoryFilteredObservations(
      childId,
      category,
      dateFilter: dateFilter,
      parentOnly: parentOnly,
    );

    final activities = getCategoryClassroomActivities(category);
    final count = obs.length;
    final latestDate = obs.isNotEmpty ? obs.first.date : null;
    final latestIndicator = obs.isNotEmpty
        ? obs.first.indicator
        : LearningObservationIndicator.notObserved;

    return {
      'observationCount': count,
      'activityCount': activities.length,
      'latestDate': latestDate,
      'latestIndicator': latestIndicator,
    };
  }
}
