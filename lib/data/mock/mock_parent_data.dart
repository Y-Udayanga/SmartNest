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
    const ActivityModel(
      id: 'act_1',
      childId: 'child_1',
      title: 'Morning Welcome & Free Discovery',
      category: 'Social-Emotional',
      description: 'Engaged with wooden building blocks and greeted friends cheerfully at the welcome rug.',
      time: '08:30 AM',
      durationMinutes: 45,
      teacherNotes: 'Amaya greeted everyone with a big smile and helped Oliver arrange animal figurines.',
      mood: 'Joyful & Welcoming',
      learningDomains: ['Social Communication', 'Spatial Reasoning'],
      tags: ['Greeting', 'Blocks', 'Cooperative Play'],
      iconName: 'sunny',
    ),
    const ActivityModel(
      id: 'act_2',
      childId: 'child_1',
      title: 'Circle Time: Storytelling & Rhymes',
      category: 'Language & Literacy',
      description: 'Listened to "The Very Hungry Caterpillar" and practiced counting fruits in sequence.',
      time: '09:20 AM',
      durationMinutes: 40,
      teacherNotes: 'Very articulate! She accurately identified strawberries and butterflies.',
      mood: 'Focused & Curious',
      learningDomains: ['Vocabulary', 'Number Sequences'],
      tags: ['Storytime', 'Counting', 'Phonics'],
      iconName: 'book',
    ),
    const ActivityModel(
      id: 'act_3',
      childId: 'child_1',
      title: 'Sensory Finger Painting & Color Blending',
      category: 'Creative Arts',
      description: 'Explored yellow and sky-blue water paint blending to discover vibrant spring greens.',
      time: '10:30 AM',
      durationMinutes: 50,
      teacherNotes: 'Loved feeling the sponge textures. Her painting of a sunny meadow is proudly displayed!',
      mood: 'Creative & Energetic',
      learningDomains: ['Fine Motor', 'Color Theory', 'Sensory Exploration'],
      tags: ['Painting', 'Colors', 'Textures'],
      iconName: 'palette',
    ),
    const ActivityModel(
      id: 'act_4',
      childId: 'child_1',
      title: 'Outdoor Garden & Obstacle Path',
      category: 'Gross Motor',
      description: 'Balance beam stepping stones, gentle climbing, and watering preschool herb pots.',
      time: '11:35 AM',
      durationMinutes: 45,
      teacherNotes: 'Balanced confidently along the pebble path and showed great balance.',
      mood: 'Energetic & Playful',
      learningDomains: ['Balance', 'Coordination', 'Nature Care'],
      tags: ['Outdoor', 'Gardening', 'Movement'],
      iconName: 'park',
    ),
    const ActivityModel(
      id: 'act_5',
      childId: 'child_1',
      title: 'Quiet Nap & Guided Relaxation',
      category: 'Rest & Wellness',
      description: 'Peaceful rest with gentle lullaby music and her personal cozy blanket.',
      time: '01:00 PM',
      durationMinutes: 75,
      teacherNotes: 'Fell asleep smoothly by 01:10 PM and woke up cheerful and refreshed.',
      mood: 'Calm & Peaceful',
      learningDomains: ['Self-Regulation', 'Rest'],
      tags: ['Nap Time', 'Recharge', 'Gentle Music'],
      iconName: 'bedtime',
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
      title: 'Storytelling & Expressive Vocabulary Surge',
      observation:
          'Amaya demonstrated enhanced verbal recall today, accurately explaining the life cycle of a caterpillar during circle time.',
      recommendation:
          'Ask her open-ended questions at bedtime: "What would happen if the caterpillar met a bumblebee?" to reinforce creative narrative sequencing.',
      developmentalDomain: 'Language & Speech Growth',
      iconEmoji: '🦋',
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

  // Teacher Note for Today
  String get todayTeacherNote =>
      "Amaya had such a joyful day! She generously shared her paint brushes with Oliver during art time and loved watering the sunflower seedlings in the preschool garden. She ate all of her lunch with enthusiasm! 🌸";

  String get todayMoodSummary => "Bright & Cheerful ☀️";

  String get currentAttendanceStatus => "Checked in at 08:15 AM";
}
