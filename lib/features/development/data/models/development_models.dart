import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/child_observation_model.dart';
export 'development_monthly_report_models.dart';
export 'development_recommendation_models.dart';

/// The 8 core early-childhood development categories.
enum DevelopmentCategoryType {
  communicationAndLanguage,
  socialInteraction,
  emotionalExpression,
  physicalAndMotor,
  cognitiveExploration,
  creativityAndImagination,
  independence,
  earlyLiteracyAndNumeracy;

  String get displayName {
    switch (this) {
      case DevelopmentCategoryType.communicationAndLanguage:
        return 'Communication & Language';
      case DevelopmentCategoryType.socialInteraction:
        return 'Social Interaction';
      case DevelopmentCategoryType.emotionalExpression:
        return 'Emotional Expression';
      case DevelopmentCategoryType.physicalAndMotor:
        return 'Physical & Motor Activities';
      case DevelopmentCategoryType.cognitiveExploration:
        return 'Cognitive Exploration';
      case DevelopmentCategoryType.creativityAndImagination:
        return 'Creativity & Imagination';
      case DevelopmentCategoryType.independence:
        return 'Independence';
      case DevelopmentCategoryType.earlyLiteracyAndNumeracy:
        return 'Early Literacy & Numeracy';
    }
  }

  String get shortDescription {
    switch (this) {
      case DevelopmentCategoryType.communicationAndLanguage:
        return 'Listening, vocabulary, storytelling & conversational turn-taking';
      case DevelopmentCategoryType.socialInteraction:
        return 'Cooperative play, sharing materials & peer empathy';
      case DevelopmentCategoryType.emotionalExpression:
        return 'Identifying feelings, self-regulation & expressive empathy';
      case DevelopmentCategoryType.physicalAndMotor:
        return 'Gross motor balance, coordination & fine motor precision';
      case DevelopmentCategoryType.cognitiveExploration:
        return 'Curiosity, spatial discovery, reasoning & cause-and-effect';
      case DevelopmentCategoryType.creativityAndImagination:
        return 'Tactile art, pretend play, music & inventive building';
      case DevelopmentCategoryType.independence:
        return 'Self-care routines, task persistence & confident decision-making';
      case DevelopmentCategoryType.earlyLiteracyAndNumeracy:
        return 'Phonics awareness, book handling, counting & sorting shapes';
    }
  }

  /// Parent-friendly explanation avoiding diagnostic or clinical phrasing.
  String get parentFriendlyDescription {
    switch (this) {
      case DevelopmentCategoryType.communicationAndLanguage:
        return 'Exploring words, listening, storytelling, and expressing ideas through daily activities and conversations.';
      case DevelopmentCategoryType.socialInteraction:
        return 'Building friendships, sharing materials, collaborating in group play, and taking turns with peers.';
      case DevelopmentCategoryType.emotionalExpression:
        return 'Recognizing feelings, expressing emotions positively, and building empathy and self-regulation.';
      case DevelopmentCategoryType.physicalAndMotor:
        return 'Developing balance, coordination, spatial body awareness, and fine-motor precision with hands and tools.';
      case DevelopmentCategoryType.cognitiveExploration:
        return 'Curiosity, problem-solving, exploring patterns, and discovering how things work through hands-on play.';
      case DevelopmentCategoryType.creativityAndImagination:
        return 'Expressing ideas through art, sensory play, imaginative pretend games, rhythm, and inventive building.';
      case DevelopmentCategoryType.independence:
        return 'Practicing self-help habits, making choices, caring for belongings, and building everyday autonomy.';
      case DevelopmentCategoryType.earlyLiteracyAndNumeracy:
        return 'Noticing print, sounds, rhymes, counting, sorting shapes, and exploring numbers in everyday life.';
    }
  }

  String get emoji {
    switch (this) {
      case DevelopmentCategoryType.communicationAndLanguage:
        return '💬';
      case DevelopmentCategoryType.socialInteraction:
        return '🤝';
      case DevelopmentCategoryType.emotionalExpression:
        return '💛';
      case DevelopmentCategoryType.physicalAndMotor:
        return '🏃';
      case DevelopmentCategoryType.cognitiveExploration:
        return '🔍';
      case DevelopmentCategoryType.creativityAndImagination:
        return '🎨';
      case DevelopmentCategoryType.independence:
        return '⭐';
      case DevelopmentCategoryType.earlyLiteracyAndNumeracy:
        return '🔢';
    }
  }

  IconData get icon {
    switch (this) {
      case DevelopmentCategoryType.communicationAndLanguage:
        return Icons.chat_bubble_outline_rounded;
      case DevelopmentCategoryType.socialInteraction:
        return Icons.people_alt_outlined;
      case DevelopmentCategoryType.emotionalExpression:
        return Icons.favorite_border_rounded;
      case DevelopmentCategoryType.physicalAndMotor:
        return Icons.directions_run_rounded;
      case DevelopmentCategoryType.cognitiveExploration:
        return Icons.lightbulb_outline_rounded;
      case DevelopmentCategoryType.creativityAndImagination:
        return Icons.palette_outlined;
      case DevelopmentCategoryType.independence:
        return Icons.self_improvement_rounded;
      case DevelopmentCategoryType.earlyLiteracyAndNumeracy:
        return Icons.menu_book_rounded;
    }
  }

  Color get pastelColor {
    switch (this) {
      case DevelopmentCategoryType.communicationAndLanguage:
        return const Color(0xFFE9F4FF); // Sky blue light
      case DevelopmentCategoryType.socialInteraction:
        return const Color(0xFFEDFAF1); // Mint green light
      case DevelopmentCategoryType.emotionalExpression:
        return const Color(0xFFFFF3E6); // Peach light
      case DevelopmentCategoryType.physicalAndMotor:
        return const Color(0xFFFFF9E6); // Yellow light
      case DevelopmentCategoryType.cognitiveExploration:
        return const Color(0xFFF4EDFF); // Lavender light
      case DevelopmentCategoryType.creativityAndImagination:
        return const Color(0xFFFFEFF5); // Rose light
      case DevelopmentCategoryType.independence:
        return const Color(0xFFE6F7F5); // Teal light
      case DevelopmentCategoryType.earlyLiteracyAndNumeracy:
        return const Color(0xFFEFF2FE); // Periwinkle light
    }
  }

  Color get accentColor {
    switch (this) {
      case DevelopmentCategoryType.communicationAndLanguage:
        return AppColors.skyBlueDark;
      case DevelopmentCategoryType.socialInteraction:
        return AppColors.mintGreenDark;
      case DevelopmentCategoryType.emotionalExpression:
        return AppColors.peachDark;
      case DevelopmentCategoryType.physicalAndMotor:
        return AppColors.yellowDark;
      case DevelopmentCategoryType.cognitiveExploration:
        return AppColors.lavenderDark;
      case DevelopmentCategoryType.creativityAndImagination:
        return const Color(0xFFD84A78);
      case DevelopmentCategoryType.independence:
        return const Color(0xFF1E8E85);
      case DevelopmentCategoryType.earlyLiteracyAndNumeracy:
        return const Color(0xFF4C63B6);
    }
  }

  /// Maps string category names (from existing models) to this enum.
  static DevelopmentCategoryType fromString(String categoryName) {
    final lower = categoryName.toLowerCase();
    if (lower.contains('comm') ||
        lower.contains('lang') ||
        lower.contains('speech')) {
      return DevelopmentCategoryType.communicationAndLanguage;
    } else if (lower.contains('soci') ||
        lower.contains('peer') ||
        lower.contains('sharing')) {
      return DevelopmentCategoryType.socialInteraction;
    } else if (lower.contains('emot') ||
        lower.contains('feeling') ||
        lower.contains('self-reg')) {
      return DevelopmentCategoryType.emotionalExpression;
    } else if (lower.contains('motor') ||
        lower.contains('phys') ||
        lower.contains('gross') ||
        lower.contains('fine motor')) {
      return DevelopmentCategoryType.physicalAndMotor;
    } else if (lower.contains('cognit') ||
        lower.contains('problem') ||
        lower.contains('curios') ||
        lower.contains('explor')) {
      return DevelopmentCategoryType.cognitiveExploration;
    } else if (lower.contains('creat') ||
        lower.contains('art') ||
        lower.contains('music') ||
        lower.contains('imagin')) {
      return DevelopmentCategoryType.creativityAndImagination;
    } else if (lower.contains('indep') ||
        lower.contains('self-help') ||
        lower.contains('routin')) {
      return DevelopmentCategoryType.independence;
    } else if (lower.contains('liter') ||
        lower.contains('numer') ||
        lower.contains('count') ||
        lower.contains('phonic') ||
        lower.contains('math') ||
        lower.contains('read')) {
      return DevelopmentCategoryType.earlyLiteracyAndNumeracy;
    }
    return DevelopmentCategoryType.cognitiveExploration;
  }
}

/// Category metadata and computed child-specific stats.
class DevelopmentCategorySummary {
  final DevelopmentCategoryType type;
  final int observationCount;
  final LearningObservationIndicator latestIndicator;
  final String latestObservationSnippet;
  final DateTime? latestDate;

  const DevelopmentCategorySummary({
    required this.type,
    required this.observationCount,
    required this.latestIndicator,
    this.latestObservationSnippet = '',
    this.latestDate,
  });

  String get name => type.displayName;
  String get description => type.shortDescription;
  IconData get icon => type.icon;
  String get emoji => type.emoji;
  Color get pastelColor => type.pastelColor;
  Color get accentColor => type.accentColor;
}

/// Growth Passport Keepsake Entry.
class GrowthPassportEntry {
  final String id;
  final String childId;
  final DateTime date;
  final String title;
  final String quoteOrMilestone;
  final DevelopmentCategoryType category;
  final String teacherName;
  final String classroom;
  final String stampEmoji;
  final Color badgeColor;
  final String reflectionNote;
  final String description;
  final String? linkedObservationId;
  final String? relatedActivityId;
  final String illustrationEmoji;
  final String teacherNotes;
  final bool isParentVisible;
  final bool isDraft;

  const GrowthPassportEntry({
    required this.id,
    required this.childId,
    required this.date,
    required this.title,
    required this.quoteOrMilestone,
    required this.category,
    required this.teacherName,
    this.classroom = 'Little Explorers',
    this.stampEmoji = '🌟',
    this.badgeColor = AppColors.skyBlueDark,
    this.reflectionNote = '',
    this.description = '',
    this.linkedObservationId,
    this.relatedActivityId,
    this.illustrationEmoji = '',
    this.teacherNotes = '',
    this.isParentVisible = true,
    this.isDraft = false,
  });

  GrowthPassportEntry copyWith({
    String? title,
    DateTime? date,
    String? quoteOrMilestone,
    DevelopmentCategoryType? category,
    String? description,
    String? linkedObservationId,
    String? relatedActivityId,
    String? illustrationEmoji,
    String? teacherNotes,
    bool? isParentVisible,
    bool? isDraft,
  }) => GrowthPassportEntry(
    id: id,
    childId: childId,
    date: date ?? this.date,
    title: title ?? this.title,
    quoteOrMilestone: quoteOrMilestone ?? this.quoteOrMilestone,
    category: category ?? this.category,
    teacherName: teacherName,
    classroom: classroom,
    stampEmoji: stampEmoji,
    badgeColor: badgeColor,
    reflectionNote: reflectionNote,
    description: description ?? this.description,
    linkedObservationId: linkedObservationId ?? this.linkedObservationId,
    relatedActivityId: relatedActivityId ?? this.relatedActivityId,
    illustrationEmoji: illustrationEmoji ?? this.illustrationEmoji,
    teacherNotes: teacherNotes ?? this.teacherNotes,
    isParentVisible: isParentVisible ?? this.isParentVisible,
    isDraft: isDraft ?? this.isDraft,
  );
}

/// Highlight carousel item.
enum HighlightType {
  creativeWork,
  classroomParticipation,
  newActivityExplored,
  teacherMilestone;

  String get label {
    switch (this) {
      case HighlightType.creativeWork:
        return 'Creative Work';
      case HighlightType.classroomParticipation:
        return 'Classroom Participation';
      case HighlightType.newActivityExplored:
        return 'New Activity';
      case HighlightType.teacherMilestone:
        return 'Observed Milestone';
    }
  }

  Color get color {
    switch (this) {
      case HighlightType.creativeWork:
        return const Color(0xFFD84A78);
      case HighlightType.classroomParticipation:
        return AppColors.mintGreenDark;
      case HighlightType.newActivityExplored:
        return AppColors.skyBlueDark;
      case HighlightType.teacherMilestone:
        return AppColors.lavenderDark;
    }
  }
}

class LearningHighlightItem {
  final String id;
  final String childId;
  final HighlightType type;
  final String title;
  final String description;
  final String dateText;
  final String emoji;
  final String? teacherComment;
  final Color accentColor;

  const LearningHighlightItem({
    required this.id,
    required this.childId,
    required this.type,
    required this.title,
    required this.description,
    required this.dateText,
    required this.emoji,
    this.teacherComment,
    this.accentColor = AppColors.skyBlueDark,
  });
}

/// AI learning insight with activity tie-in.
class DevelopmentAiInsight {
  final String id;
  final String childId;
  final String headline;
  final String observationContext;
  final String homeFollowUpSuggestion;
  final DevelopmentCategoryType relevantCategory;
  final String recommendedActivityTitle;
  final bool isDemo;

  const DevelopmentAiInsight({
    required this.id,
    required this.childId,
    required this.headline,
    required this.observationContext,
    required this.homeFollowUpSuggestion,
    required this.relevantCategory,
    required this.recommendedActivityTitle,
    this.isDemo = true,
  });
}

/// Dashboard summary statistics (No numerical developmental score).
class DevelopmentSummaryStats {
  final int observationsThisMonth;
  final int learningActivitiesRecorded;
  final int recentMilestones;
  final int categoriesExplored; // Out of 8

  const DevelopmentSummaryStats({
    required this.observationsThisMonth,
    required this.learningActivitiesRecorded,
    required this.recentMilestones,
    required this.categoriesExplored,
  });
}

/// Date filter options for development observations.
enum DateFilterOption {
  thisWeek,
  thisMonth,
  previousMonth,
  allRecords;

  String get label {
    switch (this) {
      case DateFilterOption.thisWeek:
        return 'This Week';
      case DateFilterOption.thisMonth:
        return 'This Month';
      case DateFilterOption.previousMonth:
        return 'Previous Month';
      case DateFilterOption.allRecords:
        return 'All Records';
    }
  }

  bool matches(DateTime date, DateTime now) {
    switch (this) {
      case DateFilterOption.thisWeek:
        final sevenDaysAgo = now.subtract(const Duration(days: 7));
        return date.isAfter(sevenDaysAgo) && !date.isAfter(now);
      case DateFilterOption.thisMonth:
        return date.year == now.year && date.month == now.month;
      case DateFilterOption.previousMonth:
        final prevMonth = now.month == 1 ? 12 : now.month - 1;
        final prevYear = now.month == 1 ? now.year - 1 : now.year;
        return date.year == prevYear && date.month == prevMonth;
      case DateFilterOption.allRecords:
        return true;
    }
  }
}

/// Classroom activity example relevant to an early learning category.
class CategoryActivityExample {
  final String id;
  final String title;
  final String emoji;
  final String duration;
  final String description;
  final List<String> materials;
  final List<String> learningFocus;
  final DevelopmentCategoryType category;
  final String teacherNote;

  const CategoryActivityExample({
    required this.id,
    required this.title,
    required this.emoji,
    required this.duration,
    required this.description,
    required this.materials,
    required this.learningFocus,
    required this.category,
    required this.teacherNote,
  });
}

/// Home learning idea connected to a development category.
class CategoryHomeSuggestion {
  final String id;
  final String title;
  final String emoji;
  final String duration;
  final String materials;
  final String instructions;
  final DevelopmentCategoryType category;
  final String ageRange;

  const CategoryHomeSuggestion({
    required this.id,
    required this.title,
    required this.emoji,
    required this.duration,
    required this.materials,
    required this.instructions,
    required this.category,
    this.ageRange = 'Ages 3–5',
  });
}

/// Teacher observation summary and feedback for a category.
class CategoryTeacherFeedback {
  final String teacherName;
  final String teacherAvatar;
  final String parentVisibleSummary;
  final String educatorReflection;
  final DateTime date;

  const CategoryTeacherFeedback({
    required this.teacherName,
    required this.teacherAvatar,
    required this.parentVisibleSummary,
    required this.educatorReflection,
    required this.date,
  });
}
