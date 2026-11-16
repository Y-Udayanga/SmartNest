import 'package:flutter/material.dart';

import '../../../../data/models/classroom_model.dart';
import '../../../ai/data/models/ai_feature_type.dart';
import '../../../ai/presentation/controllers/ai_controller.dart';
import '../../../ai/presentation/widgets/live_ai_panel.dart';
import '../../../ai/presentation/session/ai_copilot_session.dart';

const String teacherInsightSource = 'teaching-insight';

class AiTeachingInsightCard extends StatelessWidget {
  const AiTeachingInsightCard({
    super.key,
    required this.insightText,
    required this.onApplyToLessonPlan,
    required this.onSuggestionRotated,
    this.liveGeneration = true,
    this.classroom,
    this.assistant,
  });
  final String insightText;
  final VoidCallback onApplyToLessonPlan;
  final ValueChanged<String> onSuggestionRotated;
  final bool liveGeneration;
  final ClassroomModel? classroom;
  final AIController? assistant;
  @override
  Widget build(BuildContext context) {
    final age = classroom == null
        ? '3–5 years'
        : AICopilotSession.ageBandFor(classroom!);
    return LiveAiPanel(
      title: 'AI Teaching Insight',
      type: AIFeatureType.teacherCopilot,
      contextKey: classroom?.id ?? '',
      source: teacherInsightSource,
      assistant: assistant,
      prompt: () =>
          'Suggest one gentle classroom learning idea for $age. Include a lesson title, duration, learning objectives, materials, activity steps and teaching tips. Use only age-appropriate supervised materials.',
      parameters: {'ageBand': age},
    );
  }
}
