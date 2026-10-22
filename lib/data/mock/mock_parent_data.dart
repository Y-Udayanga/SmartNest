import '../models/child_model.dart';
import '../models/activity_model.dart';
import '../models/attendance_model.dart';
import '../models/meal_model.dart';
import '../models/event_model.dart';
import '../models/payment_model.dart';
import '../models/ai_insight_model.dart';

class MockParentRepository {
  // Singleton pattern for reactive state in demo
  static final MockParentRepository instance = MockParentRepository._internal();
  MockParentRepository._internal();

  // Children
  final List<ChildModel> children = const [
    ChildModel(
      id: 'child_1',
      name: 'Amaya Perera',
      age: 4,
      birthDate: 'May 14, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👧',
      bloodGroup: 'A+',
      allergies: ['Peanut sensitivity (mild)'],
      emergencyContact: '+94 77 123 4567',
      parentName: 'Mr. & Mrs. Perera',
    ),
    ChildModel(
      id: 'child_2',
      name: 'Kael Perera',
      age: 2,
      birthDate: 'November 20, 2023',
      className: 'Tiny Sprouts',
      teacherName: 'Ms. Sarah',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👦',
      bloodGroup: 'O+',
      allergies: ['None declared'],
      emergencyContact: '+94 77 123 4567',
      parentName: 'Mr. & Mrs. Perera',
    ),
  ];

  late String selectedChildId = children.first.id;

  ChildModel get currentChild =>
      children.firstWhere((c) => c.id == selectedChildId, orElse: () => children.first);

  void selectChild(String id) {
    selectedChildId = id;
  }

  // Attendance Records
  final List<AttendanceRecord> attendanceHistory = [
    AttendanceRecord(
      id: 'att_01',
      childId: 'child_1',
      date: DateTime.now(),
      status: AttendanceStatus.present,
      checkInTime: '08:15 AM',
      checkOutTime: null,
      morningTemperatureCelsius: 36.6,
      checkedInBy: 'Mother (Mrs. Perera)',
      remarks: 'Healthy, happy and eager to join circle time.',
    ),
    AttendanceRecord(
      id: 'att_02',
      childId: 'child_1',
      date: DateTime.now().subtract(const Duration(days: 1)),
      status: AttendanceStatus.present,
      checkInTime: '08:18 AM',
      checkOutTime: '03:30 PM',
      morningTemperatureCelsius: 36.5,
      checkedInBy: 'Father (Mr. Perera)',
      remarks: 'Great day of interactive learning.',
    ),
    AttendanceRecord(
      id: 'att_03',
      childId: 'child_1',
      date: DateTime.now().subtract(const Duration(days: 2)),
      status: AttendanceStatus.present,
      checkInTime: '08:10 AM',
      checkOutTime: '03:28 PM',
      morningTemperatureCelsius: 36.7,
      checkedInBy: 'Mother',
      remarks: 'Participated actively in sensory play.',
    ),
    AttendanceRecord(
      id: 'att_04',
      childId: 'child_1',
      date: DateTime.now().subtract(const Duration(days: 3)),
      status: AttendanceStatus.present,
      checkInTime: '08:22 AM',
      checkOutTime: '03:35 PM',
      morningTemperatureCelsius: 36.6,
      checkedInBy: 'Father',
      remarks: 'Enjoyed outdoor gardening.',
    ),
    AttendanceRecord(
      id: 'att_05',
      childId: 'child_1',
      date: DateTime.now().subtract(const Duration(days: 4)),
      status: AttendanceStatus.lateArrival,
      checkInTime: '08:50 AM',
      checkOutTime: '03:30 PM',
      morningTemperatureCelsius: 36.4,
      checkedInBy: 'Mother',
      remarks: 'Late arrival due to dental check-up.',
    ),
    AttendanceRecord(
      id: 'att_06',
      childId: 'child_1',
      date: DateTime.now().subtract(const Duration(days: 7)),
      status: AttendanceStatus.present,
      checkInTime: '08:12 AM',
      checkOutTime: '03:25 PM',
      morningTemperatureCelsius: 36.5,
      checkedInBy: 'Mother',
    ),
    AttendanceRecord(
      id: 'att_07',
      childId: 'child_1',
      date: DateTime.now().subtract(const Duration(days: 8)),
      status: AttendanceStatus.present,
      checkInTime: '08:14 AM',
      checkOutTime: '03:30 PM',
      morningTemperatureCelsius: 36.6,
      checkedInBy: 'Father',
    ),
  ];

  // Calculated Attendance Rate
  double get attendanceRatePercentage {
    final records = attendanceHistory.where((a) => a.childId == selectedChildId).toList();
    if (records.isEmpty) return 100.0;
    final presentCount = records.where((r) =>
        r.status == AttendanceStatus.present || r.status == AttendanceStatus.lateArrival).length;
    return (presentCount / records.length) * 100;
  }

  // Today's Activities
  final List<ActivityModel> dailyActivities = [
    ActivityModel(
      id: 'act_1',
      childId: 'child_1',
      date: DateTime.now(),
      title: 'Morning Circle',
      category: 'Social',
      description: 'Morning greeting song, emotional weather check-in, and welcome circle with classmates.',
      time: '8:30 AM',
      startTime: '8:30 AM',
      endTime: '9:00 AM',
      durationMinutes: 30,
      teacherNotes: 'Amaya greeted everyone with a bright smile and helped Oliver arrange animal figurines.',
      mood: 'Happy',
      participationStatus: 'Full Participation',
      learningObjective: 'Promote group belonging, greeting etiquette, and active social listening.',
      skillsPracticed: const ['Communication', 'Teamwork', 'Emotional Awareness'],
      learningDomains: const ['Social-Emotional', 'Language Development'],
      tags: const ['Greeting', 'Circle Song', 'Sharing'],
      iconName: 'sunny',
      illustrationEmoji: '☀️',
    ),
    ActivityModel(
      id: 'act_2',
      childId: 'child_1',
      date: DateTime.now(),
      title: 'Story Time',
      category: 'Learning',
      description: 'Interactive storytelling session with picture books and prediction questions.',
      time: '9:00 AM',
      startTime: '9:00 AM',
      endTime: '9:45 AM',
      durationMinutes: 45,
      teacherNotes: 'Listened attentively to the caterpillar story and enthusiastically guessed the next food item.',
      mood: 'Calm',
      participationStatus: 'Attentive & Focused',
      learningObjective: 'Build narrative comprehension, listening endurance, and visual inquiry.',
      skillsPracticed: const ['Communication', 'Problem-solving', 'Active Listening'],
      learningDomains: const ['Early Literacy', 'Cognitive'],
      tags: const ['Storybook', 'Reading', 'Vocabulary'],
      iconName: 'auto_stories',
      illustrationEmoji: '📖',
    ),
    ActivityModel(
      id: 'act_3',
      childId: 'child_1',
      date: DateTime.now(),
      title: 'Alphabet Learning',
      category: 'Learning',
      description: 'Phonics discovery game using textured wooden letters and picture association cards.',
      time: '9:45 AM',
      startTime: '9:45 AM',
      endTime: '10:30 AM',
      durationMinutes: 45,
      teacherNotes: 'Recognized letter sounds for A, B, and C with remarkable confidence and peer guidance.',
      mood: 'Excited',
      participationStatus: 'High Engagement',
      learningObjective: 'Strengthen letter-sound association and early phonemic awareness.',
      skillsPracticed: const ['Problem-solving', 'Communication', 'Memory'],
      learningDomains: const ['Phonics', 'Language Skills'],
      tags: const ['Alphabet', 'Phonics', 'Tracing'],
      iconName: 'spellcheck',
      illustrationEmoji: '🔤',
    ),
    ActivityModel(
      id: 'act_4',
      childId: 'child_1',
      date: DateTime.now(),
      title: 'Art & Painting',
      category: 'Creative',
      description: 'Finger painting exploring warm and cool color blending on easel boards.',
      time: '10:30 AM',
      startTime: '10:30 AM',
      endTime: '11:15 AM',
      durationMinutes: 45,
      teacherNotes: 'Amaya did a wonderful job participating in today\'s painting activity! She explored blending primary colors with great delight.',
      mood: 'Happy',
      participationStatus: 'Expressive & Creative',
      learningObjective: 'Foster sensory exploration, three-finger brush grip, and color theory discovery.',
      skillsPracticed: const ['Creativity', 'Motor development', 'Sensory Play'],
      learningDomains: const ['Fine Motor', 'Artistic Expression'],
      tags: const ['Painting', 'Colors', 'Textures'],
      iconName: 'palette',
      illustrationEmoji: '🎨',
    ),
    ActivityModel(
      id: 'act_5',
      childId: 'child_1',
      date: DateTime.now(),
      title: 'Outdoor Play',
      category: 'Physical',
      description: 'Obstacle balance beam stepping stones, gentle scooter play, and sandbox sensory time.',
      time: '11:15 AM',
      startTime: '11:15 AM',
      endTime: '12:00 PM',
      durationMinutes: 45,
      teacherNotes: 'Loved climbing the low wooden bridge and took turns politely on the garden swing.',
      mood: 'Excited',
      participationStatus: 'Energetic & Cooperative',
      learningObjective: 'Develop gross motor coordination, balance, and cooperative outdoor play.',
      skillsPracticed: const ['Motor development', 'Teamwork', 'Agility'],
      learningDomains: const ['Gross Motor', 'Physical Health'],
      tags: const ['Outdoors', 'Balancing', 'Playground'],
      iconName: 'park',
      illustrationEmoji: '🏃‍♀️',
    ),
    ActivityModel(
      id: 'act_6',
      childId: 'child_1',
      date: DateTime.now(),
      title: 'Lunch',
      category: 'Rest',
      description: 'Organic preschool meal with steamed vegetables, protein bites, and fresh fruits.',
      time: '12:00 PM',
      startTime: '12:00 PM',
      endTime: '1:00 PM',
      durationMinutes: 60,
      teacherNotes: 'Finished her warm pumpkin dhal and ate all cucumber slices. Practiced using spoon neatly.',
      mood: 'Calm',
      participationStatus: 'Self-Reliant',
      learningObjective: 'Encourage healthy eating habits, self-feeding independence, and table hygiene.',
      skillsPracticed: const ['Motor development', 'Self-Care'],
      learningDomains: const ['Nutrition', 'Self-Regulation'],
      tags: const ['Healthy Food', 'Meal Manners', 'Hydration'],
      iconName: 'restaurant',
      illustrationEmoji: '🍱',
    ),
    ActivityModel(
      id: 'act_7',
      childId: 'child_1',
      date: DateTime.now(),
      title: 'Nap Time',
      category: 'Rest',
      description: 'Quiet lullaby rest in dark comfortable preschool rest area with cozy bedding.',
      time: '1:00 PM',
      startTime: '1:00 PM',
      endTime: '2:00 PM',
      durationMinutes: 60,
      teacherNotes: 'Fell asleep calmly by 1:10 PM with soothing background harp music.',
      mood: 'Tired',
      participationStatus: 'Restful Sleep',
      learningObjective: 'Support physical rest, emotional restoration, and healthy daily circadian rhythm.',
      skillsPracticed: const ['Self-Regulation', 'Mindfulness'],
      learningDomains: const ['Wellness', 'Physical Recovery'],
      tags: const ['Nap', 'Relaxation', 'Gentle Music'],
      iconName: 'bedtime',
      illustrationEmoji: '🛌',
    ),
    ActivityModel(
      id: 'act_8',
      childId: 'child_1',
      date: DateTime.now(),
      title: 'Music & Dancing',
      category: 'Creative',
      description: 'Rhythm sticks, animal sound songs, and energetic freestyle movement circle.',
      time: '2:00 PM',
      startTime: '2:00 PM',
      endTime: '2:45 PM',
      durationMinutes: 45,
      teacherNotes: 'Woke up smiling and enthusiastically clapped rhythm sticks to the tempo.',
      mood: 'Happy',
      participationStatus: 'Joyful & Active',
      learningObjective: 'Foster musical rhythm awareness, auditory processing, and body coordination.',
      skillsPracticed: const ['Creativity', 'Motor development', 'Communication'],
      learningDomains: const ['Musical Intelligence', 'Gross Motor'],
      tags: const ['Music', 'Dancing', 'Rhythm'],
      iconName: 'music_note',
      illustrationEmoji: '🎵',
    ),
  ];

  // Meals Today
  final List<MealRecord> todayMeals = const [
    MealRecord(
      id: 'meal_1',
      childId: 'child_1',
      mealType: MealType.breakfast,
      time: '08:45 AM',
      menuItems: ['Warm Cinnamon Oatmeal', 'Ripe Banana Slices', 'Warm Milk (150ml)'],
      intake: IntakeAmount.allEaten,
      notes: 'Cleaned her bowl with excitement and asked for more banana slices.',
      waterIntakeMl: 180,
    ),
    MealRecord(
      id: 'meal_2',
      childId: 'child_1',
      mealType: MealType.morningSnack,
      time: '10:15 AM',
      menuItems: ['Crisp Apple Wedges', 'Organic Cheddar Cubes'],
      intake: IntakeAmount.allEaten,
      notes: 'Chewed well and shared a friendly toast with classmate Maya.',
      waterIntakeMl: 150,
    ),
    MealRecord(
      id: 'meal_3',
      childId: 'child_1',
      mealType: MealType.lunch,
      time: '12:15 PM',
      menuItems: ['Steamed Jasmine Rice', 'Mild Pumpkin Dhal', 'Diced Grilled Chicken', 'Steamed Broccoli'],
      intake: IntakeAmount.mostlyEaten,
      notes: 'Loved the pumpkin dhal and ate all the chicken pieces.',
      waterIntakeMl: 220,
    ),
    MealRecord(
      id: 'meal_4',
      childId: 'child_1',
      mealType: MealType.afternoonSnack,
      time: '02:45 PM',
      menuItems: ['Whole Grain Crackers', 'Fresh Papaya Spears'],
      intake: IntakeAmount.allEaten,
      notes: 'Enjoyed every bite after waking up from nap time.',
      waterIntakeMl: 160,
    ),
  ];

  // AI Simulated Insights
  List<AiInsightModel> aiInsights = [
    const AiInsightModel(
      id: 'ai_1',
      childId: 'child_1',
      title: 'Color Recognition & Creative Play',
      observation:
          'Amaya enjoyed color recognition activities today during the creative painting workshop.',
      recommendation:
          'Try a simple color-sorting game at home! Sorting colorful blocks or socks makes everyday learning joyful.',
      developmentalDomain: 'Cognitive & Visual Learning',
      iconEmoji: '🎨',
      isFavorited: true,
    ),
    const AiInsightModel(
      id: 'ai_2',
      childId: 'child_1',
      title: 'Fine Motor Coordination Milestone',
      observation:
          'Her brush grip during sensory painting displayed improved three-finger tripod hold and smooth curved stroke control.',
      recommendation:
          'Try threading large pasta beads or button sorting games at home over the weekend to foster finger dexterity.',
      developmentalDomain: 'Fine Motor & Spatial Skills',
      iconEmoji: '🎨',
      isFavorited: false,
    ),
    const AiInsightModel(
      id: 'ai_3',
      childId: 'child_1',
      title: 'Healthy Hydration & Energy Balance',
      observation:
          'Water intake reached 710ml today across activities with steady sustained energy levels through the afternoon.',
      recommendation:
          'Keep an accessible cute water bottle on her home activity table to keep up the excellent hydration habit.',
      developmentalDomain: 'Wellness & Daily Routine',
      iconEmoji: '💧',
      isFavorited: false,
    ),
  ];

  void toggleInsightFavorite(String id) {
    aiInsights = aiInsights.map((insight) {
      if (insight.id == id) {
        return insight.copyWith(isFavorited: !insight.isFavorited);
      }
      return insight;
    }).toList();
  }

  // Upcoming Preschool Events
  final List<PreschoolEvent> upcomingEvents = [
    PreschoolEvent(
      id: 'ev_1',
      title: 'Little Botanists: Spring Garden Day',
      description: 'Children will plant sunflower seeds in the nursery greenhouse with parents invited for afternoon tea.',
      dateTime: DateTime.now().add(const Duration(days: 3)),
      timeString: 'Friday, 02:00 PM - 03:30 PM',
      location: 'SmartNest Greenhouse & Courtyard',
      category: 'Nature & Family',
      requiresRsvp: true,
      parentRsvpStatus: 'Attending (2 adults)',
    ),
    PreschoolEvent(
      id: 'ev_2',
      title: 'Parent-Teacher Developmental Check-in',
      description: 'One-on-one 15-minute conference with Ms. Nethmi to discuss Amaya’s mid-term milestones.',
      dateTime: DateTime.now().add(const Duration(days: 8)),
      timeString: 'Next Thursday, 04:15 PM',
      location: 'Room 2B & Online Option',
      category: 'Conference',
      requiresRsvp: true,
      parentRsvpStatus: 'Confirmed',
    ),
    PreschoolEvent(
      id: 'ev_3',
      title: 'Preschool Annual Rhyme & Music Festival',
      description: 'An enchanting musical showcase by Little Explorers featuring percussion and percussion songs.',
      dateTime: DateTime.now().add(const Duration(days: 18)),
      timeString: 'Saturday, 10:00 AM - 12:30 PM',
      location: 'Grand Auditorium, SmartNest Campus',
      category: 'Celebration',
      requiresRsvp: true,
      parentRsvpStatus: 'Pending RSVP',
    ),
  ];

  // Fee Invoices
  final List<FeeInvoice> feeInvoices = [
    FeeInvoice(
      id: 'inv_101',
      invoiceNumber: 'SN-2026-T4-089',
      childId: 'child_1',
      title: 'Term 4 Preschool Tuition Fee',
      term: 'Fourth Term (Oct - Dec 2026)',
      amount: 280.00,
      dueDate: DateTime.now().subtract(const Duration(days: 10)),
      paidDate: DateTime.now().subtract(const Duration(days: 12)),
      status: PaymentStatus.paid,
      paymentMethod: 'Bank Transfer (Verified)',
      lineItems: ['Tuition Fee', 'Art & Craft Material Kit', 'Nursery Library Access'],
    ),
    FeeInvoice(
      id: 'inv_102',
      invoiceNumber: 'SN-2026-ML-114',
      childId: 'child_1',
      title: 'Organic Meal & Nutrition Plan',
      term: 'November 2026 Meal Service',
      amount: 65.00,
      dueDate: DateTime.now().add(const Duration(days: 5)),
      status: PaymentStatus.pending,
      paymentMethod: 'Online Card / Bank Transfer',
      lineItems: ['Morning Snack', 'Hot Organic Lunch', 'Fresh Fruit Tea'],
    ),
    FeeInvoice(
      id: 'inv_103',
      invoiceNumber: 'SN-2026-EX-042',
      childId: 'child_1',
      title: 'Botanical Garden Field Trip Bus & Pass',
      term: 'Special Event Transport',
      amount: 25.00,
      dueDate: DateTime.now().add(const Duration(days: 12)),
      status: PaymentStatus.pending,
      paymentMethod: 'Credit Card / Cash',
      lineItems: ['Charter Bus Seat', 'Safety Guide Escort', 'Botanical Kit'],
    ),
  ];

  // Home Activities Suggestions
  final List<HomeActivitySuggestion> homeActivities = const [
    HomeActivitySuggestion(
      id: 'ha_1',
      title: 'Nature Color Scavenger Hunt',
      timeToComplete: '20 mins',
      category: 'Outdoor & Sensory',
      description: 'Take a small basket outside and discover 3 things that are yellow, 3 green leaves, and 1 smooth pebble.',
      materialsNeeded: ['Small basket or cloth bag', 'Curious eyes!'],
      developmentalBenefit: 'Sharpens observational skills, categorization, and outdoor mindfulness.',
    ),
    HomeActivitySuggestion(
      id: 'ha_2',
      title: 'Sponge Stamp Butterfly Painting',
      timeToComplete: '25 mins',
      category: 'Creative Arts',
      description: 'Tie the center of a kitchen sponge with an elastic band to create butterfly wings. Dip in water paint and stamp on paper.',
      materialsNeeded: ['Dish sponge', 'Rubber band', 'Washable paints', 'Paper'],
      developmentalBenefit: 'Reinforces bilateral coordination and artistic self-expression.',
    ),
    HomeActivitySuggestion(
      id: 'ha_3',
      title: 'Counting Button Towers',
      timeToComplete: '15 mins',
      category: 'Early Math',
      description: 'Stack colorful large buttons or jar lids in towers of 1 to 5 while counting out loud.',
      materialsNeeded: ['Large buttons or plastic lids', 'Play mat'],
      developmentalBenefit: 'Builds number sense, one-to-one correspondence, and hand steadiness.',
    ),
  ];

  // Multi-date Activity Records for History Navigation
  List<ActivityModel> getActivitiesForDate(DateTime date, String childId) {
    final now = DateTime.now();
    final isToday = date.year == now.year && date.month == now.month && date.day == now.day;
    final isFuture = date.isAfter(DateTime(now.year, now.month, now.day, 23, 59, 59));

    if (isFuture) {
      // Future dates have no recorded activities yet
      return [];
    }

    if (isToday) {
      return dailyActivities.where((a) => a.childId == childId).toList();
    }

    // Yesterday's activities
    return [
      ActivityModel(
        id: 'act_y1',
        childId: childId,
        date: date,
        title: 'Morning Welcome Rug',
        category: 'Social',
        description: 'Greeting puzzle game and morning community song with classmates.',
        time: '8:30 AM',
        startTime: '8:30 AM',
        endTime: '9:00 AM',
        durationMinutes: 30,
        teacherNotes: 'Arrived happily and shared her soft toy with Leo during rug time.',
        mood: 'Happy',
        participationStatus: 'Full Participation',
        learningObjective: 'Promote active social welcoming and peer emotional connection.',
        skillsPracticed: const ['Communication', 'Sharing', 'Emotional Awareness'],
        learningDomains: const ['Social-Emotional'],
        tags: const ['Welcome', 'Puzzles'],
        iconName: 'sunny',
        illustrationEmoji: '☀️',
      ),
      ActivityModel(
        id: 'act_y2',
        childId: childId,
        date: date,
        title: 'Sensory Sand Castle Play',
        category: 'Creative',
        description: 'Building textured sandcastles with wooden molds and shells.',
        time: '9:30 AM',
        startTime: '9:30 AM',
        endTime: '10:30 AM',
        durationMinutes: 60,
        teacherNotes: 'Showed great persistence molding tall sand towers and decorating with shells.',
        mood: 'Excited',
        participationStatus: 'High Engagement',
        learningObjective: 'Enhance tactile sensory perception and hand-eye dexterity.',
        skillsPracticed: const ['Creativity', 'Motor development', 'Problem-solving'],
        learningDomains: const ['Fine Motor', 'Sensory Play'],
        tags: const ['Sand', 'Textures', 'Building'],
        iconName: 'beach_access',
        illustrationEmoji: '🏖️',
      ),
      ActivityModel(
        id: 'act_y3',
        childId: childId,
        date: date,
        title: 'Nature Herb Garden Walk',
        category: 'Physical',
        description: 'Exploring sensory herbs: lavender, mint, and sunflower seedling inspection.',
        time: '11:00 AM',
        startTime: '11:00 AM',
        endTime: '11:45 AM',
        durationMinutes: 45,
        teacherNotes: 'Curiously sniffed mint leaves and gently watered nursery pots.',
        mood: 'Calm',
        participationStatus: 'Curious & Active',
        learningObjective: 'Discover plant life, olfactory senses, and nature appreciation.',
        skillsPracticed: const ['Curiosity', 'Communication', 'Motor development'],
        learningDomains: const ['Nature Science', 'Gross Motor'],
        tags: const ['Gardening', 'Nature', 'Outdoor'],
        iconName: 'yard',
        illustrationEmoji: '🌿',
      ),
      ActivityModel(
        id: 'act_y4',
        childId: childId,
        date: date,
        title: 'Story & Nap Time',
        category: 'Rest',
        description: 'Peaceful rest with storybook reading and classical lullaby soundtrack.',
        time: '1:00 PM',
        startTime: '1:00 PM',
        endTime: '2:15 PM',
        durationMinutes: 75,
        teacherNotes: 'Slept soundly for over an hour and woke up energetic for snack time.',
        mood: 'Tired',
        participationStatus: 'Restful Sleep',
        learningObjective: 'Circadian restoration and healthy preschool wellness routine.',
        skillsPracticed: const ['Self-Regulation', 'Mindfulness'],
        learningDomains: const ['Wellness'],
        tags: const ['Nap', 'Rest', 'Music'],
        iconName: 'bedtime',
        illustrationEmoji: '💤',
      ),
      ActivityModel(
        id: 'act_y5',
        childId: childId,
        date: date,
        title: 'Number Blocks & Shape Sorting',
        category: 'Learning',
        description: 'Arranging wooden blocks into geometric patterns and counting sets of 5.',
        time: '2:30 PM',
        startTime: '2:30 PM',
        endTime: '3:15 PM',
        durationMinutes: 45,
        teacherNotes: 'Correctly identified triangles, squares, and counted up to 10 effortlessly.',
        mood: 'Happy',
        participationStatus: 'High Engagement',
        learningObjective: 'Early mathematical reasoning, shape recognition, and number sequences.',
        skillsPracticed: const ['Problem-solving', 'Motor development', 'Mathematics'],
        learningDomains: const ['Cognitive', 'Early Math'],
        tags: const ['Counting', 'Shapes', 'Blocks'],
        iconName: 'shapes',
        illustrationEmoji: '🔢',
      ),
    ];
  }

  // Daily Highlight for Selected Date
  DailyHighlightModel getDailyHighlight(DateTime date, String childId) {
    final now = DateTime.now();
    final isToday = date.year == now.year && date.month == now.month && date.day == now.day;

    if (isToday) {
      return DailyHighlightModel(
        id: 'dh_today',
        childId: childId,
        date: date,
        bestMoment: 'Creative Painting & Color Mixing Workshop',
        newSkillPracticed: 'Three-finger tripod brush grip & primary color naming',
        teacherObservation:
            'Amaya confidently identified five different colors during today\'s learning activity and shared her painting proudly!',
        illustrationEmoji: '🎨',
      );
    }

    return DailyHighlightModel(
      id: 'dh_past',
      childId: childId,
      date: date,
      bestMoment: 'Sensory Sand Castle Play & Garden Walk',
      newSkillPracticed: 'Shape classification & gentle plant care',
      teacherObservation:
          'Amaya demonstrated wonderful cooperation when building sand sculptures with her classmates.',
      illustrationEmoji: '🏖️',
    );
  }

  // Teacher Note for Today
  String get todayTeacherNote =>
      "Amaya did a wonderful job participating in today's painting activity! She explored blending primary colors with great delight and shared brushes generously with her classmates. 🎨";

  String get todayMoodSummary => "Bright & Cheerful ☀️";

  String get currentAttendanceStatus => "Checked in at 08:15 AM";
}
