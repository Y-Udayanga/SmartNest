import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Status of a lesson plan.
enum LessonPlanStatus {
  draft,
  planned,
  completed,
  cancelled;

  String get label {
    switch (this) {
      case LessonPlanStatus.draft:
        return 'Draft';
      case LessonPlanStatus.planned:
        return 'Planned';
      case LessonPlanStatus.completed:
        return 'Completed';
      case LessonPlanStatus.cancelled:
        return 'Cancelled';
    }
  }

  Color get color {
    switch (this) {
      case LessonPlanStatus.draft:
        return AppColors.textSecondary;
      case LessonPlanStatus.planned:
        return AppColors.skyBlueDark;
      case LessonPlanStatus.completed:
        return AppColors.mintGreenDark;
      case LessonPlanStatus.cancelled:
        return AppColors.error;
    }
  }

  Color get backgroundColor {
    switch (this) {
      case LessonPlanStatus.draft:
        return const Color(0xFFF1F5F9);
      case LessonPlanStatus.planned:
        return AppColors.skyBlueLight;
      case LessonPlanStatus.completed:
        return AppColors.mintGreenLight;
      case LessonPlanStatus.cancelled:
        return AppColors.peachLight;
    }
  }

  static LessonPlanStatus fromString(String status) {
    switch (status.toLowerCase()) {
      case 'draft':
        return LessonPlanStatus.draft;
      case 'planned':
      case 'active':
      case 'active today':
      case 'ready for review':
        return LessonPlanStatus.planned;
      case 'completed':
        return LessonPlanStatus.completed;
      case 'cancelled':
        return LessonPlanStatus.cancelled;
      default:
        return LessonPlanStatus.planned;
    }
  }
}

/// Learning categories for preschool lesson plans.
class LessonPlanCategoryInfo {
  final String name;
  final String emoji;
  final IconData icon;
  final Color color;
  final Color backgroundColor;

  const LessonPlanCategoryInfo({
    required this.name,
    required this.emoji,
    required this.icon,
    required this.color,
    required this.backgroundColor,
  });

  static const List<LessonPlanCategoryInfo> allCategories = [
    LessonPlanCategoryInfo(
      name: 'Language',
      emoji: '🔤',
      icon: Icons.menu_book_rounded,
      color: AppColors.skyBlueDark,
      backgroundColor: AppColors.skyBlueLight,
    ),
    LessonPlanCategoryInfo(
      name: 'Early Mathematics',
      emoji: '🔢',
      icon: Icons.calculate_rounded,
      color: AppColors.yellowDark,
      backgroundColor: AppColors.yellowLight,
    ),
    LessonPlanCategoryInfo(
      name: 'Arts & Crafts',
      emoji: '🎨',
      icon: Icons.palette_rounded,
      color: AppColors.lavenderDark,
      backgroundColor: AppColors.lavenderLight,
    ),
    LessonPlanCategoryInfo(
      name: 'Music',
      emoji: '🎵',
      icon: Icons.music_note_rounded,
      color: AppColors.mintGreenDark,
      backgroundColor: AppColors.mintGreenLight,
    ),
    LessonPlanCategoryInfo(
      name: 'Nature',
      emoji: '🌿',
      icon: Icons.park_rounded,
      color: AppColors.mintGreenDark,
      backgroundColor: AppColors.mintGreenLight,
    ),
    LessonPlanCategoryInfo(
      name: 'Physical Development',
      emoji: '🏃',
      icon: Icons.directions_run_rounded,
      color: AppColors.peachDark,
      backgroundColor: AppColors.peachLight,
    ),
    LessonPlanCategoryInfo(
      name: 'Social Learning',
      emoji: '🤝',
      icon: Icons.people_alt_rounded,
      color: AppColors.skyBlueDark,
      backgroundColor: AppColors.skyBlueLight,
    ),
    LessonPlanCategoryInfo(
      name: 'Sensory Play',
      emoji: '🫧',
      icon: Icons.bubble_chart_rounded,
      color: AppColors.lavenderDark,
      backgroundColor: AppColors.lavenderLight,
    ),
  ];

  static LessonPlanCategoryInfo getCategoryInfo(String categoryName) {
    return allCategories.firstWhere(
      (c) => c.name.toLowerCase() == categoryName.toLowerCase(),
      orElse: () => allCategories.first,
    );
  }
}

/// Reusable template for quick lesson plan creation.
class LessonPlanTemplate {
  final String templateName;
  final String title;
  final String category;
  final String emoji;
  final String theme;
  final String objective;
  final List<String> materials;
  final String teachingMethod;
  final List<String> stepActivities;
  final int durationMinutes;
  final String teacherNotes;

  const LessonPlanTemplate({
    required this.templateName,
    required this.title,
    required this.category,
    required this.emoji,
    required this.theme,
    required this.objective,
    required this.materials,
    required this.teachingMethod,
    required this.stepActivities,
    required this.durationMinutes,
    required this.teacherNotes,
  });

  static const List<LessonPlanTemplate> allTemplates = [
    LessonPlanTemplate(
      templateName: 'Alphabet Recognition',
      title: 'Alphabet Phonics & Letter Tracing',
      category: 'Language',
      emoji: '🔤',
      theme: 'Phonics & Emergent Literacy',
      objective: 'Recognize letters A, B, and C through tactile sandpaper cards and matching games.',
      materials: [
        'Sandpaper letters',
        'Finger paint cards',
        'Alphabet shakers',
        'Picture flashcards',
      ],
      teachingMethod: 'Interactive Phonics Circle & Guided Tactile Tracing',
      stepActivities: [
        'Gather in morning circle and sing alphabet welcome rhyme',
        'Trace textured sandpaper letters with fingers while voicing phonemes',
        'Treasure hunt: Match animal figurines to corresponding sound cards',
        'Closing celebratory round with positive verbal encouragement',
      ],
      durationMinutes: 40,
      teacherNotes: 'Encourage pincer grasp on sandpaper edges. Allow children to model letter sounds for peers.',
    ),
    LessonPlanTemplate(
      templateName: 'Numbers 1–10',
      title: 'Counting Starfish & Number Mats',
      category: 'Early Mathematics',
      emoji: '🔢',
      theme: 'Counting & One-to-One Correspondence',
      objective: 'Count 1 to 10 with confidence using textured felt starfish counters.',
      materials: [
        'Starfish felt counters',
        'Number matching mats',
        'Wooden tally blocks',
      ],
      teachingMethod: 'Hands-on Manipulatives & Rhythmic Counting Rhyme',
      stepActivities: [
        'Clap and count together aloud from 1 to 10',
        'Distribute 10 starfish counters to each child or pair',
        'Match counters to corresponding printed numerals on floor mats',
        'Review tally results with cheerful group applause',
      ],
      durationMinutes: 35,
      teacherNotes: 'Pair children with varying counting confidence to foster peer scaffolding.',
    ),
    LessonPlanTemplate(
      templateName: 'Shape Matching',
      title: 'Classroom Shape Hunt & Geometric Sorting',
      category: 'Early Mathematics',
      emoji: '🔺',
      theme: 'Geometric Shapes in Real Life',
      objective: 'Identify circles, squares, and triangles in everyday classroom objects.',
      materials: [
        'Geometric shape cards',
        'Color-coded sorting bins',
        'Foam cutout shapes',
      ],
      teachingMethod: 'Active Guided Classroom Exploration & Categorization',
      stepActivities: [
        'Introduce circle, square, and triangle shape cards in circle',
        'Give each child a shape badge to search for in the classroom',
        'Sort discovered objects into corresponding labeled bins',
        'Recap discovered shapes and display findings on shelf',
      ],
      durationMinutes: 40,
      teacherNotes:
          'Demonstrate how wheels are circles and window panes are squares.',
    ),
    LessonPlanTemplate(
      templateName: 'Nature Exploration',
      title: 'Garden Leaf Scavenger & Texture Discovery',
      category: 'Nature',
      emoji: '🌿',
      theme: 'Botanical Observation & Seasonal Textures',
      objective:
          'Discover natural leaf shapes and textures in the preschool garden.',
      materials: [
        'Magnifying glasses',
        'Leaf collection buckets',
        'Brown paper bags',
      ],
      teachingMethod: 'Outdoor Sensory Nature Walk & Botanical Observation',
      stepActivities: [
        'Discuss garden safety boundaries and gentle plant care',
        'Collect fallen leaves of different shapes and sizes',
        'Examine leaf veins and ridges under magnifying glasses',
        'Assemble classroom leaf collage on kraft roll paper',
      ],
      durationMinutes: 45,
      teacherNotes:
          'Remind children not to pull fresh leaves from living branches.',
    ),
    LessonPlanTemplate(
      templateName: 'Storytelling Session',
      title: 'The Little Caterpillar: Feelings & Metamorphosis',
      category: 'Language',
      emoji: '📚',
      theme: 'Emotional Expression & Story Sequencing',
      objective: 'Listen attentively, express emotions, and retell the story sequence.',
      materials: [
        'Big picture book',
        'Caterpillar felt puppet',
        'Emotion cards',
      ],
      teachingMethod: 'Animated Story Circle with Puppet & Open-Ended Inquiry',
      stepActivities: [
        'Welcoming song and settling on the cozy story rug',
        'Read animatedly using felt puppet to voice characters',
        'Pause to ask open-ended questions: "How did the caterpillar feel?"',
        'Draw favorite story scene with pastel markers',
      ],
      durationMinutes: 35,
      teacherNotes:
          'Encourage children to name feelings like hungry, tired, and joyful.',
    ),
    LessonPlanTemplate(
      templateName: 'Creative Painting',
      title: 'Exploring Colors & Sponge Dabber Art',
      category: 'Arts & Crafts',
      emoji: '🎨',
      theme: 'Primary Colors & Tactile Blending',
      objective: 'Recognize common primary colors and mix new secondary shades through play.',
      materials: [
        'Non-toxic washable tempera paint',
        'Textured sea sponges',
        'Kraft paper',
        'Aprons',
      ],
      teachingMethod: 'Tactile Creative Art & Guided Color Mixing',
      stepActivities: [
        'Introduce red, yellow, and blue tempera paint tubs',
        'Dab primary colors onto kraft paper using sea sponges',
        'Blend yellow and blue together to discover vibrant green',
        'Display damp artwork on the classroom drying rack',
      ],
      durationMinutes: 45,
      teacherNotes:
          'Ensure children wear painting smocks and have water basins ready.',
    ),
  ];
}

/// Rich Lesson Plan Model for SmartNest Preschool Teacher Module.
class LessonPlanModel {
  final String id;
  final String title;
  final String classroomName;
  final String classroomId;
  final DateTime date;
  final String startTime;
  final String endTime;
  final String category;
  final String theme;
  final List<String> objectives;
  final List<String> materials;
  final String teachingMethod;
  final List<String> stepActivities;
  final int estimatedDurationMinutes;
  final String teacherNotes;
  final LessonPlanStatus planStatus;
  final String aiRecommendationHint;
  final String iconEmoji;

  // Backwards compatibility getters
  String get status => planStatus.label;
  int get activitiesCount =>
      stepActivities.isNotEmpty ? stepActivities.length : objectives.length;
  double get durationHours => estimatedDurationMinutes / 60.0;

  LessonPlanModel({
    required this.id,
    required this.title,
    required this.classroomName,
    this.classroomId = 'class_1',
    required this.date,
    this.startTime = '09:00 AM',
    this.endTime = '09:45 AM',
    this.category = 'Language',
    required this.theme,
    required this.objectives,
    required this.materials,
    this.teachingMethod = 'Interactive Circle & Guided Play',
    this.stepActivities = const [],
    this.estimatedDurationMinutes = 45,
    this.teacherNotes = '',
    String? status,
    LessonPlanStatus? planStatus,
    this.aiRecommendationHint = 'AI suggestion: Pair sensory discovery with guided small-group interaction.',
    this.iconEmoji = '🌿',
    int? activitiesCount,
    double? durationHours,
  }) : planStatus =
           planStatus ??
           (status != null
               ? LessonPlanStatus.fromString(status)
               : LessonPlanStatus.planned);

  LessonPlanModel copyWith({
    String? id,
    String? title,
    String? classroomName,
    String? classroomId,
    DateTime? date,
    String? startTime,
    String? endTime,
    String? category,
    String? theme,
    List<String>? objectives,
    List<String>? materials,
    String? teachingMethod,
    List<String>? stepActivities,
    int? estimatedDurationMinutes,
    String? teacherNotes,
    LessonPlanStatus? planStatus,
    String? aiRecommendationHint,
    String? iconEmoji,
  }) {
    return LessonPlanModel(
      id: id ?? this.id,
      title: title ?? this.title,
      classroomName: classroomName ?? this.classroomName,
      classroomId: classroomId ?? this.classroomId,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      category: category ?? this.category,
      theme: theme ?? this.theme,
      objectives: objectives ?? this.objectives,
      materials: materials ?? this.materials,
      teachingMethod: teachingMethod ?? this.teachingMethod,
      stepActivities: stepActivities ?? this.stepActivities,
      estimatedDurationMinutes:
          estimatedDurationMinutes ?? this.estimatedDurationMinutes,
      teacherNotes: teacherNotes ?? this.teacherNotes,
      planStatus: planStatus ?? this.planStatus,
      aiRecommendationHint: aiRecommendationHint ?? this.aiRecommendationHint,
      iconEmoji: iconEmoji ?? this.iconEmoji,
    );
  }
}

/// Editable lesson fields opened from the demo teacher copilot.
///
/// Opening a prefill does not save or publish a lesson.
class LessonPlanDraftPrefill {
  final String title;
  final String theme;
  final String objective;
  final String category;
  final String materials;
  final String activities;
  final String notes;
  final int durationMinutes;
  final String classroomName;

  const LessonPlanDraftPrefill({
    required this.title,
    required this.theme,
    required this.objective,
    required this.category,
    required this.materials,
    required this.activities,
    required this.notes,
    required this.durationMinutes,
    required this.classroomName,
  });
}
