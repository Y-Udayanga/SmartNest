import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../data/models/classroom_model.dart';
import '../../../ai/data/models/ai_feature_type.dart';
import '../../../ai/domain/ai_account_session.dart';
import '../../../ai/presentation/navigation/ai_feature_pages.dart';
import '../../../ai/presentation/screens/ai_assistant_home_screen.dart';
import '../../../ai/presentation/screens/ai_results_screen.dart';
import '../../../ai/presentation/session/ai_copilot_session.dart';
import 'ai_teaching_insight_card.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Prompt used when a teacher opens the lesson planner from the dashboard.
///
/// The copilot returns a draft. The teacher reviews and edits it before saving.
const String teacherLessonPlannerPrompt =
    'Plan a structured circle-time lesson. Include a lesson title, age group, duration, learning objectives, materials, activity steps, and a teaching tip.';

/// Teacher-dashboard entry points for the signed-in assistant tools.
///
/// Taps open the existing AI screens. A selected dashboard role does not grant
/// access; [openAIFeaturePage] keeps the signed-in account check.
class TeacherAiAssistantSection extends StatefulWidget {
  final ClassroomModel classroom;
  final bool liveGeneration;
  final String demoInsight;
  final VoidCallback onDemoApply;
  final ValueChanged<String> onDemoRotated;

  const TeacherAiAssistantSection({
    super.key,
    required this.classroom,
    required this.liveGeneration,
    required this.demoInsight,
    required this.onDemoApply,
    required this.onDemoRotated,
  });

  @override
  State<TeacherAiAssistantSection> createState() =>
      _TeacherAiAssistantSectionState();
}

class _TeacherAiAssistantSectionState extends State<TeacherAiAssistantSection> {
  @override
  void initState() {
    super.initState();
    AiAccountSession.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    AiAccountSession.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  String get _age => AICopilotSession.ageBandFor(widget.classroom);

  Map<String, String> get _teacherContext => {
    'classroom': widget.classroom.name,
    'ageBand': _age,
    'duration': '15 minutes',
    'group': 'Circle time',
  };

  @override
  Widget build(BuildContext context) {
    final teacherTools = AiAccountSession.instance.allows(
      AIFeatureType.teacherCopilot,
    );
    final room = widget.classroom.name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final header = SectionHeader(
              title: 'SmartNest AI Teaching Assistant',
              subtitle: 'Ideas for $room · $_age. Drafts are not published.',
              icon: Icons.auto_awesome_rounded,
              iconColor: AppColors.lavenderDark,
              actionText: constraints.maxWidth < 420 ? null : 'All tools',
              onActionTap: () => openAIHome(context),
            );
            if (constraints.maxWidth >= 420) return header;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                header,
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => openAIHome(context),
                    child: Text('All tools'.tr()),
                  ),
                ),
              ],
            );
          },
        ),
        if (!teacherTools) ...[
          const SizedBox(height: 4),
          Text(
            'Sign in with a teacher account that belongs to a nursery to use the copilot and lesson planner.',
            style: TeacherTextStyles.caption(color: context.palette.textMuted),
          ),
        ],
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = _cards(context);
            final wide = constraints.maxWidth >= 720;
            if (!wide) {
              return Column(
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    cards[i],
                  ],
                ],
              );
            }
            final width = (constraints.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final card in cards) SizedBox(width: width, child: card),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        AiTeachingInsightCard(
          insightText: widget.demoInsight,
          liveGeneration: widget.liveGeneration,
          classroom: widget.classroom,
          onApplyToLessonPlan: widget.onDemoApply,
          onSuggestionRotated: widget.onDemoRotated,
        ),
      ],
    );
  }

  List<Widget> _cards(BuildContext context) {
    return [
      _TeacherAiEntry(
        cardKey: const Key('teacher-ai-copilot'),
        title: 'AI Teacher Copilot',
        subtitle:
            'Lesson ideas, explanations, and creative classroom strategies.',
        icon: AIFeatureType.teacherCopilot.icon,
        accent: AIFeatureType.teacherCopilot.accent,
        tint: AIFeatureType.teacherCopilot.tint,
        onTap: () => openAIFeaturePage(
          context,
          AIFeatureType.teacherCopilot,
          parameters: _teacherContext,
        ),
      ),
      _TeacherAiEntry(
        cardKey: const Key('teacher-ai-lesson-planner'),
        title: 'AI Lesson Planner',
        subtitle: 'Generate a draft you can review and edit before saving.',
        icon: Icons.edit_note_rounded,
        accent: AppColors.mintGreenDark,
        tint: const Color(0xFFE7F8F1),
        onTap: () => openAIFeaturePage(
          context,
          AIFeatureType.teacherCopilot,
          initialPrompt:
              '$teacherLessonPlannerPrompt Age group: $_age. Classroom: ${widget.classroom.name}.',
          parameters: _teacherContext,
        ),
      ),
      _TeacherAiEntry(
        cardKey: const Key('teacher-ai-activity'),
        title: 'AI Activity Generator',
        subtitle: 'Create a classroom activity for $_age.',
        icon: AIFeatureType.activityGeneration.icon,
        accent: AIFeatureType.activityGeneration.accent,
        tint: AIFeatureType.activityGeneration.tint,
        onTap: () => openAIFeaturePage(
          context,
          AIFeatureType.activityGeneration,
          parameters: {
            'ageBand': _age,
            'location': 'Classroom',
            'duration': '10–15 minutes',
            'children': 'Whole class',
            'classroom': widget.classroom.name,
          },
        ),
      ),
      _TeacherAiEntry(
        cardKey: const Key('teacher-ai-story'),
        title: 'AI Story Generator',
        subtitle: 'Write a short story for the $_age age group.',
        icon: AIFeatureType.storyGeneration.icon,
        accent: AIFeatureType.storyGeneration.accent,
        tint: AIFeatureType.storyGeneration.tint,
        onTap: () => openAIFeaturePage(
          context,
          AIFeatureType.storyGeneration,
          initialPrompt:
              'Write a gentle friendship story for the $_age age group.',
          parameters: {
            'ageBand': _age,
            'theme': 'Friendship',
            'storySetting': 'Garden',
            'length': 'Short: 2–3 minutes',
            'classroom': widget.classroom.name,
          },
        ),
      ),
      _TeacherAiEntry(
        cardKey: const Key('teacher-ai-recommendations'),
        title: 'AI Teaching Recommendations',
        subtitle: 'Open saved suggestions for this teacher.',
        icon: Icons.lightbulb_outline_rounded,
        accent: AppColors.lavenderDark,
        tint: const Color(0xFFF3EEFF),
        onTap: () => openAIResultsPage(context),
      ),
    ];
  }
}

class _TeacherAiEntry extends StatelessWidget {
  final Key cardKey;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final Color tint;
  final VoidCallback onTap;

  const _TeacherAiEntry({
    required this.cardKey,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.tint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.palette.card,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        key: cardKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          constraints: const BoxConstraints(minHeight: 96),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: accent.withValues(alpha: 0.45), width: 1.3),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: accent, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TeacherTextStyles.cardTitle(fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TeacherTextStyles.caption(
                        fontSize: 12,
                        color: context.palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}
