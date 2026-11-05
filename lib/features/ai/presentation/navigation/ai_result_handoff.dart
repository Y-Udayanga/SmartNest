import 'package:flutter/material.dart';

import '../../../../data/mock/mock_teacher_data.dart';
import '../../../parent/presentation/screens/parent_home_activity_suggestions_screen.dart';
import '../../../teacher/presentation/screens/teacher_lesson_plans_screen.dart';
import '../../../../data/models/lesson_plan_model.dart';
import '../../data/models/ai_result.dart';
import '../widgets/ai_assistant_scaffold.dart';

/// Opens an existing local screen with editable demo data.
///
/// Nothing is published or sent to another person.
void openResultInLessonPlanner(BuildContext context, AIResult result) {
  final steps = _lines(result, [
    'Steps',
    'How to play',
    'Teaching instructions',
  ]);
  final materials = _lines(result, ['Materials', 'What you need']);
  final objectives = _lines(result, [
    'Learning objectives',
    'Learning objective',
  ]);
  final tips = _lines(result, ['Teacher tips', 'Classroom tips']);
  final duration = _firstText(result, 'Duration', [
    result.parameters['duration'] ?? '',
    '15 minutes',
  ]);
  final category = _lessonCategory(
    _firstText(result, 'Category', [
      result.parameters['category'] ?? '',
      'Creativity',
    ]),
  );
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => TeacherLessonPlansScreen(
        showAppBarBackButton: true,
        draftPrefill: LessonPlanDraftPrefill(
          title: result.title,
          theme: category,
          objective: objectives.isEmpty ? result.content : objectives,
          category: category,
          materials: materials.isEmpty
              ? 'Large classroom materials'
              : materials,
          activities: steps.isEmpty ? result.content : steps,
          notes:
              '$tips ${AIResult.demoDisclaimer} Review and edit before saving. This draft is not published.',
          durationMinutes: _minutes(duration),
          classroomName: MockTeacherRepository.instance.currentClassroom.name,
        ),
      ),
    ),
  );
}

void openResultHomeActivity(BuildContext context, AIResult result) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ParentHomeActivitySuggestionsScreen(
        showAppBarBackButton: true,
        demoIdeaTitle: result.title,
      ),
    ),
  );
}

void confirmStoryLibrarySave(BuildContext context) {
  showAISnackBar(
    context,
    'Saved in your demo story library for this session. Nothing is published.',
  );
}

String _firstText(AIResult result, String heading, List<String> fallbacks) {
  for (final section in result.sections) {
    if (section.heading == heading && section.body.isNotEmpty) {
      return section.body;
    }
  }
  for (final fallback in fallbacks) {
    if (fallback.isNotEmpty) {
      return fallback;
    }
  }
  return '';
}

String _lines(AIResult result, List<String> headings) {
  for (final heading in headings) {
    for (final section in result.sections) {
      if (section.heading != heading) continue;
      if (section.bullets.isNotEmpty) return section.bullets.join('\n');
      if (section.body.isNotEmpty) return section.body;
    }
  }
  return '';
}

int _minutes(String label) {
  final matches = RegExp(r'\d+')
      .allMatches(label)
      .map((match) => int.parse(match.group(0)!))
      .toList();
  if (matches.isEmpty) return 15;
  return matches.last;
}

String _lessonCategory(String category) {
  switch (category) {
    case 'Creativity':
      return 'Arts & Crafts';
    case 'Early Mathematics':
      return 'Early Mathematics';
    case 'Motor Skills':
      return 'Physical Development';
    case 'Social Skills':
      return 'Social Learning';
    case 'Sensory Exploration':
      return 'Sensory Play';
    case 'Language':
      return 'Language';
    case 'Music':
      return 'Music';
    case 'Nature':
      return 'Nature';
    default:
      return 'Arts & Crafts';
  }
}
