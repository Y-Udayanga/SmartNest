import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Live assistant features. Access is decided from the signed-in role,
/// not from a control on the AI screens.
enum AIFeatureType {
  teacherCopilot,
  activityGeneration,
  storyGeneration,
  parentCoaching,
  adminInsights,
  assistantChat,
}

class AIParameterGroup {
  final String key;
  final String label;
  final List<String> choices;

  const AIParameterGroup({
    required this.key,
    required this.label,
    required this.choices,
  });
}

extension AIFeatureTypeDetails on AIFeatureType {
  String get title {
    switch (this) {
      case AIFeatureType.teacherCopilot:
        return 'AI Teacher Copilot';
      case AIFeatureType.activityGeneration:
        return 'AI Activity Generator';
      case AIFeatureType.storyGeneration:
        return 'AI Story Generator';
      case AIFeatureType.parentCoaching:
        return 'AI Parent Coach';
      case AIFeatureType.assistantChat:
        return 'AI Chatbot';
      case AIFeatureType.adminInsights:
        return 'AI Nursery Insights';
    }
  }

  String get shortLabel {
    switch (this) {
      case AIFeatureType.teacherCopilot:
        return 'Copilot';
      case AIFeatureType.activityGeneration:
        return 'Activities';
      case AIFeatureType.storyGeneration:
        return 'Stories';
      case AIFeatureType.parentCoaching:
        return 'Parent coach';
      case AIFeatureType.assistantChat:
        return 'Chatbot';
      case AIFeatureType.adminInsights:
        return 'Nursery insights';
    }
  }

  String get description {
    switch (this) {
      case AIFeatureType.teacherCopilot:
        return 'Get classroom ideas, lesson-planning suggestions, and teaching support.';
      case AIFeatureType.activityGeneration:
        return 'Discover creative, age-appropriate learning activities.';
      case AIFeatureType.storyGeneration:
        return 'Create imaginative stories for little learners.';
      case AIFeatureType.parentCoaching:
        return 'Explore helpful suggestions for learning together at home.';
      case AIFeatureType.assistantChat:
        return 'Chat with SmartNest about nursery learning and everyday routines.';
      case AIFeatureType.adminInsights:
        return 'Review nursery operations using current, anonymized dashboard totals.';
    }
  }

  String get studioIntro {
    switch (this) {
      case AIFeatureType.teacherCopilot:
        return 'Ask for a classroom idea. The assistant drafts a plan you can review before you use it.';
      case AIFeatureType.activityGeneration:
        return 'Describe a play idea. The assistant drafts a nursery-safe activity for you to review.';
      case AIFeatureType.storyGeneration:
        return 'Describe a gentle story. The assistant writes a short tale you can read aloud and edit.';
      case AIFeatureType.parentCoaching:
        return 'Ask for a home-learning idea. Guidance stays general and is not medical or psychological treatment.';
      case AIFeatureType.assistantChat:
        return 'Ask a question and continue the conversation. Responses come from the live AI service.';
      case AIFeatureType.adminInsights:
        return 'Ask about nursery operations. The assistant uses the figures you provide and identifies missing evidence.';
    }
  }

  IconData get icon {
    switch (this) {
      case AIFeatureType.teacherCopilot:
        return Icons.school_rounded;
      case AIFeatureType.activityGeneration:
        return Icons.palette_rounded;
      case AIFeatureType.storyGeneration:
        return Icons.menu_book_rounded;
      case AIFeatureType.parentCoaching:
        return Icons.favorite_rounded;
      case AIFeatureType.assistantChat:
        return Icons.chat_bubble_outline_rounded;
      case AIFeatureType.adminInsights:
        return Icons.insights_rounded;
    }
  }

  IconData get secondaryIcon {
    switch (this) {
      case AIFeatureType.teacherCopilot:
        return Icons.auto_awesome_rounded;
      case AIFeatureType.activityGeneration:
        return Icons.extension_rounded;
      case AIFeatureType.storyGeneration:
        return Icons.auto_awesome_rounded;
      case AIFeatureType.parentCoaching:
        return Icons.family_restroom_rounded;
      case AIFeatureType.assistantChat:
        return Icons.auto_awesome_rounded;
      case AIFeatureType.adminInsights:
        return Icons.auto_awesome_rounded;
    }
  }

  Color get accent {
    switch (this) {
      case AIFeatureType.teacherCopilot:
        return AppColors.mintGreenDark;
      case AIFeatureType.activityGeneration:
        return AppColors.peachDark;
      case AIFeatureType.storyGeneration:
        return AppColors.skyBlueDark;
      case AIFeatureType.parentCoaching:
        return AppColors.lavenderDark;
      case AIFeatureType.assistantChat:
        return AppColors.lavenderDark;
      case AIFeatureType.adminInsights:
        return AppColors.lavenderDark;
    }
  }

  Color get tint {
    switch (this) {
      case AIFeatureType.teacherCopilot:
        return SmartNestPalette.active.mintTint;
      case AIFeatureType.activityGeneration:
        return SmartNestPalette.active.peachTint;
      case AIFeatureType.storyGeneration:
        return SmartNestPalette.active.skyTint;
      case AIFeatureType.parentCoaching:
        return SmartNestPalette.active.lavenderTint;
      case AIFeatureType.assistantChat:
        return SmartNestPalette.active.lavenderTint;
      case AIFeatureType.adminInsights:
        return SmartNestPalette.active.lavenderTint;
    }
  }

  Color get pastel {
    switch (this) {
      case AIFeatureType.teacherCopilot:
        return AppColors.secondaryMintGreen;
      case AIFeatureType.activityGeneration:
        return AppColors.accentPeach;
      case AIFeatureType.storyGeneration:
        return AppColors.primarySkyBlue;
      case AIFeatureType.parentCoaching:
        return AppColors.lavender;
      case AIFeatureType.assistantChat:
        return AppColors.lavender;
      case AIFeatureType.adminInsights:
        return AppColors.lavender;
    }
  }

  List<String> get starterPrompts {
    switch (this) {
      case AIFeatureType.teacherCopilot:
        return const [
          'Plan a fun counting lesson for circle time',
          'Suggest a color-learning activity for the art table',
          'Plan a rainy-day welcome song and movement game',
        ];
      case AIFeatureType.activityGeneration:
        return const [
          'Suggest a color-learning activity',
          'Suggest a rainy-day activity we can do indoors',
          'Plan a fun counting game with large pieces',
        ];
      case AIFeatureType.storyGeneration:
        return const [
          'Create a bedtime story about a friendly moon',
          'Tell a story about animals who share a garden',
          'Create a short story about trying something new',
        ];
      case AIFeatureType.parentCoaching:
        return const [
          'Suggest a calm way to practice sharing at home',
          'Help me shape a gentle bedtime routine',
          'Suggest ten minutes of side-by-side play',
        ];
      case AIFeatureType.assistantChat:
        return const ['How can I make nursery story time engaging?'];
      case AIFeatureType.adminInsights:
        return const [
          'Help prioritize nursery administration tasks using the available figures.',
        ];
    }
  }

  List<AIParameterGroup> get parameterGroups {
    switch (this) {
      case AIFeatureType.activityGeneration:
        return const [
          AIParameterGroup(
            key: 'ageBand',
            label: 'Age band',
            choices: ['2–3 years', '3–5 years', '4–6 years'],
          ),
          AIParameterGroup(
            key: 'setting',
            label: 'Setting',
            choices: ['Indoor', 'Outdoor'],
          ),
        ];
      case AIFeatureType.storyGeneration:
        return const [
          AIParameterGroup(
            key: 'mood',
            label: 'Mood',
            choices: ['Calm', 'Playful'],
          ),
        ];
      case AIFeatureType.parentCoaching:
        return const [
          AIParameterGroup(
            key: 'moment',
            label: 'Moment',
            choices: ['Home play', 'Routine', 'Feelings'],
          ),
        ];
      case AIFeatureType.teacherCopilot:
        return const [
          AIParameterGroup(
            key: 'group',
            label: 'Group',
            choices: ['Circle time', 'Small group'],
          ),
        ];
      case AIFeatureType.assistantChat:
        return const [];
      case AIFeatureType.adminInsights:
        return const [];
    }
  }
}
