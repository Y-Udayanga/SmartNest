import 'package:flutter/material.dart';
import '../models/child_model.dart';
import '../models/activity_model.dart';
import '../models/attendance_model.dart';
import '../models/meal_model.dart';
import '../models/event_model.dart';
import '../models/payment_model.dart';
import '../models/ai_insight_model.dart';
import '../models/child_summary_model.dart';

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
      enrollmentDate: 'January 10, 2025',
      interests: ['Color Mixing & Art', 'Interactive Storytelling', 'Block Architecture', 'Garden Discovery'],
      favoriteActivities: ['Rainbow Color Mixing', 'Storytelling Puppet Show', 'Building Block Towers'],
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
      enrollmentDate: 'June 01, 2025',
      interests: ['Rhythmic Clapping', 'Soft Block Stacking', 'Animal Sounds', 'Bubble Play'],
      favoriteActivities: ['Water Play & Floating Ducks', 'Animal Sound Mimicry', 'Gentle Sand Play'],
    ),
  ];

  late String selectedChildId = children.first.id;

  ChildModel get currentChild =>
      children.firstWhere((c) => c.id == selectedChildId, orElse: () => children.first);

  void selectChild(String id) {
    selectedChildId = id;
  }

  // Attendance Records
  late final List<AttendanceRecord> attendanceHistory = _generateMockAttendanceHistory();

  // Calculated Attendance Rate for current month
  double get attendanceRatePercentage {
    return getMonthlyStats(DateTime.now(), selectedChildId).attendancePercentage;
  }

  // Get records for a specific month, sorted chronologically (newest first)
  List<AttendanceRecord> getAttendanceForMonth(DateTime month, String childId) {
    final list = attendanceHistory.where((a) =>
        a.childId == childId &&
        a.date.year == month.year &&
        a.date.month == month.month).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  // Get record for a single specific date
  AttendanceRecord? getAttendanceForDate(DateTime date, String childId) {
    try {
      return attendanceHistory.firstWhere((a) =>
          a.childId == childId &&
          a.date.year == date.year &&
          a.date.month == date.month &&
          a.date.day == date.day);
    } catch (_) {
      return null;
    }
  }

  // Calculate monthly stats from mock records
  MonthlyAttendanceStats getMonthlyStats(DateTime month, String childId) {
    final records = getAttendanceForMonth(month, childId);
    final present = records.where((r) => r.status == AttendanceStatus.present).length;
    final absent = records.where((r) => r.status == AttendanceStatus.absent).length;
    final late = records.where((r) => r.status == AttendanceStatus.lateArrival).length;
    final total = records.length;

    // Policy: late arrivals are counted as attended days; rate = attended / marked days
    final attended = present + late;
    final markedDays = attended + absent;
    final rate = markedDays > 0 ? (attended / markedDays) * 100.0 : 100.0;

    // Comparison to previous month
    final prevMonth = DateTime(month.year, month.month - 1, 1);
    final prevRecords = getAttendanceForMonth(prevMonth, childId);
    String comparison;
    if (prevRecords.isNotEmpty) {
      final prevPresent = prevRecords.where((r) => r.status == AttendanceStatus.present).length;
      final prevLate = prevRecords.where((r) => r.status == AttendanceStatus.lateArrival).length;
      final prevAbsent = prevRecords.where((r) => r.status == AttendanceStatus.absent).length;
      final prevMarked = prevPresent + prevLate + prevAbsent;
      final prevRate = prevMarked > 0 ? (prevPresent + prevLate) / prevMarked * 100.0 : 100.0;
      final diff = rate - prevRate;
      if (diff.abs() < 0.5) {
        comparison = 'Consistent vs last month';
      } else if (diff > 0) {
        comparison = '+${diff.toStringAsFixed(0)}% vs last month';
      } else {
        comparison = '${diff.toStringAsFixed(0)}% vs last month';
      }
    } else {
      comparison = 'First month of nursery tracking';
    }

    final child = children.firstWhere((c) => c.id == childId, orElse: () => currentChild);
    final firstName = child.name.split(' ').first;

    String encouragement;
    if (rate >= 90.0) {
      encouragement = 'Great consistency! $firstName attended ${rate.toStringAsFixed(0)}% of scheduled nursery days this month.';
    } else if (rate >= 80.0) {
      encouragement = 'Good steady participation! Regular attendance helps $firstName build strong classroom friendships.';
    } else {
      encouragement = 'Every school day counts! Consistent nursery attendance fosters joyful routines and curiosity.';
    }

    return MonthlyAttendanceStats(
      totalScheduledDays: total,
      daysPresent: present,
      daysAbsent: absent,
      lateArrivals: late,
      attendancePercentage: rate,
      comparisonToPreviousMonth: comparison,
      encouragementMessage: encouragement,
    );
  }

  static List<AttendanceRecord> _generateMockAttendanceHistory() {
    final List<AttendanceRecord> list = [];
    final now = DateTime.now();

    // Months to populate: current month, previous month, and 2 months ago
    final months = [
      DateTime(now.year, now.month, 1),
      DateTime(now.year, now.month - 1, 1),
      DateTime(now.year, now.month - 2, 1),
    ];

    for (int mIdx = 0; mIdx < months.length; mIdx++) {
      final mDate = months[mIdx];
      final daysInMonth = DateTime(mDate.year, mDate.month + 1, 0).day;
      final weekdays = <DateTime>[];
      for (int d = 1; d <= daysInMonth; d++) {
        final date = DateTime(mDate.year, mDate.month, d);
        if (date.weekday <= DateTime.friday) {
          weekdays.add(date);
        }
      }

      final monthPrefix = '${mDate.year}_${mDate.month}';
      // For month 0 (current): exactly 21 scheduled weekdays -> 18 Present, 2 Absent, 1 Late (90%)
      // For month 1 (prev): 20 scheduled weekdays -> 19 Present, 0 Absent, 1 Late (100%)
      // For month 2 (2 mos ago): 21 scheduled weekdays -> 18 Present, 2 Absent, 1 Late (90%)
      final targetCount = mIdx == 1 ? 20 : 21;
      final scheduledDays = weekdays.take(targetCount).toList();

      for (int i = 0; i < scheduledDays.length; i++) {
        final d = scheduledDays[i];
        if (mIdx == 0) {
          // Current Month
          if (i == 8) {
            // Late Arrival (1 day)
            list.add(AttendanceRecord(
              id: 'att_${monthPrefix}_c1_$i',
              childId: 'child_1',
              date: d,
              status: AttendanceStatus.lateArrival,
              checkInTime: '08:50 AM',
              checkOutTime: '03:30 PM',
              morningTemperatureCelsius: 36.4,
              checkedInBy: 'Mother (Mrs. Perera)',
              remarks: 'Late arrival due to dental check-up.',
              teacherNote: 'Amaya arrived smiling and happily joined the arts and coloring session.',
            ));
          } else if (i == 11) {
            // Absent (Day 1)
            list.add(AttendanceRecord(
              id: 'att_${monthPrefix}_c1_$i',
              childId: 'child_1',
              date: d,
              status: AttendanceStatus.absent,
              morningTemperatureCelsius: 37.8,
              absenceReason: 'Mild seasonal fever and pediatrician check-up.',
              teacherNote: 'Resting comfortably at home. Teacher Nethmi sent a story picture card.',
            ));
          } else if (i == 17) {
            // Absent (Day 2)
            list.add(AttendanceRecord(
              id: 'att_${monthPrefix}_c1_$i',
              childId: 'child_1',
              date: d,
              status: AttendanceStatus.absent,
              absenceReason: 'Family trip for grandparent milestone anniversary.',
              teacherNote: 'Approved excused family leave. Homework activities shared via parent portal.',
            ));
          } else {
            // Present (18 days)
            final checkInMin = 10 + (i % 14);
            final temp = 36.4 + (i % 4) * 0.1;
            list.add(AttendanceRecord(
              id: 'att_${monthPrefix}_c1_$i',
              childId: 'child_1',
              date: d,
              status: AttendanceStatus.present,
              checkInTime: '08:${checkInMin.toString().padLeft(2, '0')} AM',
              checkOutTime: '03:30 PM',
              morningTemperatureCelsius: double.parse(temp.toStringAsFixed(1)),
              checkedInBy: i % 2 == 0 ? 'Mother (Mrs. Perera)' : 'Father (Mr. Perera)',
              remarks: 'Healthy, joyful arrival. Participated actively in circle time.',
              teacherNote: 'Full engagement with classmates and energetic participation in outdoor play.',
            ));
          }
        } else if (mIdx == 1) {
          // Previous Month: 19 Present, 1 Late, 0 Absent (100% attendance rate)
          if (i == 7) {
            list.add(AttendanceRecord(
              id: 'att_${monthPrefix}_c1_$i',
              childId: 'child_1',
              date: d,
              status: AttendanceStatus.lateArrival,
              checkInTime: '08:45 AM',
              checkOutTime: '03:30 PM',
              morningTemperatureCelsius: 36.5,
              checkedInBy: 'Father (Mr. Perera)',
              remarks: 'Heavy rain traffic along main baseline road.',
              teacherNote: 'Amaya greeted teachers warmly and transitioned smoothly into reading corner.',
            ));
          } else {
            list.add(AttendanceRecord(
              id: 'att_${monthPrefix}_c1_$i',
              childId: 'child_1',
              date: d,
              status: AttendanceStatus.present,
              checkInTime: '08:15 AM',
              checkOutTime: '03:30 PM',
              morningTemperatureCelsius: 36.5,
              checkedInBy: 'Mother (Mrs. Perera)',
              remarks: 'Cheerful morning greeting. Eager to start preschool activities.',
              teacherNote: 'Demonstrated excellent collaborative spirit and vocabulary development.',
            ));
          }
        } else {
          // 2 Months Ago: 18 Present, 2 Absent, 1 Late
          if (i == 4) {
            list.add(AttendanceRecord(
              id: 'att_${monthPrefix}_c1_$i',
              childId: 'child_1',
              date: d,
              status: AttendanceStatus.absent,
              absenceReason: 'Mild stomach upset; advised home rest by doctor.',
              teacherNote: 'Excused sick leave. Rehydrated well and returned next day energized.',
            ));
          } else if (i == 13) {
            list.add(AttendanceRecord(
              id: 'att_${monthPrefix}_c1_$i',
              childId: 'child_1',
              date: d,
              status: AttendanceStatus.absent,
              absenceReason: 'Family wedding out of town.',
              teacherNote: 'Approved family excused absence.',
            ));
          } else if (i == 9) {
            list.add(AttendanceRecord(
              id: 'att_${monthPrefix}_c1_$i',
              childId: 'child_1',
              date: d,
              status: AttendanceStatus.lateArrival,
              checkInTime: '08:42 AM',
              checkOutTime: '03:30 PM',
              morningTemperatureCelsius: 36.6,
              checkedInBy: 'Father',
              remarks: 'Car battery delay at home.',
              teacherNote: 'Settled quickly with building blocks and peer puzzle challenge.',
            ));
          } else {
            list.add(AttendanceRecord(
              id: 'att_${monthPrefix}_c1_$i',
              childId: 'child_1',
              date: d,
              status: AttendanceStatus.present,
              checkInTime: '08:14 AM',
              checkOutTime: '03:30 PM',
              morningTemperatureCelsius: 36.6,
              checkedInBy: 'Mother',
              remarks: 'Enthusiastic and active throughout nursery hours.',
              teacherNote: 'Great curiosity during sensory science exploration.',
            ));
          }
        }
      }

      // CHILD 2 (Kael)
      for (int i = 0; i < scheduledDays.length; i++) {
        final d = scheduledDays[i];
        if (i == 14) {
          list.add(AttendanceRecord(
            id: 'att_${monthPrefix}_c2_$i',
            childId: 'child_2',
            date: d,
            status: AttendanceStatus.absent,
            absenceReason: 'Routine 2-year pediatric immunisation clinic.',
            teacherNote: 'Excused medical appointment. Kael is resting well at home.',
          ));
        } else if (i == 6) {
          list.add(AttendanceRecord(
            id: 'att_${monthPrefix}_c2_$i',
            childId: 'child_2',
            date: d,
            status: AttendanceStatus.lateArrival,
            checkInTime: '08:55 AM',
            checkOutTime: '03:20 PM',
            morningTemperatureCelsius: 36.5,
            checkedInBy: 'Mother',
            remarks: 'Morning delay getting shoes on.',
            teacherNote: 'Teacher Sarah welcomed Kael with his favorite plush puppy.',
          ));
        } else {
          list.add(AttendanceRecord(
            id: 'att_${monthPrefix}_c2_$i',
            childId: 'child_2',
            date: d,
            status: AttendanceStatus.present,
            checkInTime: '08:20 AM',
            checkOutTime: '03:20 PM',
            morningTemperatureCelsius: 36.6,
            checkedInBy: 'Mother (Mrs. Perera)',
            remarks: 'Happy, ate morning fruit snack well, loved playground sand.',
            teacherNote: 'High sensory engagement, positive peer play, and restful nap.',
          ));
        }
      }
    }

    return list;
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

  // Meals Data & Generator
  late final List<MealRecord> allMealRecords = _generateMockMeals();

  // Today's Meals getter for backward compatibility
  List<MealRecord> get todayMeals => getMealsForDate(DateTime.now(), selectedChildId);

  List<MealRecord> getMealsForDate(DateTime date, String childId) {
    return allMealRecords.where((m) =>
        m.childId == childId &&
        m.date.year == date.year &&
        m.date.month == date.month &&
        m.date.day == date.day).toList();
  }

  DailyNutritionSummary getDailyNutritionSummary(DateTime date, String childId) {
    final meals = getMealsForDate(date, childId);
    final totalWater = meals.fold<int>(0, (sum, m) => sum + m.waterIntakeMl);

    final Set<String> produce = {};
    final Set<String> groups = {};

    for (final meal in meals) {
      for (final item in meal.foodItems) {
        final lower = item.toLowerCase();
        if (lower.contains('banana') ||
            lower.contains('apple') ||
            lower.contains('papaya') ||
            lower.contains('broccoli') ||
            lower.contains('pumpkin') ||
            lower.contains('carrot') ||
            lower.contains('blueberry') ||
            lower.contains('watermelon') ||
            lower.contains('spinach') ||
            lower.contains('orange') ||
            lower.contains('strawberry') ||
            lower.contains('peas') ||
            lower.contains('corn') ||
            lower.contains('mango') ||
            lower.contains('pear') ||
            lower.contains('cucumber')) {
          produce.add(item.split('(').first.trim());
        }
      }
      groups.addAll(meal.foodGroups);
    }

    final child = children.firstWhere((c) => c.id == childId, orElse: () => currentChild);
    final name = child.name.split(' ').first;

    String observations;
    String appetite;
    if (meals.isEmpty) {
      observations = 'No meal logs recorded for this day. Nursery is in recess or weekend break.';
      appetite = 'Not Recorded';
    } else if (meals.any((m) => m.consumptionStatus == MealConsumptionStatus.notRecorded)) {
      observations = 'Upcoming scheduled nursery menu. Logs will be recorded after meal sessions.';
      appetite = 'Scheduled Menu';
    } else {
      observations = '$name demonstrated great table manners, chewed mindfully, and stayed well-hydrated throughout nursery activities.';
      appetite = 'High Appetite (Finished >85%)';
    }

    return DailyNutritionSummary(
      date: date,
      childId: childId,
      totalWaterMl: totalWater,
      fruitsAndVegetables: produce.toList(),
      foodGroupsOffered: groups.isNotEmpty ? groups.toList() : const ['Grains', 'Vegetables', 'Fruits', 'Protein'],
      eatingObservations: observations,
      mealsCount: meals.length,
      overallAppetite: appetite,
    );
  }

  DietaryProfile getDietaryProfile(String childId) {
    if (childId == 'child_2') {
      return const DietaryProfile(
        allergies: ['None declared'],
        dietaryRestrictions: ['Lactose sensitive (Oat milk alternative preferred)'],
        foodPreferences: [
          'Loves banana bites & avocado puree',
          'Soft steamed finger food',
          'Needs food cut into bite-sized cubes'
        ],
      );
    }
    return const DietaryProfile(
      allergies: ['Peanut sensitivity (mild)'],
      dietaryRestrictions: [
        'Halal / No Pork',
        'Mild nursery seasoning only',
      ],
      foodPreferences: [
        'Loves pumpkin dhal & warm cinnamon oatmeal',
        'Prefers peeled fruit slices',
        'Drinks water independently with child tumbler',
      ],
    );
  }

  TeacherMealObservation getTeacherMealObservation(DateTime date, String childId) {
    final child = children.firstWhere((c) => c.id == childId, orElse: () => currentChild);
    final isChild1 = childId == 'child_1';

    return TeacherMealObservation(
      teacherName: child.teacherName,
      teacherAvatarEmoji: isChild1 ? '👩‍🏫' : '👩‍🍼',
      teacherRole: isChild1 ? 'Lead Preschool Educator' : 'Toddler Care Specialist',
      date: date,
      comment: isChild1
          ? 'Amaya enjoyed the fruit salad and tried a new vegetable today! She ate her lunch enthusiastically and helped tidy her tray.'
          : 'Kael had a wonderful snack time! He ate his fruit puree independently and drank his water with teacher guidance.',
    );
  }

  List<HomeNutritionTip> getHomeNutritionTips() {
    return const [
      HomeNutritionTip(
        id: 'tip_1',
        title: 'Rainbow on the Plate',
        description: 'Try making colorful fruit shapes together during snack preparation to encourage vegetable discovery.',
        emoji: '🌈',
        category: 'Food Discovery',
      ),
      HomeNutritionTip(
        id: 'tip_2',
        title: 'Hydration Routine',
        description: 'Offer water in a special preschool tumbler with fun markers to track sips between active play sessions.',
        emoji: '💧',
        category: 'Hydration',
      ),
      HomeNutritionTip(
        id: 'tip_3',
        title: 'Tactile Exposure',
        description: 'Involving toddlers in washing fresh vegetables builds sensory confidence and reduces hesitation towards new textures.',
        emoji: '🥕',
        category: 'Sensory Eating',
      ),
      HomeNutritionTip(
        id: 'tip_4',
        title: 'Consistent Meal Rhythm',
        description: 'Predictable snack intervals help young children regulate natural hunger cues without mid-day fussiness.',
        emoji: '⏰',
        category: 'Healthy Routines',
      ),
    ];
  }

  static List<MealRecord> _generateMockMeals() {
    final List<MealRecord> list = [];
    final now = DateTime.now();

    // Generate for 5 past days, today, and tomorrow
    final dayOffsets = [0, -1, -2, -3, -4, 1];

    for (final offset in dayOffsets) {
      final date = DateTime(now.year, now.month, now.day).add(Duration(days: offset));
      final isFuture = offset > 0;
      final prefix = 'meal_${date.year}_${date.month}_${date.day}';

      // CHILD 1 (Amaya)
      if (offset == 0) {
        // Today
        list.addAll([
          MealRecord(
            id: '${prefix}_c1_1',
            childId: 'child_1',
            date: date,
            mealType: MealType.breakfast,
            time: '08:45 AM',
            foodItems: const ['Warm Cinnamon Oatmeal', 'Ripe Banana Slices', 'Warm Milk (150ml)'],
            foodDescription: 'Hearty whole rolled oats gently simmered with cinnamon and fresh banana slices.',
            illustrationEmoji: '🥣',
            consumptionStatus: MealConsumptionStatus.all,
            teacherNote: 'Cleaned her bowl with excitement and asked for more banana slices.',
            waterIntakeMl: 180,
            foodGroups: const ['Grains', 'Fruits', 'Dairy'],
          ),
          MealRecord(
            id: '${prefix}_c1_2',
            childId: 'child_1',
            date: date,
            mealType: MealType.morningSnack,
            time: '10:15 AM',
            foodItems: const ['Crisp Apple Wedges', 'Organic Cheddar Cubes'],
            foodDescription: 'Fresh local red apple slices served with mild cheddar cheese cubes.',
            illustrationEmoji: '🍎',
            consumptionStatus: MealConsumptionStatus.all,
            teacherNote: 'Chewed well and shared a friendly toast with classmate Maya.',
            waterIntakeMl: 150,
            foodGroups: const ['Fruits', 'Dairy'],
          ),
          MealRecord(
            id: '${prefix}_c1_3',
            childId: 'child_1',
            date: date,
            mealType: MealType.lunch,
            time: '12:15 PM',
            foodItems: const ['Steamed Jasmine Rice', 'Mild Pumpkin Dhal', 'Diced Grilled Chicken', 'Steamed Broccoli'],
            foodDescription: 'Balanced warm preschool platter with tender chicken breast and steamed vegetables.',
            illustrationEmoji: '🍛',
            consumptionStatus: MealConsumptionStatus.most,
            teacherNote: 'Loved the pumpkin dhal and ate all the chicken pieces. Tried a broccoli florets!',
            waterIntakeMl: 220,
            foodGroups: const ['Grains', 'Vegetables', 'Protein'],
          ),
          MealRecord(
            id: '${prefix}_c1_4',
            childId: 'child_1',
            date: date,
            mealType: MealType.afternoonSnack,
            time: '02:45 PM',
            foodItems: const ['Whole Grain Crackers', 'Fresh Papaya Spears'],
            foodDescription: 'Golden baked oat crackers paired with sweet tropical papaya slices.',
            illustrationEmoji: '🥪',
            consumptionStatus: MealConsumptionStatus.all,
            teacherNote: 'Enjoyed every bite after waking up from afternoon nap time.',
            waterIntakeMl: 160,
            foodGroups: const ['Grains', 'Fruits'],
          ),
        ]);
      } else if (offset == -1) {
        // Yesterday
        list.addAll([
          MealRecord(
            id: '${prefix}_c1_1',
            childId: 'child_1',
            date: date,
            mealType: MealType.breakfast,
            time: '08:45 AM',
            foodItems: const ['Whole Wheat Pancakes', 'Fresh Blueberries', 'Warm Milk (150ml)'],
            foodDescription: 'Fluffy whole wheat mini pancakes topped with antioxidant-rich blueberries.',
            illustrationEmoji: '🥞',
            consumptionStatus: MealConsumptionStatus.all,
            teacherNote: 'Loved picking up blueberries one by one.',
            waterIntakeMl: 170,
            foodGroups: const ['Grains', 'Fruits', 'Dairy'],
          ),
          MealRecord(
            id: '${prefix}_c1_2',
            childId: 'child_1',
            date: date,
            mealType: MealType.morningSnack,
            time: '10:15 AM',
            foodItems: const ['Watermelon Triangles', 'Roasted Chickpeas'],
            foodDescription: 'Refreshing chilled watermelon with soft baked mildly seasoned chickpeas.',
            illustrationEmoji: '🍉',
            consumptionStatus: MealConsumptionStatus.all,
            teacherNote: 'Very refreshing post-circle snack.',
            waterIntakeMl: 160,
            foodGroups: const ['Fruits', 'Protein'],
          ),
          MealRecord(
            id: '${prefix}_c1_3',
            childId: 'child_1',
            date: date,
            mealType: MealType.lunch,
            time: '12:15 PM',
            foodItems: const ['Whole Grain Pasta', 'Tomato Herb Sauce', 'Turkey Meatballs', 'Baby Spinach'],
            foodDescription: 'Fun spiral pasta tossed in mild garden tomato sauce with soft lean meatballs.',
            illustrationEmoji: '🍝',
            consumptionStatus: MealConsumptionStatus.most,
            teacherNote: 'Ate all meatballs enthusiastically and asked for second serving of pasta.',
            waterIntakeMl: 200,
            foodGroups: const ['Grains', 'Vegetables', 'Protein'],
          ),
          MealRecord(
            id: '${prefix}_c1_4',
            childId: 'child_1',
            date: date,
            mealType: MealType.afternoonSnack,
            time: '02:45 PM',
            foodItems: const ['Carrot & Cucumber Sticks', 'Creamy Hummus Dip'],
            foodDescription: 'Crunchy rainbow vegetable matchsticks with smooth protein-packed chickpea dip.',
            illustrationEmoji: '🥕',
            consumptionStatus: MealConsumptionStatus.some,
            teacherNote: 'Ate all carrots, dipped cucumber with curiosity.',
            waterIntakeMl: 150,
            foodGroups: const ['Vegetables', 'Protein'],
          ),
        ]);
      } else if (isFuture) {
        // Tomorrow / Scheduled Menu
        list.addAll([
          MealRecord(
            id: '${prefix}_c1_1',
            childId: 'child_1',
            date: date,
            mealType: MealType.breakfast,
            time: '08:45 AM',
            foodItems: const ['Chia Seed Pudding', 'Sweet Mango Cubes', 'Warm Milk (150ml)'],
            foodDescription: 'Creamy coconut-chia pudding with ripe local mango pieces.',
            illustrationEmoji: '🥭',
            consumptionStatus: MealConsumptionStatus.notRecorded,
            teacherNote: 'Scheduled preschool breakfast menu.',
            waterIntakeMl: 0,
            foodGroups: const ['Grains', 'Fruits', 'Dairy'],
          ),
          MealRecord(
            id: '${prefix}_c1_2',
            childId: 'child_1',
            date: date,
            mealType: MealType.morningSnack,
            time: '10:15 AM',
            foodItems: const ['Crispy Pear Slices', 'Puffed Rice Cakes'],
            foodDescription: 'Delicate sweet pear slices with light crispy rice snacks.',
            illustrationEmoji: '🍐',
            consumptionStatus: MealConsumptionStatus.notRecorded,
            teacherNote: 'Scheduled morning snack.',
            waterIntakeMl: 0,
            foodGroups: const ['Fruits', 'Grains'],
          ),
          MealRecord(
            id: '${prefix}_c1_3',
            childId: 'child_1',
            date: date,
            mealType: MealType.lunch,
            time: '12:15 PM',
            foodItems: const ['Red Rice Pilaf', 'Steamed Green Beans', 'Soft Braised Chicken', 'Sweet Carrot Mash'],
            foodDescription: 'Traditional wholesome Sri Lankan preschool rice plate.',
            illustrationEmoji: '🍛',
            consumptionStatus: MealConsumptionStatus.notRecorded,
            teacherNote: 'Scheduled preschool warm lunch.',
            waterIntakeMl: 0,
            foodGroups: const ['Grains', 'Vegetables', 'Protein'],
          ),
          MealRecord(
            id: '${prefix}_c1_4',
            childId: 'child_1',
            date: date,
            mealType: MealType.afternoonSnack,
            time: '02:45 PM',
            foodItems: const ['Baked Banana Muffin', 'Fresh Orange Wedges'],
            foodDescription: 'Nutritious low-sugar wholemeal banana muffin with citrus wedges.',
            illustrationEmoji: '🧁',
            consumptionStatus: MealConsumptionStatus.notRecorded,
            teacherNote: 'Scheduled afternoon snack.',
            waterIntakeMl: 0,
            foodGroups: const ['Grains', 'Fruits'],
          ),
        ]);
      } else {
        // Past days (-2, -3, -4)
        list.addAll([
          MealRecord(
            id: '${prefix}_c1_1',
            childId: 'child_1',
            date: date,
            mealType: MealType.breakfast,
            time: '08:45 AM',
            foodItems: const ['Scrambled Egg Cup', 'Avocado Toast Strip', 'Warm Milk (150ml)'],
            foodDescription: 'Soft fluffy scrambled eggs on wholemeal soldiers with healthy avocado.',
            illustrationEmoji: '🍳',
            consumptionStatus: MealConsumptionStatus.all,
            teacherNote: 'Enjoyed every bite of the avocado toast.',
            waterIntakeMl: 170,
            foodGroups: const ['Protein', 'Grains', 'Dairy'],
          ),
          MealRecord(
            id: '${prefix}_c1_2',
            childId: 'child_1',
            date: date,
            mealType: MealType.morningSnack,
            time: '10:15 AM',
            foodItems: const ['Fresh Strawberry Cups', 'Yogurt Drizzle'],
            foodDescription: 'Plump sweet strawberries served with dollop of plain Greek yogurt.',
            illustrationEmoji: '🍓',
            consumptionStatus: MealConsumptionStatus.all,
            teacherNote: 'Finished quickly and was smiling.',
            waterIntakeMl: 160,
            foodGroups: const ['Fruits', 'Dairy'],
          ),
          MealRecord(
            id: '${prefix}_c1_3',
            childId: 'child_1',
            date: date,
            mealType: MealType.lunch,
            time: '12:15 PM',
            foodItems: const ['Steamed Basmati Rice', 'Carrot Potato Stew', 'Steamed Fish Fillet', 'Green Peas'],
            foodDescription: 'Tender white fish fillet gently braised with carrots and peas.',
            illustrationEmoji: '🐟',
            consumptionStatus: MealConsumptionStatus.most,
            teacherNote: 'Good appetite; ate all the fish and stew.',
            waterIntakeMl: 210,
            foodGroups: const ['Grains', 'Vegetables', 'Protein'],
          ),
          MealRecord(
            id: '${prefix}_c1_4',
            childId: 'child_1',
            date: date,
            mealType: MealType.afternoonSnack,
            time: '02:45 PM',
            foodItems: const ['Oatmeal Raisin Cookie', 'Warm Milk'],
            foodDescription: 'Soft homemade preschool cookie made with rolled oats and raisins.',
            illustrationEmoji: '🍪',
            consumptionStatus: MealConsumptionStatus.all,
            teacherNote: 'Ate happily alongside friends.',
            waterIntakeMl: 150,
            foodGroups: const ['Grains', 'Dairy'],
          ),
        ]);
      }

      // CHILD 2 (Kael - Toddler Menu)
      list.addAll([
        MealRecord(
          id: '${prefix}_c2_1',
          childId: 'child_2',
          date: date,
          mealType: MealType.breakfast,
          time: '08:30 AM',
          foodItems: const ['Soft Banana Oat Mash', 'Warm Oat Milk (120ml)'],
          foodDescription: 'Smooth organic oat porridge naturally sweetened with mashed ripe banana.',
          illustrationEmoji: '🥣',
          consumptionStatus: isFuture ? MealConsumptionStatus.notRecorded : MealConsumptionStatus.all,
          teacherNote: isFuture ? null : 'Ate enthusiastically from teacher spoon.',
          waterIntakeMl: isFuture ? 0 : 120,
          foodGroups: const ['Grains', 'Fruits'],
        ),
        MealRecord(
          id: '${prefix}_c2_2',
          childId: 'child_2',
          date: date,
          mealType: MealType.morningSnack,
          time: '10:00 AM',
          foodItems: const ['Steamed Sweet Potato Bites', 'Watermelon Juice (100ml)'],
          foodDescription: 'Soft steamed golden sweet potato cut for toddler fingers.',
          illustrationEmoji: '🍠',
          consumptionStatus: isFuture ? MealConsumptionStatus.notRecorded : MealConsumptionStatus.all,
          teacherNote: isFuture ? null : 'Practiced pincer grip successfully.',
          waterIntakeMl: isFuture ? 0 : 100,
          foodGroups: const ['Vegetables', 'Fruits'],
        ),
        MealRecord(
          id: '${prefix}_c2_3',
          childId: 'child_2',
          date: date,
          mealType: MealType.lunch,
          time: '12:00 PM',
          foodItems: const ['Soft Rice & Lentil Khichdi', 'Shredded Chicken Broth', 'Pumpkin Puree'],
          foodDescription: 'Warm comforting mild khichdi ideal for 2-year old digestion.',
          illustrationEmoji: '🍲',
          consumptionStatus: isFuture ? MealConsumptionStatus.notRecorded : MealConsumptionStatus.most,
          teacherNote: isFuture ? null : 'Loved the pumpkin puree and drank broth.',
          waterIntakeMl: isFuture ? 0 : 180,
          foodGroups: const ['Grains', 'Protein', 'Vegetables'],
        ),
        MealRecord(
          id: '${prefix}_c2_4',
          childId: 'child_2',
          date: date,
          mealType: MealType.afternoonSnack,
          time: '02:30 PM',
          foodItems: const ['Avocado Puree Dip', 'Soft Rice Biscuit'],
          foodDescription: 'Creamy fresh avocado puree with gentle teething biscuit.',
          illustrationEmoji: '🥑',
          consumptionStatus: isFuture ? MealConsumptionStatus.notRecorded : MealConsumptionStatus.all,
          teacherNote: isFuture ? null : 'Chewed calmly and smiled after nap.',
          waterIntakeMl: isFuture ? 0 : 120,
          foodGroups: const ['Fruits', 'Grains'],
        ),
      ]);
    }

    return list;
  }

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
      title: 'Children\'s Art Exhibition & Showcase',
      description: 'A joyful gallery display of watercolor paintings, clay sculptures, and recycled crafts created by our preschool children.',
      dateTime: DateTime(DateTime.now().year, DateTime.now().month, 25, 10, 0),
      timeString: '10:00 AM - 01:00 PM',
      startTime: '10:00 AM',
      endTime: '01:00 PM',
      location: 'SmartNest Creative Gallery & Courtyard',
      venueDetails: 'Building A, Ground Floor & Shaded Garden',
      category: 'Celebrations',
      illustrationEmoji: '🎨',
      requiresRsvp: true,
      parentRsvpStatus: 'Going',
      reminderPreference: '1 day before',
      organizer: 'Preschool Art Department & Teachers',
      schedule: [
        '10:00 AM - Welcome & Ribbon Cutting Ceremony',
        '10:30 AM - Guided Gallery Walk with Children as Curators',
        '11:30 AM - Parent & Child Pottery Table Activity',
        '12:30 PM - Organic Juice & Berry Refreshments',
      ],
      materialsRequired: 'Camera or smartphone for family photos. Optional aprons for messy clay table.',
      parentInstructions: 'Parents and grandparents are encouraged to browse all rooms and write a praise note on their child\'s personal art board.',
    ),
    PreschoolEvent(
      id: 'ev_2',
      title: 'Parent–Teacher Developmental Check-in',
      description: 'One-on-one 15-minute conference with Ms. Nethmi to discuss developmental milestones, language progress, and classroom socialization.',
      dateTime: DateTime(DateTime.now().year, DateTime.now().month, 28, 16, 0),
      timeString: '04:00 PM - 05:30 PM',
      startTime: '04:00 PM',
      endTime: '05:30 PM',
      location: 'Room 2B (Sunflower Room) & Zoom',
      venueDetails: 'Sunflower Classroom or Online Video Meeting',
      category: 'Parent Meetings',
      illustrationEmoji: '📋',
      requiresRsvp: true,
      parentRsvpStatus: 'Going',
      reminderPreference: '2 hours before',
      organizer: 'Ms. Nethmi Perera (Lead Educator)',
      schedule: [
        '04:00 PM - Individual Parent Time Slots Begin (15 mins each)',
        '04:45 PM - Language & Social Skills Review',
        '05:15 PM - Home Learning Resource Packet Handout',
      ],
      materialsRequired: 'Amaya\'s developmental portfolio binder will be prepared for you.',
      parentInstructions: 'Please arrive 5 minutes before your booked time slot. The video link is accessible via notification if attending virtually.',
    ),
    PreschoolEvent(
      id: 'ev_3',
      title: 'Nature Exploration & Garden Day',
      description: 'Children and parents partner up for an interactive bug safari, herb sensory smelling, and sunflower seed planting.',
      dateTime: DateTime(DateTime.now().year, DateTime.now().month, 30, 9, 30),
      timeString: '09:30 AM - 12:00 PM',
      startTime: '09:30 AM',
      endTime: '12:00 PM',
      location: 'Preschool Botanical Garden & Orchard',
      venueDetails: 'Outdoor Green Lawn & Shaded Greenhouse',
      category: 'Educational Programs',
      illustrationEmoji: '🌿',
      requiresRsvp: true,
      parentRsvpStatus: 'Maybe',
      reminderPreference: '1 day before',
      organizer: 'Eco-Discovery Club & Nursery Faculty',
      schedule: [
        '09:30 AM - Welcome & Bug-Catcher Kit Handout',
        '10:00 AM - Garden Magnifying Glass Safari',
        '10:45 AM - Biodegradable Pot Sunflower Planting',
        '11:30 AM - Homemade Herbal Tea & Fruit Skewers',
      ],
      materialsRequired: 'Comfortable outdoor clothes, sun hat, sunscreen, and water bottle.',
      parentInstructions: 'Expect hands to get pleasantly muddy! Each child takes their potted sunflower seedling home.',
    ),
    PreschoolEvent(
      id: 'ev_4',
      title: 'Deepavali Festival of Lights Holiday',
      description: 'Preschool closed in observance of Deepavali holiday. Wishing all celebrating families peace, joy, and prosperity!',
      dateTime: DateTime(DateTime.now().year, DateTime.now().month, 31, 0, 0),
      timeString: 'All Day',
      startTime: 'All Day',
      endTime: 'All Day',
      location: 'SmartNest Campus (Closed)',
      venueDetails: 'Nursery Holiday Observance',
      category: 'Holidays',
      illustrationEmoji: '🪔',
      requiresRsvp: false,
      parentRsvpStatus: null,
      reminderPreference: 'None',
      organizer: 'SmartNest Administration',
      schedule: [
        'Full Day Nursery Holiday - Campus Closed',
      ],
      materialsRequired: 'No nursery requirements.',
      parentInstructions: 'Regular classroom sessions resume the following business day at 07:30 AM.',
    ),
    PreschoolEvent(
      id: 'ev_5',
      title: 'Storytelling Festival & Costume Parade',
      description: 'Dress up as favorite fairy tale or storybook animal characters! Puppet show performances, interactive guest authors, and reading circles.',
      dateTime: DateTime(DateTime.now().year, DateTime.now().month + (DateTime.now().month == 12 ? -11 : 1), 6, 9, 30),
      timeString: '09:30 AM - 12:00 PM',
      startTime: '09:30 AM',
      endTime: '12:00 PM',
      location: 'Main Auditorium & Library Lawn',
      venueDetails: 'Indoor Auditorium & Outdoor Reading Tents',
      category: 'Celebrations',
      illustrationEmoji: '📚',
      requiresRsvp: true,
      parentRsvpStatus: null,
      reminderPreference: '2 days before',
      organizer: 'Language & Literacy Committee',
      schedule: [
        '09:30 AM - Character Costume Parade across the Courtyard',
        '10:15 AM - Puppet Show: "The Curious Caterpillar"',
        '11:00 AM - Cozy Corner Story Reading Circles',
        '11:45 AM - Best Effort Certificate Ceremony',
      ],
      materialsRequired: 'Favorite storybook character costume (simple homemade costumes celebrated!).',
      parentInstructions: 'Parents are invited to dress up too or join the Cozy Corner circles as guest story readers.',
    ),
    PreschoolEvent(
      id: 'ev_6',
      title: 'Preschool Sports Day & Obstacle Course',
      description: 'Fun non-competitive obstacle courses, beanbag toss, relay games, and toddler dash focused on motor skills and teamwork.',
      dateTime: DateTime(DateTime.now().year, DateTime.now().month + (DateTime.now().month == 12 ? -11 : 1), 14, 8, 30),
      timeString: '08:30 AM - 11:30 AM',
      startTime: '08:30 AM',
      endTime: '11:30 AM',
      location: 'SmartNest Sports Field & Track',
      venueDetails: 'Main Athletic Grounds & Bleachers',
      category: 'School Events',
      illustrationEmoji: '🏃',
      requiresRsvp: true,
      parentRsvpStatus: 'Going',
      reminderPreference: '1 day before',
      organizer: 'Physical Movement & Health Team',
      schedule: [
        '08:30 AM - Marching Parade & Musical Warm-up',
        '09:00 AM - Age-Group Obstacle Relays & Parachute Fun',
        '10:00 AM - Fun Parent & Child Three-Legged Walk',
        '10:45 AM - Participation Medals for Every Child',
        '11:15 AM - Hydration & Watermelon Feast',
      ],
      materialsRequired: 'Nursery sports t-shirt, athletic shoes, labeled water flask, and sun hat.',
      parentInstructions: 'Every single child receives a golden ribbon! Please cheer passionately for all little athletes.',
    ),
    PreschoolEvent(
      id: 'ev_7',
      title: 'Annual Family Day & Picnic Carnival',
      description: 'Our premier annual community celebration! Interactive booths, bouncy obstacle course, acoustic music, and family picnic gathering.',
      dateTime: DateTime(DateTime.now().year, DateTime.now().month + (DateTime.now().month == 12 ? -11 : 1), 21, 10, 0),
      timeString: '10:00 AM - 02:00 PM',
      startTime: '10:00 AM',
      endTime: '02:00 PM',
      location: 'Preschool Central Lawn & Event Pavilion',
      venueDetails: 'Open-Air Lawn & Food Stalls Area',
      category: 'School Events',
      illustrationEmoji: '🎪',
      requiresRsvp: true,
      parentRsvpStatus: null,
      reminderPreference: '2 days before',
      organizer: 'SmartNest Parent-Teacher Association',
      schedule: [
        '10:00 AM - Carnival Booths & Bouncy Castle Open',
        '11:30 AM - Live Acoustic Children\'s Concert',
        '12:30 PM - Community Family Picnic',
        '01:30 PM - Lucky Draw & Grand Goodbye',
      ],
      materialsRequired: 'Picnic mat or folding chairs, reusable cups.',
      parentInstructions: 'Bring your home picnic basket or enjoy wholesome meals from parent volunteer food stalls.',
    ),
    PreschoolEvent(
      id: 'ev_8',
      title: 'Early STEM Discovery: Planetarium Walk',
      description: 'An inflatable mini-planetarium inside the nursery hall where toddlers gaze at twinkling stars, planets, and singing constellations.',
      dateTime: DateTime(DateTime.now().year, DateTime.now().month + (DateTime.now().month == 12 ? -11 : 1), 26, 10, 30),
      timeString: '10:30 AM - 12:30 PM',
      startTime: '10:30 AM',
      endTime: '12:30 PM',
      location: 'Discovery Hall (Mobile Planetarium Dome)',
      venueDetails: 'Auditorium Dome Zone',
      category: 'Educational Programs',
      illustrationEmoji: '🚀',
      requiresRsvp: true,
      parentRsvpStatus: 'Going',
      reminderPreference: '1 day before',
      organizer: 'Science & Exploration Discovery Lab',
      schedule: [
        '10:30 AM - Star Dome Entry & Starlight Visuals',
        '11:15 AM - Glow-in-the-dark Constellation Activity',
        '12:00 PM - Astronaut Explorer Certificate Handout',
      ],
      materialsRequired: 'Clean white socks for soft carpet dome interior.',
      parentInstructions: 'Gentle low-light environment designed specifically for preschool wonder and zero sensory overwhelm.',
    ),
  ];

  // Nursery Announcements
  final List<NurseryAnnouncement> nurseryAnnouncements = [
    NurseryAnnouncement(
      id: 'ann_1',
      title: 'Uniform Reminder: Sports Kit Every Thursday',
      summary: 'Children should wear nursery PE shorts and comfortable sneakers every Thursday for outdoor gym.',
      fullContent: 'Dear Parents, Thursday is our designated outdoor gymnastics and gross motor skills day. Please dress your child in the breathable SmartNest cotton sport shirt, yellow gym shorts, and non-slip athletic shoes. Please remember to label all caps and water bottles.',
      date: DateTime.now().subtract(const Duration(days: 1)),
      category: 'Uniform Reminder',
      isUrgent: false,
      iconEmoji: '👕',
    ),
    NurseryAnnouncement(
      id: 'ann_2',
      title: 'Holiday Notice: Deepavali Long Weekend',
      summary: 'Preschool will remain closed on Friday, Oct 31 for the Deepavali festival.',
      fullContent: 'Please note that SmartNest Preschool will be closed on Friday, October 31st for the Deepavali public holiday. Extended daycare and afternoon clubs will also pause. We reopen with bright smiles on Monday, November 3rd at 07:30 AM. Happy Deepavali to all families celebrating!',
      date: DateTime.now().subtract(const Duration(days: 2)),
      category: 'Holiday Notice',
      isUrgent: true,
      iconEmoji: '🪔',
    ),
    NurseryAnnouncement(
      id: 'ann_3',
      title: 'Special Activity: Recycled Materials Collection',
      summary: 'Please bring clean cardboard tubes and empty egg cartons for our upcoming recycled animal sculptures.',
      fullContent: 'For next week\'s Creative Hands workshop, our nursery classrooms are collecting clean, dry recyclables: cardboard toilet paper tubes, clean egg cartons, and colorful cereal boxes. A collection bin is located at the front reception desk. Thank you for supporting our eco-friendly art projects!',
      date: DateTime.now().subtract(const Duration(days: 4)),
      category: 'Special Activity Materials',
      isUrgent: false,
      iconEmoji: '📦',
    ),
    NurseryAnnouncement(
      id: 'ann_4',
      title: 'Parent Orientation: Term 4 Milestone Review',
      summary: 'Term 4 developmental guidelines and early phonics prep video recording is now accessible in the parent portal.',
      fullContent: 'Our early childhood specialists have released the Term 4 milestone overview video, covering phonemic awareness games, sensory counting, and emotional regulation techniques for 3-5 year olds. Check the parent portal or attend the live Q&A session with Ms. Nethmi.',
      date: DateTime.now().subtract(const Duration(days: 6)),
      category: 'Parent Orientation',
      isUrgent: false,
      iconEmoji: '🎓',
    ),
  ];

  // Event Helper Queries
  List<PreschoolEvent> getEventsForDate(DateTime date) {
    return upcomingEvents.where((ev) {
      return ev.dateTime.year == date.year &&
          ev.dateTime.month == date.month &&
          ev.dateTime.day == date.day;
    }).toList();
  }

  List<PreschoolEvent> getEventsForMonth(DateTime monthDate) {
    return upcomingEvents.where((ev) {
      return ev.dateTime.year == monthDate.year &&
          ev.dateTime.month == monthDate.month;
    }).toList();
  }

  List<PreschoolEvent> getFilteredEvents(String filter, DateTime? selectedDate, bool isCalendarView) {
    List<PreschoolEvent> list = upcomingEvents;

    if (isCalendarView && selectedDate != null) {
      list = getEventsForDate(selectedDate);
    }

    if (filter == 'All') return list;
    if (filter == 'Upcoming') {
      final now = DateTime.now();
      return list.where((ev) => ev.dateTime.isAfter(now.subtract(const Duration(hours: 12)))).toList();
    }
    if (filter == 'Meetings') {
      return list.where((ev) => ev.category == 'Parent Meetings').toList();
    }
    if (filter == 'Celebrations') {
      return list.where((ev) => ev.category == 'Celebrations').toList();
    }
    if (filter == 'Holidays') {
      return list.where((ev) => ev.category == 'Holidays').toList();
    }
    if (filter == 'Educational') {
      return list.where((ev) => ev.category == 'Educational Programs').toList();
    }
    if (filter == 'School Events') {
      return list.where((ev) => ev.category == 'School Events').toList();
    }
    return list;
  }

  // Fee Invoices (Sri Lankan Rupees - LKR)
  List<FeeInvoice> feeInvoices = [
    FeeInvoice(
      id: 'inv_1',
      invoiceNumber: 'SN-2026-INV-1102',
      childId: 'child_1',
      title: 'November 2026 Preschool Term Fee',
      term: 'Term 4 (November 2026)',
      amount: 28000.00,
      paidAmount: 0.00,
      dueDate: DateTime(2026, 11, 5),
      status: PaymentStatus.pending,
      paymentMethod: 'Online Card / Bank Transfer',
      items: const [
        FeeItem(title: 'Monthly Nursery Tuition', amount: 18000.00, category: 'Tuition'),
        FeeItem(title: 'Montessori & Activity Kit', amount: 3500.00, category: 'Activity'),
        FeeItem(title: 'Organic Meal & Snack Plan', amount: 4500.00, category: 'Meal'),
        FeeItem(title: 'Nursery Safe Transport (Zone B)', amount: 4000.00, category: 'Transport'),
        FeeItem(title: 'Early Bird Term Concession', amount: 2000.00, category: 'Discount', isDiscount: true),
      ],
      lineItems: const [
        'Monthly Tuition (Rs. 18,000.00)',
        'Activity Kit (Rs. 3,500.00)',
        'Organic Meals (Rs. 4,500.00)',
        'Transport (Rs. 4,000.00)',
        'Early Bird Concession (-Rs. 2,000.00)',
      ],
      notes: 'Monthly fee due on or before November 5, 2026. Sibling and early bird discount applied.',
    ),
    FeeInvoice(
      id: 'inv_2',
      invoiceNumber: 'SN-2026-INV-1001',
      childId: 'child_1',
      title: 'October 2026 Preschool Term Fee',
      term: 'Term 4 (October 2026)',
      amount: 28000.00,
      paidAmount: 28000.00,
      dueDate: DateTime(2026, 10, 5),
      paidDate: DateTime(2026, 10, 4, 10, 30),
      status: PaymentStatus.paid,
      paymentMethod: 'Commercial Bank Direct Transfer',
      items: const [
        FeeItem(title: 'Monthly Nursery Tuition', amount: 18000.00, category: 'Tuition'),
        FeeItem(title: 'Montessori & Activity Kit', amount: 3500.00, category: 'Activity'),
        FeeItem(title: 'Organic Meal & Snack Plan', amount: 4500.00, category: 'Meal'),
        FeeItem(title: 'Nursery Safe Transport (Zone B)', amount: 4000.00, category: 'Transport'),
        FeeItem(title: 'Early Bird Term Concession', amount: 2000.00, category: 'Discount', isDiscount: true),
      ],
      lineItems: const [
        'Monthly Tuition (Rs. 18,000.00)',
        'Activity Kit (Rs. 3,500.00)',
        'Organic Meals (Rs. 4,500.00)',
        'Transport (Rs. 4,000.00)',
        'Early Bird Concession (-Rs. 2,000.00)',
      ],
      notes: 'Payment received in full and verified by nursery accounts desk.',
    ),
    FeeInvoice(
      id: 'inv_3',
      invoiceNumber: 'SN-2026-INV-0901',
      childId: 'child_1',
      title: 'September 2026 Preschool Term Fee',
      term: 'Term 3 (September 2026)',
      amount: 28000.00,
      paidAmount: 28000.00,
      dueDate: DateTime(2026, 9, 5),
      paidDate: DateTime(2026, 9, 4, 14, 15),
      status: PaymentStatus.paid,
      paymentMethod: 'Online Visa Card (•••• 4022)',
      items: const [
        FeeItem(title: 'Monthly Nursery Tuition', amount: 18000.00, category: 'Tuition'),
        FeeItem(title: 'Montessori & Activity Kit', amount: 3500.00, category: 'Activity'),
        FeeItem(title: 'Organic Meal & Snack Plan', amount: 4500.00, category: 'Meal'),
        FeeItem(title: 'Nursery Safe Transport (Zone B)', amount: 4000.00, category: 'Transport'),
        FeeItem(title: 'Early Bird Term Concession', amount: 2000.00, category: 'Discount', isDiscount: true),
      ],
      lineItems: const [
        'Monthly Tuition (Rs. 18,000.00)',
        'Activity Kit (Rs. 3,500.00)',
        'Organic Meals (Rs. 4,500.00)',
        'Transport (Rs. 4,000.00)',
        'Early Bird Concession (-Rs. 2,000.00)',
      ],
      notes: 'Payment confirmed via SmartNest Parent App online gateway (demo).',
    ),
    FeeInvoice(
      id: 'inv_4',
      invoiceNumber: 'SN-2026-EX-004',
      childId: 'child_1',
      title: 'Botanical Garden Excursion & Science Kit',
      term: 'Special Activity (October 2026)',
      amount: 3500.00,
      paidAmount: 3500.00,
      dueDate: DateTime(2026, 10, 20),
      paidDate: DateTime(2026, 10, 18, 16, 45),
      status: PaymentStatus.paid,
      paymentMethod: 'Cash at Reception Desk',
      items: const [
        FeeItem(title: 'Botanical Garden Entry Pass', amount: 1500.00, category: 'Activity'),
        FeeItem(title: 'Charter A/C Bus Transport', amount: 1200.00, category: 'Transport'),
        FeeItem(title: 'Botanist Discovery Kit & Plant', amount: 800.00, category: 'Activity'),
      ],
      lineItems: const [
        'Garden Entry Pass (Rs. 1,500.00)',
        'Charter Bus Transport (Rs. 1,200.00)',
        'Botanist Discovery Kit (Rs. 800.00)',
      ],
      notes: 'Special event payment receipt #REC-EX-004 issued.',
    ),
    // Child 2 Invoices
    FeeInvoice(
      id: 'inv_toddler_1',
      invoiceNumber: 'SN-2026-INV-1103',
      childId: 'child_2',
      title: 'November 2026 Toddler Playgroup Fee',
      term: 'Term 4 (November 2026)',
      amount: 22000.00,
      paidAmount: 0.00,
      dueDate: DateTime(2026, 11, 5),
      status: PaymentStatus.pending,
      paymentMethod: 'Bank Transfer / Card',
      items: const [
        FeeItem(title: 'Toddler Playgroup Tuition', amount: 15000.00, category: 'Tuition'),
        FeeItem(title: 'Sensory Play Material Kit', amount: 3000.00, category: 'Activity'),
        FeeItem(title: 'Organic Toddler Meal Plan', amount: 4000.00, category: 'Meal'),
      ],
      lineItems: const [
        'Playgroup Tuition (Rs. 15,000.00)',
        'Sensory Play Kit (Rs. 3,000.00)',
        'Toddler Meals (Rs. 4,000.00)',
      ],
      notes: 'Toddler fee due November 5, 2026.',
    ),
  ];

  // Payment Transactions History (Chronological)
  List<PaymentTransaction> paymentTransactions = [
    PaymentTransaction(
      id: 'txn_1',
      reference: 'PAY-2026-OCT-8821',
      invoiceId: 'inv_2',
      invoiceNumber: 'SN-2026-INV-1001',
      childId: 'child_1',
      title: 'October 2026 Preschool Term Fee',
      amount: 28000.00,
      date: DateTime(2026, 10, 4, 10, 30),
      paymentMethod: 'Commercial Bank Direct Transfer',
      methodType: PaymentMethodType.bankTransfer,
      status: PaymentStatus.paid,
      receiptNumber: 'REC-SN-2026-1001',
      payerName: 'Kasun Perera',
      items: const [
        FeeItem(title: 'Monthly Nursery Tuition', amount: 18000.00, category: 'Tuition'),
        FeeItem(title: 'Montessori & Activity Kit', amount: 3500.00, category: 'Activity'),
        FeeItem(title: 'Organic Meal & Snack Plan', amount: 4500.00, category: 'Meal'),
        FeeItem(title: 'Nursery Safe Transport (Zone B)', amount: 4000.00, category: 'Transport'),
        FeeItem(title: 'Early Bird Term Concession', amount: 2000.00, category: 'Discount', isDiscount: true),
      ],
      notes: 'Payment verified and credited by nursery bursar.',
    ),
    PaymentTransaction(
      id: 'txn_2',
      reference: 'PAY-2026-OCT-8903',
      invoiceId: 'inv_4',
      invoiceNumber: 'SN-2026-EX-004',
      childId: 'child_1',
      title: 'Botanical Garden Excursion & Science Kit',
      amount: 3500.00,
      date: DateTime(2026, 10, 18, 16, 45),
      paymentMethod: 'Cash at Reception Desk',
      methodType: PaymentMethodType.cash,
      status: PaymentStatus.paid,
      receiptNumber: 'REC-SN-2026-004',
      payerName: 'Kasun Perera',
      items: const [
        FeeItem(title: 'Botanical Garden Entry Pass', amount: 1500.00, category: 'Activity'),
        FeeItem(title: 'Charter A/C Bus Transport', amount: 1200.00, category: 'Transport'),
        FeeItem(title: 'Botanist Discovery Kit & Plant', amount: 800.00, category: 'Activity'),
      ],
      notes: 'Manual cash receipt issued at front reception counter.',
    ),
    PaymentTransaction(
      id: 'txn_3',
      reference: 'PAY-2026-SEP-6743',
      invoiceId: 'inv_3',
      invoiceNumber: 'SN-2026-INV-0901',
      childId: 'child_1',
      title: 'September 2026 Preschool Term Fee',
      amount: 28000.00,
      date: DateTime(2026, 9, 4, 14, 15),
      paymentMethod: 'Online Visa Card (•••• 4022)',
      methodType: PaymentMethodType.creditDebitCard,
      status: PaymentStatus.paid,
      receiptNumber: 'REC-SN-2026-0901',
      payerName: 'Kasun Perera',
      items: const [
        FeeItem(title: 'Monthly Nursery Tuition', amount: 18000.00, category: 'Tuition'),
        FeeItem(title: 'Montessori & Activity Kit', amount: 3500.00, category: 'Activity'),
        FeeItem(title: 'Organic Meal & Snack Plan', amount: 4500.00, category: 'Meal'),
        FeeItem(title: 'Nursery Safe Transport (Zone B)', amount: 4000.00, category: 'Transport'),
        FeeItem(title: 'Early Bird Term Concession', amount: 2000.00, category: 'Discount', isDiscount: true),
      ],
      notes: 'Successful online payment confirmation #AUTH-78921.',
    ),
    PaymentTransaction(
      id: 'txn_4',
      reference: 'PAY-2026-AUG-5412',
      invoiceId: 'inv_aug',
      invoiceNumber: 'SN-2026-INV-0801',
      childId: 'child_1',
      title: 'August 2026 Preschool Term Fee',
      amount: 28000.00,
      date: DateTime(2026, 8, 3, 11, 0),
      paymentMethod: 'Sampath Bank CEFT',
      methodType: PaymentMethodType.bankTransfer,
      status: PaymentStatus.paid,
      receiptNumber: 'REC-SN-2026-0801',
      payerName: 'Kasun Perera',
      items: const [
        FeeItem(title: 'Monthly Nursery Tuition', amount: 18000.00, category: 'Tuition'),
        FeeItem(title: 'Montessori & Activity Kit', amount: 3500.00, category: 'Activity'),
        FeeItem(title: 'Organic Meal & Snack Plan', amount: 4500.00, category: 'Meal'),
        FeeItem(title: 'Nursery Safe Transport (Zone B)', amount: 4000.00, category: 'Transport'),
        FeeItem(title: 'Early Bird Term Concession', amount: 2000.00, category: 'Discount', isDiscount: true),
      ],
      notes: 'CEFT Ref: SB-2026-88912.',
    ),
    PaymentTransaction(
      id: 'txn_5',
      reference: 'PAY-2026-JUL-3991',
      invoiceId: 'inv_jul',
      invoiceNumber: 'SN-2026-INV-0701',
      childId: 'child_1',
      title: 'July 2026 Preschool Term Fee',
      amount: 26000.00,
      date: DateTime(2026, 7, 5, 9, 20),
      paymentMethod: 'FriMi Digital Wallet',
      methodType: PaymentMethodType.digitalWallet,
      status: PaymentStatus.paid,
      receiptNumber: 'REC-SN-2026-0701',
      payerName: 'Kasun Perera',
      items: const [
        FeeItem(title: 'Monthly Nursery Tuition', amount: 17000.00, category: 'Tuition'),
        FeeItem(title: 'Montessori & Activity Kit', amount: 3000.00, category: 'Activity'),
        FeeItem(title: 'Organic Meal & Snack Plan', amount: 4000.00, category: 'Meal'),
        FeeItem(title: 'Nursery Safe Transport (Zone B)', amount: 4000.00, category: 'Transport'),
        FeeItem(title: 'Early Bird Term Concession', amount: 2000.00, category: 'Discount', isDiscount: true),
      ],
      notes: 'FriMi Merchant TXN #FRM-99120.',
    ),
    PaymentTransaction(
      id: 'txn_6',
      reference: 'PEND-2026-NOV-9102',
      invoiceId: 'inv_1',
      invoiceNumber: 'SN-2026-INV-1102',
      childId: 'child_1',
      title: 'November 2026 Preschool Term Fee',
      amount: 28000.00,
      date: DateTime(2026, 11, 5),
      paymentMethod: 'Pending Payment',
      methodType: PaymentMethodType.creditDebitCard,
      status: PaymentStatus.pending,
      receiptNumber: 'UNPAID-PROFORMA',
      payerName: 'Kasun Perera',
      items: const [
        FeeItem(title: 'Monthly Nursery Tuition', amount: 18000.00, category: 'Tuition'),
        FeeItem(title: 'Montessori & Activity Kit', amount: 3500.00, category: 'Activity'),
        FeeItem(title: 'Organic Meal & Snack Plan', amount: 4500.00, category: 'Meal'),
        FeeItem(title: 'Nursery Safe Transport (Zone B)', amount: 4000.00, category: 'Transport'),
        FeeItem(title: 'Early Bird Term Concession', amount: 2000.00, category: 'Discount', isDiscount: true),
      ],
      notes: 'Upcoming invoice pending parent settlement.',
    ),
  ];

  // Helper Queries for Fees & Payments
  List<FeeInvoice> getFeeInvoicesForChild(String childId) {
    return feeInvoices.where((inv) => inv.childId == childId).toList();
  }

  List<PaymentTransaction> getPaymentTransactionsForChild(String childId) {
    return paymentTransactions.where((txn) => txn.childId == childId).toList();
  }

  FeeInvoice getCurrentFeeInvoice(String childId) {
    final list = getFeeInvoicesForChild(childId);
    return list.firstWhere(
      (inv) => inv.status == PaymentStatus.pending || inv.status == PaymentStatus.overdue,
      orElse: () => list.first,
    );
  }

  double getTotalFeesForChild(String childId) {
    return getFeeInvoicesForChild(childId).fold(0.0, (sum, inv) => sum + inv.amount);
  }

  double getTotalPaidForChild(String childId) {
    return getFeeInvoicesForChild(childId).fold(0.0, (sum, inv) => sum + inv.paidAmount);
  }

  double getOutstandingBalanceForChild(String childId) {
    return getFeeInvoicesForChild(childId).fold(0.0, (sum, inv) => sum + inv.outstandingAmount);
  }

  DateTime getNextDueDateForChild(String childId) {
    final pending = getFeeInvoicesForChild(childId)
        .where((inv) => inv.status == PaymentStatus.pending || inv.status == PaymentStatus.overdue)
        .toList();
    if (pending.isNotEmpty) {
      pending.sort((a, b) => a.dueDate.compareTo(b.dueDate));
      return pending.first.dueDate;
    }
    return DateTime.now().add(const Duration(days: 30));
  }

  List<MonthlyFinancialBarData> getMonthlyFinancialOverview(String childId) {
    return const [
      MonthlyFinancialBarData(monthLabel: 'Jul', billedAmount: 26000, paidAmount: 26000, outstandingAmount: 0),
      MonthlyFinancialBarData(monthLabel: 'Aug', billedAmount: 28000, paidAmount: 28000, outstandingAmount: 0),
      MonthlyFinancialBarData(monthLabel: 'Sep', billedAmount: 28000, paidAmount: 28000, outstandingAmount: 0),
      MonthlyFinancialBarData(monthLabel: 'Oct', billedAmount: 31500, paidAmount: 31500, outstandingAmount: 0),
      MonthlyFinancialBarData(monthLabel: 'Nov', billedAmount: 28000, paidAmount: 0, outstandingAmount: 28000),
    ];
  }

  void processDemoPayment(String invoiceId, double amount, String paymentMethod) {
    final idx = feeInvoices.indexWhere((inv) => inv.id == invoiceId);
    if (idx != -1) {
      final old = feeInvoices[idx];
      feeInvoices[idx] = old.copyWith(
        paidAmount: old.amount,
        status: PaymentStatus.paid,
        paidDate: DateTime.now(),
        paymentMethod: paymentMethod,
      );

      // Also create a confirmed transaction record
      final newTxn = PaymentTransaction(
        id: 'txn_demo_${DateTime.now().millisecondsSinceEpoch}',
        reference: 'PAY-2026-DEMO-${DateTime.now().millisecondsSinceEpoch % 10000}',
        invoiceId: old.id,
        invoiceNumber: old.invoiceNumber,
        childId: old.childId,
        title: old.title,
        amount: amount,
        date: DateTime.now(),
        paymentMethod: paymentMethod,
        status: PaymentStatus.paid,
        receiptNumber: 'REC-DEMO-${DateTime.now().millisecondsSinceEpoch % 10000}',
        payerName: 'Kasun Perera',
        items: old.items,
        notes: 'Simulated demo payment completed during this session.',
      );
      paymentTransactions.insert(0, newTxn);
    }
  }

  // Home Activities Suggestions
  final List<HomeActivitySuggestion> homeActivities = const [
    HomeActivitySuggestion(
      id: 'ha_1',
      title: 'Rainbow Color Sorting',
      category: 'Creativity',
      duration: '15 mins',
      difficulty: 'Easy',
      illustrationEmoji: '🌈',
      description: 'Arrange colorful sheets of paper and sort everyday toys into matching color islands.',
      ageRange: '3 - 5 yrs',
      recommendationReason: 'Amaya practiced identifying colors during painting today. Continue learning with a fun color-sorting game at home!',
      relatedClassroomSkill: 'Color Recognition & Visual Discrimination',
      materials: [
        'Colored construction paper (Red, Blue, Green, Yellow)',
        'Assorted colorful toys or building blocks',
        '4 small bowls or shallow baskets',
      ],
      instructions: [
        'Arrange the 4 sheets of colored paper across the living room rug.',
        'Show your child one toy and ask: "What color is this little block?"',
        'Encourage them to hop over and place the toy onto the matching paper sheet.',
        'Celebrate every placement with high-fives and name the colors together!',
      ],
      learningObjectives: [
        'Color recognition & sorting',
        'Visual discrimination',
        'Fine motor grasp and release',
      ],
      safetyNotes: 'Ensure toys are large enough to prevent choking hazards. Keep floor free from tripping items.',
      parentGuidance: 'Let your child set the pace. If a toy is placed on the wrong sheet, gently compare: "Does this look more like sunny yellow or sky blue?"',
    ),
    HomeActivitySuggestion(
      id: 'ha_2',
      title: 'Counting with Toys',
      category: 'Mathematics',
      duration: '15 mins',
      difficulty: 'Easy',
      illustrationEmoji: '🔢',
      description: 'Line up small animal figures or toy cars to practice one-to-one counting up to 5 and 10.',
      ageRange: '3 - 5 yrs',
      recommendationReason: 'Reinforces one-to-one counting practiced in today\'s morning circle session.',
      relatedClassroomSkill: 'One-to-One Number Correspondence',
      materials: [
        '5 to 10 small animal figurines or toy cars',
        'Index cards with numbers 1 to 5',
        'Soft play mat',
      ],
      instructions: [
        'Line up 5 toy animal friends on the mat in a row.',
        'Touch each toy gently together and count aloud: "1, 2, 3, 4, 5!"',
        'Place a number card next to each counted animal group.',
        'Hide one toy behind your back and playfully ask: "How many friends are left?"',
      ],
      learningObjectives: [
        'Number sequence (1-5)',
        'One-to-one correspondence',
        'Early subtraction awareness',
      ],
      safetyNotes: 'Use smooth toddler-safe toys without sharp detachable accessories.',
      parentGuidance: 'Keep counting conversational and casual. You can also count steps or fruit wedges at dinner.',
    ),
    HomeActivitySuggestion(
      id: 'ha_3',
      title: 'Paper Animal Craft',
      category: 'Creativity',
      duration: '20 mins',
      difficulty: 'Moderate',
      illustrationEmoji: '🦁',
      description: 'Tear colored paper strips and glue them around a paper plate to make a friendly lion mane.',
      ageRange: '3 - 5 yrs',
      recommendationReason: 'Builds upon Amaya\'s enthusiasm for paper tearing and tactile crafts in nursery arts.',
      relatedClassroomSkill: 'Bilateral Hand Coordination & Paper Craft',
      materials: [
        'Paper plates or plain cardboard circles',
        'Child-safe glue stick',
        'Yellow, orange, and brown paper strips',
        'Crayons or markers for drawing the face',
      ],
      instructions: [
        'Draw a smiling lion face in the center of the paper plate together.',
        'Let your child tear or snip colored paper strips into short pieces.',
        'Apply child-safe glue around the outer rim of the plate.',
        'Press the colorful paper strips all around the edge to create a magnificent fluffy lion mane!',
      ],
      learningObjectives: [
        'Bilateral hand coordination',
        'Tactile expression & creativity',
        'Finger muscle strength for future writing',
      ],
      safetyNotes: 'Use rounded blunt-tip child safety scissors and non-toxic washable glue.',
      parentGuidance: 'Tearing paper with both hands is excellent hand-muscle preparation for future pencil holding.',
    ),
    HomeActivitySuggestion(
      id: 'ha_4',
      title: 'Backyard Nature Hunt',
      category: 'Nature',
      duration: '20 mins',
      difficulty: 'Easy',
      illustrationEmoji: '🍃',
      description: 'Explore the garden or balcony with a collection basket to find leaves, twigs, and smooth pebbles.',
      ageRange: '2 - 5 yrs',
      recommendationReason: 'Suggested because Amaya loved observing garden plants during outdoor preschool playtime.',
      relatedClassroomSkill: 'Natural Inquiry & Outdoor Observation',
      materials: [
        'Small collection basket or cloth bag',
        'Magnifying glass (optional)',
        'Dry outdoor cloth for cleaning treasures',
      ],
      instructions: [
        'Walk into the garden or balcony with your collection basket.',
        'Look for 3 smooth green leaves, 2 dry brown leaves, and 1 interesting pebble.',
        'Touch the leaf surfaces and describe: "Is this soft, bumpy, or crisp?"',
        'Arrange the treasures on an outdoor table in order from smallest to biggest.',
      ],
      learningObjectives: [
        'Sensory texture awareness',
        'Nature appreciation & mindfulness',
        'Size comparison and ordering',
      ],
      safetyNotes: 'Avoid thorny shrubs or wild plants. Wash hands thoroughly with soap after outdoor play.',
      parentGuidance: 'Ask open-ended sensory questions: "What does this fresh green leaf smell like?"',
    ),
    HomeActivitySuggestion(
      id: 'ha_5',
      title: 'Storytelling Together',
      category: 'Language',
      duration: '15 mins',
      difficulty: 'Easy',
      illustrationEmoji: '📖',
      description: 'Read a favorite picture book together and pause to make silly prediction guesses.',
      ageRange: '2 - 5 yrs',
      recommendationReason: 'Expands expressive vocabulary and listening endurance from nursery circle time.',
      relatedClassroomSkill: 'Narrative Comprehension & Expressive Speech',
      materials: [
        '2 favorite picture storybooks',
        'Clean sock or finger puppet',
        'Cozy cushion corner',
      ],
      instructions: [
        'Cuddle together in a cozy reading corner with comfortable cushions.',
        'Read a familiar picture book and pause right before turning an exciting page.',
        'Ask your child: "What do you think the friendly puppy will do next?"',
        'Use a sock puppet to act out the character voices with silly sound effects.',
      ],
      learningObjectives: [
        'Narrative prediction & imagination',
        'Expressive vocabulary growth',
        'Active listening and parent bonding',
      ],
      safetyNotes: 'Ensure comfortable seating and gentle lighting for warm eye contact.',
      parentGuidance: 'Follow their imaginative leads—even if their story takes a funny unexpected detour!',
    ),
    HomeActivitySuggestion(
      id: 'ha_6',
      title: 'Shape Matching Kitchen Game',
      category: 'Mathematics',
      duration: '15 mins',
      difficulty: 'Easy',
      illustrationEmoji: '🔺',
      description: 'Match everyday household objects like jar lids and coasters onto drawn shape outlines.',
      ageRange: '3 - 5 yrs',
      recommendationReason: 'Reinforces geometric shape recognition explored in building block challenges.',
      relatedClassroomSkill: 'Geometric Spatial Recognition',
      materials: [
        'Cardboard outlines of Circle, Square, and Triangle',
        'Household items (plastic jar lids, square post-its, coaster)',
      ],
      instructions: [
        'Place the 3 large cardboard shapes on the table.',
        'Hand your child a round lid and ask: "Which shape friend looks round like this lid?"',
        'Place matching objects onto the corresponding shape outline.',
        'Trace the edges of the square with their pointer finger: "1, 2, 3, 4 straight sides!"',
      ],
      learningObjectives: [
        'Shape classification & naming',
        'Spatial awareness',
        'Fine motor finger tracing',
      ],
      safetyNotes: 'Only use unbreakable items like plastic lids, silicone coasters, and cardboard.',
      parentGuidance: 'Point out real-world shapes in your room: "Look, the wall clock is a circle, and the window is a square!"',
    ),
    HomeActivitySuggestion(
      id: 'ha_7',
      title: 'Musical Freeze Dance',
      category: 'Music',
      duration: '15 mins',
      difficulty: 'Easy',
      illustrationEmoji: '🎵',
      description: 'Dance to lively nursery music and freeze like statues when the music suddenly stops.',
      ageRange: '2 - 5 yrs',
      recommendationReason: 'Channels Amaya\'s vibrant musical rhythm and body coordination.',
      relatedClassroomSkill: 'Inhibitory Control & Gross Motor Balance',
      materials: [
        'Upbeat nursery music playlist',
        'Open living room rug space',
      ],
      instructions: [
        'Clear a safe open spot on the living room rug.',
        'Play lively preschool music and dance like birds, lions, or bouncy kangaroos.',
        'Suddenly pause the music and whisper: "Freeze like an ice statue!"',
        'Hold the still balance pose for 3 seconds before dancing again with joyful giggles.',
      ],
      learningObjectives: [
        'Auditory listening and reaction',
        'Impulse control and self-regulation',
        'Gross motor balance and spatial agility',
      ],
      safetyNotes: 'Remove slippery throw rugs, cables, and coffee tables with hard corners.',
      parentGuidance: 'Celebrate silly frozen statue faces! Freeze dance teaches self-regulation in a playful game.',
    ),
    HomeActivitySuggestion(
      id: 'ha_8',
      title: 'Memory Card Flip',
      category: 'Language',
      duration: '15 mins',
      difficulty: 'Moderate',
      illustrationEmoji: '🃏',
      description: 'Turn over matching picture cards to discover pairs while naming animals out loud.',
      ageRange: '3 - 5 yrs',
      recommendationReason: 'Strengthens short-term working memory and verbal naming.',
      relatedClassroomSkill: 'Working Memory & Visual Association',
      materials: [
        '3 to 6 pairs of matching animal picture cards',
      ],
      instructions: [
        'Start with just 3 matching pairs face down on the table.',
        'Take turns flipping two cards over and naming the illustrations aloud.',
        'If they match, keep the pair and clap: "A pair of friendly kittens!"',
        'If they don\'t match, flip them back over and try to remember their secret hiding spots.',
      ],
      learningObjectives: [
        'Visual working memory',
        'Turn-taking and patience',
        'Image-word vocabulary association',
      ],
      safetyNotes: 'Keep cards laminated or clean and dry.',
      parentGuidance: 'Start small with 3 pairs so your child experiences quick success and builds confidence.',
    ),
    HomeActivitySuggestion(
      id: 'ha_9',
      title: 'Sensory Water & Sponge Squeeze',
      category: 'Motor Skills',
      duration: '15 mins',
      difficulty: 'Easy',
      illustrationEmoji: '🧽',
      description: 'Transfer water between two bowls using a clean kitchen sponge to build finger strength.',
      ageRange: '2 - 4 yrs',
      recommendationReason: 'Develops finger grip strength needed for early preschool writing and holding cutlery.',
      relatedClassroomSkill: 'Pincer Strength & Hand Muscle Control',
      materials: [
        '2 plastic bowls (one with shallow warm water)',
        'Clean new kitchen sponge',
        'Dry bath towel to catch splashes',
      ],
      instructions: [
        'Place the two bowls side-by-side on top of the towel.',
        'Let your child dip the sponge into the water bowl until full.',
        'Transfer the sponge over to the empty bowl and squeeze tightly with both hands!',
        'Watch the water transfer drop by drop until the second bowl fills up.',
      ],
      learningObjectives: [
        'Hand arch and finger strength',
        'Sensory touch regulation',
        'Cause-and-effect understanding',
      ],
      safetyNotes: 'Use shallow lukewarm water. Keep floor towel in place to prevent slippery puddles.',
      parentGuidance: 'Squeezing sponges gives great tactile sensory feedback that calms energetic toddlers.',
    ),
    HomeActivitySuggestion(
      id: 'ha_10',
      title: 'Feeling Faces & Emotion Puppets',
      category: 'Social Skills',
      duration: '15 mins',
      difficulty: 'Easy',
      illustrationEmoji: '🎭',
      description: 'Draw happy, sad, and surprised faces on paper plates and talk about emotions together.',
      ageRange: '3 - 5 yrs',
      recommendationReason: 'Encourages emotional vocabulary and empathy practiced in preschool circle check-ins.',
      relatedClassroomSkill: 'Emotional Literacy & Empathy',
      materials: [
        '3 paper plates or paper circles',
        'Crayons or markers',
        'Craft sticks or wooden spoons',
      ],
      instructions: [
        'Draw 3 simple faces: Happy (big smile), Sad (gentle frown), Surprised (round O mouth).',
        'Tape craft sticks to make simple handheld emotion masks.',
        'Tell a mini scenario: "Teddy got a surprise birthday cupcake! Which face does Teddy make?"',
        'Hold up the happy mask and practice smiling eyes together in a mirror.',
      ],
      learningObjectives: [
        'Emotional identification and naming',
        'Empathy and perspective taking',
        'Healthy emotional expression',
      ],
      safetyNotes: 'Ensure smooth non-splinter craft sticks and non-toxic crayons.',
      parentGuidance: 'Validate all feelings: "It is okay to feel sad sometimes; taking a deep breath helps us feel calm."',
    ),
    HomeActivitySuggestion(
      id: 'ha_11',
      title: 'Kitchen Herb Scent Discovery',
      category: 'Nature',
      duration: '10 mins',
      difficulty: 'Easy',
      illustrationEmoji: '🌿',
      description: 'Explore the natural aromas of fresh mint, curry leaves, and lemon peels.',
      ageRange: '2 - 5 yrs',
      recommendationReason: 'Builds sensory curiosity and connects to healthy nursery meal exploration.',
      relatedClassroomSkill: 'Olfactory Sensory Discrimination',
      materials: [
        'Small sprigs of fresh mint, curry leaves, or coriander',
        'Small slice of fresh lemon peel',
        '3 small cups',
      ],
      instructions: [
        'Place the fresh herb leaves into 3 small cups on the counter.',
        'Gently crush a leaf between your fingers to release the natural aromatic oils.',
        'Invite your child to close their eyes and take a gentle sniff: "Does this smell fresh, sweet, or citrusy?"',
        'Guess which leaf belongs to the lemon peel!',
      ],
      learningObjectives: [
        'Olfactory sensory development',
        'Descriptive sensory vocabulary',
        'Curiosity about natural plants',
      ],
      safetyNotes: 'Only use edible culinary herbs. Wash fresh leaves before smelling.',
      parentGuidance: 'Sensory scent games stimulate brain pathways linked to memory and healthy food openness.',
    ),
    HomeActivitySuggestion(
      id: 'ha_12',
      title: 'Rhythm Clap & Rhyme Echo',
      category: 'Music',
      duration: '10 mins',
      difficulty: 'Easy',
      illustrationEmoji: '🥁',
      description: 'Clap catchy rhythm patterns and recite playful rhyming verses together.',
      ageRange: '2 - 5 yrs',
      recommendationReason: 'Reinforces phonological awareness and syllable rhythm coordination.',
      relatedClassroomSkill: 'Phonological Rhythm & Auditory Memory',
      materials: [
        'Your hands',
        '2 wooden spoons or a plastic container drum',
      ],
      instructions: [
        'Clap a simple two-beat rhythm: "Clap, clap!"',
        'Invite your child to echo the exact beat: "Clap, clap!"',
        'Add a silly rhyme: "Two little birds sitting in a tree, one named Amaya, one named Me!"',
        'Try whispering the rhythm very softly, then tapping like a thunderclap!',
      ],
      learningObjectives: [
        'Auditory rhythm processing',
        'Syllable awareness and phonics prep',
        'Bilateral hand clapping coordination',
      ],
      safetyNotes: 'Light wooden taps only.',
      parentGuidance: 'Varying between quiet whispers and energetic claps teaches auditory attention.',
    ),
  ];

  // Helper to fetch personalized AI recommendation for the current child
  HomeActivitySuggestion getFeaturedAiRecommendation(String childId) {
    if (childId == 'child_2') {
      return homeActivities.firstWhere(
        (a) => a.id == 'ha_9', // Sensory Water & Sponge Squeeze for toddler
        orElse: () => homeActivities.first,
      );
    }
    return homeActivities.firstWhere(
      (a) => a.id == 'ha_1', // Rainbow Color Sorting for Amaya
      orElse: () => homeActivities.first,
    );
  }

  List<HomeActivitySuggestion> getHomeActivitiesByCategory(String category) {
    if (category == 'All') return homeActivities;
    return homeActivities
        .where((a) => a.category.toLowerCase() == category.toLowerCase())
        .toList();
  }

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

  // --- CHILD SUMMARY SCREEN DATA HELPERS ---

  /// Calculates period statistics (attendance, meals, activities, home play, events)
  PeriodSummaryStats getChildSummaryStats(String childId, String period) {
    if (period == 'This Week') {
      final daysAttended = childId == 'child_1' ? 4 : 3;
      const totalPossible = 5;
      final rate = (daysAttended / totalPossible) * 100.0;
      return PeriodSummaryStats(
        period: period,
        daysAttended: daysAttended,
        totalPossibleDays: totalPossible,
        activitiesCount: childId == 'child_1' ? 12 : 9,
        mealsRecorded: childId == 'child_1' ? 16 : 12,
        homeActivitiesCount: childId == 'child_1' ? 4 : 2,
        upcomingEventsCount: 2,
        attendanceRate: rate,
      );
    } else if (period == 'Previous Month') {
      final now = DateTime.now();
      final prevMonthDate = DateTime(now.year, now.month - 1, 1);
      final stats = getMonthlyStats(prevMonthDate, childId);
      final attended = stats.daysPresent + stats.lateArrivals;
      return PeriodSummaryStats(
        period: period,
        daysAttended: attended > 0 ? attended : 19,
        totalPossibleDays: stats.totalScheduledDays > 0 ? stats.totalScheduledDays : 21,
        activitiesCount: childId == 'child_1' ? 38 : 30,
        mealsRecorded: childId == 'child_1' ? 58 : 48,
        homeActivitiesCount: childId == 'child_1' ? 12 : 8,
        upcomingEventsCount: 0,
        attendanceRate: stats.totalScheduledDays > 0 ? stats.attendancePercentage : 90.5,
      );
    } else {
      // Default: 'This Month'
      final now = DateTime.now();
      final stats = getMonthlyStats(now, childId);
      final attended = stats.daysPresent + stats.lateArrivals;
      final upcoming = upcomingEvents.where((e) => e.dateTime.isAfter(DateTime(now.year, now.month, now.day))).length;
      return PeriodSummaryStats(
        period: period,
        daysAttended: attended > 0 ? attended : 18,
        totalPossibleDays: stats.totalScheduledDays > 0 ? stats.totalScheduledDays : 20,
        activitiesCount: childId == 'child_1' ? 26 : 20,
        mealsRecorded: childId == 'child_1' ? 38 : 30,
        homeActivitiesCount: childId == 'child_1' ? 7 : 5,
        upcomingEventsCount: upcoming > 0 ? upcoming : 3,
        attendanceRate: stats.totalScheduledDays > 0 ? stats.attendancePercentage : 90.0,
      );
    }
  }

  /// Learning & Development areas with non-clinical strengths-based categories
  List<DevelopmentMilestone> getDevelopmentMilestones(String childId) {
    if (childId == 'child_2') {
      return const [
        DevelopmentMilestone(
          domain: 'Communication',
          levelLabel: 'Showing Confidence',
          description: 'Uses 2-3 word phrases to express choices and repeats animal sounds with joy.',
          icon: Icons.chat_bubble_outline_rounded,
          progressRatio: 0.85,
          themeColor: Color(0xFF4A90E2),
        ),
        DevelopmentMilestone(
          domain: 'Creativity',
          levelLabel: 'Showing Confidence',
          description: 'Delights in tactile squishy toys, water splash play, and finger paint textures.',
          icon: Icons.palette_outlined,
          progressRatio: 0.88,
          themeColor: Color(0xFFFF9E7D),
        ),
        DevelopmentMilestone(
          domain: 'Social Interaction',
          levelLabel: 'Practicing',
          description: 'Plays alongside peers peacefully and waves goodbye enthusiastically during circle time.',
          icon: Icons.people_outline_rounded,
          progressRatio: 0.70,
          themeColor: Color(0xFF55B990),
        ),
        DevelopmentMilestone(
          domain: 'Motor Skills',
          levelLabel: 'Showing Confidence',
          description: 'Walks backwards, kicks lightweight foam balls, and dances to morning nursery rhymes.',
          icon: Icons.pan_tool_outlined,
          progressRatio: 0.90,
          themeColor: Color(0xFF9C77D9),
        ),
        DevelopmentMilestone(
          domain: 'Early Numeracy',
          levelLabel: 'Practicing',
          description: 'Stacks 4-5 large soft blocks and drops shapes into matching colored buckets.',
          icon: Icons.format_list_numbered_rounded,
          progressRatio: 0.65,
          themeColor: Color(0xFFF5A623),
        ),
        DevelopmentMilestone(
          domain: 'Problem-Solving',
          levelLabel: 'Exploring',
          description: 'Searches for hidden soft toys and tries multiple angles to pull open velcro flaps.',
          icon: Icons.lightbulb_outline_rounded,
          progressRatio: 0.60,
          themeColor: Color(0xFF2E86DE),
        ),
      ];
    }

    return const [
      DevelopmentMilestone(
        domain: 'Communication',
        levelLabel: 'Showing Confidence',
        description: 'Expresses needs clearly, asks curious questions during story circle, and tells mini-stories.',
        icon: Icons.chat_bubble_outline_rounded,
        progressRatio: 0.92,
        themeColor: Color(0xFF4A90E2),
      ),
      DevelopmentMilestone(
        domain: 'Creativity',
        levelLabel: 'Showing Confidence',
        description: 'Enjoys experimenting with primary color blending, leaf stamping, and imaginative play.',
        icon: Icons.palette_outlined,
        progressRatio: 0.90,
        themeColor: Color(0xFFFF9E7D),
      ),
      DevelopmentMilestone(
        domain: 'Social Interaction',
        levelLabel: 'Practicing',
        description: 'Demonstrates sharing during building-block sessions and takes turns patiently in group games.',
        icon: Icons.people_outline_rounded,
        progressRatio: 0.78,
        themeColor: Color(0xFF55B990),
      ),
      DevelopmentMilestone(
        domain: 'Motor Skills',
        levelLabel: 'Showing Confidence',
        description: 'Exhibits steady tripod brush grip, precision with safety scissors, and active playground balance.',
        icon: Icons.pan_tool_outlined,
        progressRatio: 0.88,
        themeColor: Color(0xFF9C77D9),
      ),
      DevelopmentMilestone(
        domain: 'Early Numeracy',
        levelLabel: 'Practicing',
        description: 'Recognizes counts from 1 to 10, identifies geometric shapes, and pairs objects by color.',
        icon: Icons.format_list_numbered_rounded,
        progressRatio: 0.75,
        themeColor: Color(0xFFF5A623),
      ),
      DevelopmentMilestone(
        domain: 'Problem-Solving',
        levelLabel: 'Exploring',
        description: 'Persists with 12-piece jigsaw puzzles and tests different block foundations before building.',
        icon: Icons.lightbulb_outline_rounded,
        progressRatio: 0.70,
        themeColor: Color(0xFF2E86DE),
      ),
    ];
  }

  /// Teacher's encouraging journey summary
  TeacherJourneyFeedback getTeacherJourneyFeedback(String childId, String period) {
    if (childId == 'child_2') {
      return TeacherJourneyFeedback(
        teacherName: 'Ms. Sarah',
        teacherRole: 'Lead Toddler Educator',
        reportingDate: period == 'This Week' ? 'October 24, 2026' : (period == 'Previous Month' ? 'September 2026' : 'October 2026'),
        positiveObservation:
            'Kael had a joyful week engaging in nursery rhymes and soft block tower building. He smiles warmly during snack time and loves exploring water beads with his hands.',
        skillsToPractice:
            'Encouraging simple two-word requests ("more water", "help please") and practicing gentle toy handoffs.',
        parentGuidance:
            'Sing action songs at home like "Wheels on the Bus" and ask Kael to point to wheels, doors, and wipers to reinforce sound-action associations.',
      );
    }

    return TeacherJourneyFeedback(
      teacherName: 'Ms. Nethmi',
      teacherRole: 'Lead Preschool Educator',
      reportingDate: period == 'This Week' ? 'October 24, 2026' : (period == 'Previous Month' ? 'September 2026' : 'October 2026'),
      positiveObservation:
          'Amaya has been participating enthusiastically in group storytelling and collaborative painting. She consistently shares craft materials with peers and displays keen curiosity.',
      skillsToPractice:
          'Continuing two-handed rhythm clapping and fine-motor scissor cutting along guided curved paper lines.',
      parentGuidance:
          'Spend 10 minutes at bedtime asking open-ended questions like "What do you think the squirrel will do next?" to nurture her expressive narrative vocabulary.',
    );
  }

  /// AI Learning Insight summary connecting classroom observations to home play
  AiLearningInsightSummary getChildAiLearningInsight(String childId) {
    if (childId == 'child_2') {
      return const AiLearningInsightSummary(
        observedInterest: 'Rhythmic Music & Animal Sound Mimicry',
        supportingClassroomActivity: 'Morning Circle Drumming & Animal Song Parade',
        recommendedHomeActivity: 'Living Room Musical Shaker & Animal March',
        suggestedActivityId: 'ha_4',
        rationale:
            'Kael showed sustained focus (12 mins) during morning percussion songs. Crafting a simple rice-bottle shaker at home reinforces auditory rhythm and gross motor clapping.',
        continuitySkill: 'Auditory rhythm, bilateral hand clapping, and speech sound imitation',
      );
    }

    return const AiLearningInsightSummary(
      observedInterest: 'Expressive Arts & Primary Color Exploration',
      supportingClassroomActivity: 'Rainbow Palette Painting & Primary Color Blending',
      recommendedHomeActivity: 'Living Room Nature Leaf Rubbing & Color Sorting',
      suggestedActivityId: 'ha_1',
      rationale:
          'Amaya demonstrated sustained engagement with brushwork and color naming. Collecting textured garden leaves and rubbing crayons at home links classroom art with natural textures.',
      continuitySkill: 'Fine motor tripod grip, color taxonomy, and sensory descriptive vocabulary',
    );
  }

  /// 2-3 home recommendations matching child's profile
  List<HomeActivitySuggestion> getSummaryRecommendedActivities(String childId) {
    if (childId == 'child_2') {
      return homeActivities.where((a) => a.id == 'ha_4' || a.id == 'ha_3' || a.id == 'ha_6').toList();
    }
    return homeActivities.where((a) => a.id == 'ha_1' || a.id == 'ha_2' || a.id == 'ha_5').toList();
  }
}
