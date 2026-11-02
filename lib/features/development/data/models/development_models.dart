import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/child_observation_model.dart';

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
    if (lower.contains('comm') || lower.contains('lang') || lower.contains('speech')) {
      return DevelopmentCategoryType.communicationAndLanguage;
    } else if (lower.contains('soci') || lower.contains('peer') || lower.contains('sharing')) {
      return DevelopmentCategoryType.socialInteraction;
    } else if (lower.contains('emot') || lower.contains('feeling') || lower.contains('self-reg')) {
      return DevelopmentCategoryType.emotionalExpression;
    } else if (lower.contains('motor') || lower.contains('phys') || lower.contains('gross') || lower.contains('fine motor')) {
      return DevelopmentCategoryType.physicalAndMotor;
    } else if (lower.contains('cognit') || lower.contains('problem') || lower.contains('curios') || lower.contains('explor')) {
      return DevelopmentCategoryType.cognitiveExploration;
    } else if (lower.contains('creat') || lower.contains('art') || lower.contains('music') || lower.contains('imagin')) {
      return DevelopmentCategoryType.creativityAndImagination;
    } else if (lower.contains('indep') || lower.contains('self-help') || lower.contains('routin')) {
      return DevelopmentCategoryType.independence;
    } else if (lower.contains('liter') || lower.contains('numer') || lower.contains('count') || lower.contains('phonic') || lower.contains('math') || lower.contains('read')) {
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
  });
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

