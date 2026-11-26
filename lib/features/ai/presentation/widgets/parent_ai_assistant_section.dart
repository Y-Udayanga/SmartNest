import 'live_ai_panel.dart';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/section_header.dart';
import '../../data/models/ai_feature_type.dart';
import '../../domain/ai_account_session.dart';
import '../../domain/parent_ai_context.dart';
import '../controllers/ai_controller.dart';
import '../navigation/parent_ai_pages.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Marks a home recommendation so it is not mixed with another AI result.
const String parentHomeRecommendationSource = 'parent-home-recommendation';

/// Parent-dashboard entry points for the signed-in assistant.
///
/// Pass only the child the parent is allowed to view. The section keeps the
/// child's name, health details, and teacher notes off the request.
class ParentAiAssistantSection extends StatefulWidget {
  final ParentAiContext learning;
  final bool liveGeneration;
  final AIController? assistant;

  const ParentAiAssistantSection({
    super.key,
    required this.learning,
    required this.liveGeneration,
    this.assistant,
  });

  @override
  State<ParentAiAssistantSection> createState() =>
      _ParentAiAssistantSectionState();
}

class _ParentAiAssistantSectionState extends State<ParentAiAssistantSection> {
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

  @override
  Widget build(BuildContext context) {
    final parentTools = AiAccountSession.instance.allows(
      AIFeatureType.parentCoaching,
    );
    final learning = widget.learning;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'SmartNest AI for Home',
          subtitle:
              'Age group ${learning.ageBand} · ${learning.interest}. Ideas stay with you until you save them.',
          icon: Icons.auto_awesome_rounded,
          iconColor: context.palette.lavender,
          actionText: 'All tools',
          onActionTap: () => openParentAssistant(context),
        ),
        if (!parentTools) ...[
          const SizedBox(height: 4),
          Text(
            'Sign in with a parent account that belongs to a nursery to use these tools.',
            style: AppTextStyles.caption(color: context.palette.textMuted),
          ),
        ],
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = _cards(context, learning);
            final wide =
                constraints.maxWidth >=
                760 * (MediaQuery.textScalerOf(context).scale(15) / 15);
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
        ParentLearningRecommendationCard(
          learning: learning,
          liveGeneration: widget.liveGeneration,
          assistant: widget.assistant,
        ),
      ],
    );
  }

  List<Widget> _cards(BuildContext context, ParentAiContext learning) {
    return [
      _ParentAiEntry(
        cardKey: const Key('parent-ai-assistant'),
        title: 'Parent AI Assistant',
        subtitle: 'Open the tools available for this parent account.',
        icon: Icons.auto_awesome_rounded,
        accent: AppColors.lavenderDark,
        tint: context.palette.lavenderTint,
        onTap: () => openParentAssistant(context),
      ),
      _ParentAiEntry(
        cardKey: const Key('parent-ai-coach'),
        title: 'AI Parent Coach',
        subtitle: 'General home-learning guidance for ${learning.ageBand}.',
        icon: AIFeatureType.parentCoaching.icon,
        accent: AIFeatureType.parentCoaching.accent,
        tint: AIFeatureType.parentCoaching.tint,
        onTap: () => openParentCoach(context, learning),
      ),
      _ParentAiEntry(
        cardKey: const Key('parent-ai-activity'),
        title: 'Home Activity Generator',
        subtitle: 'A short home activity using everyday materials.',
        icon: AIFeatureType.activityGeneration.icon,
        accent: AIFeatureType.activityGeneration.accent,
        tint: AIFeatureType.activityGeneration.tint,
        onTap: () => openParentActivity(context, learning),
      ),
      _ParentAiEntry(
        cardKey: const Key('parent-ai-story'),
        title: 'Story Generator',
        subtitle: 'A short story for the ${learning.ageBand} age group.',
        icon: AIFeatureType.storyGeneration.icon,
        accent: AIFeatureType.storyGeneration.accent,
        tint: AIFeatureType.storyGeneration.tint,
        onTap: () => openParentStory(context, learning),
      ),
      _ParentAiEntry(
        cardKey: const Key('parent-ai-saved'),
        title: 'Saved AI Results',
        subtitle: 'Open ideas you have already saved.',
        icon: Icons.bookmarks_rounded,
        accent: AppColors.skyBlueDark,
        tint: context.palette.skyTint,
        onTap: () => openParentSavedResults(context),
      ),
    ];
  }
}

class _ParentAiEntry extends StatelessWidget {
  final Key cardKey;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final Color tint;
  final VoidCallback onTap;

  const _ParentAiEntry({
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
          constraints: const BoxConstraints(minHeight: 104),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: context.palette.border, width: 1.3),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: context.palette.isDark
                      ? context.palette.surfaceFor(accent)
                      : tint,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  color: context.palette.accentFor(accent),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.cardTitle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppTextStyles.caption(
                        fontSize: 12,
                        color: context.palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: context.palette.accentFor(accent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ParentLearningRecommendationCard extends StatelessWidget {
  const ParentLearningRecommendationCard({
    super.key,
    required this.learning,
    required this.liveGeneration,
    this.assistant,
  });
  final ParentAiContext learning;
  final bool liveGeneration;
  final AIController? assistant;
  @override
  Widget build(BuildContext context) => LiveAiPanel(
    title: 'AI Home Learning',
    type: AIFeatureType.parentCoaching,
    contextKey: '${learning.ageBand}:${learning.interest}',
    prompt: () => learning.recommendationPrompt,
    parameters: learning.coachParameters,
    source: parentHomeRecommendationSource,
    assistant: assistant,
  );
}
