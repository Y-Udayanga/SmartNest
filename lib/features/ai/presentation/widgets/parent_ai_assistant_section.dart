import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../../../core/widgets/section_header.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_generation_phase.dart';
import '../../data/models/ai_result.dart';
import '../../data/repositories/ai_result_repository.dart';
import '../../domain/ai_account_session.dart';
import '../../domain/parent_ai_context.dart';
import '../controllers/ai_controller.dart';
import '../navigation/ai_feature_pages.dart';
import '../navigation/parent_ai_pages.dart';
import '../screens/ai_results_screen.dart';
import 'ai_error_state.dart';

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
          iconColor: AppColors.lavenderDark,
          actionText: 'All tools',
          onActionTap: () => openParentAssistant(context),
        ),
        if (!parentTools) ...[
          const SizedBox(height: 4),
          Text(
            'Sign in with a parent account that belongs to a nursery to use these tools.',
            style: AppTextStyles.caption(color: AppColors.textMuted),
          ),
        ],
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = _cards(context, learning);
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
        tint: AppColors.lavenderLight,
        onTap: () => openParentAssistant(context),
      ),
      _ParentAiEntry(
        cardKey: const Key('parent-ai-coach'),
        title: 'AI Parent Coach',
        subtitle:
            'General home-learning guidance for ${learning.ageBand}.',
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
        tint: AppColors.skyBlueLight,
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
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        key: cardKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          constraints: const BoxConstraints(minHeight: 92),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: accent.withValues(alpha: 0.45),
              width: 1.3,
            ),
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
                    Text(title, style: AppTextStyles.cardTitle(fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppTextStyles.caption(
                        fontSize: 12,
                        color: AppColors.textSecondary,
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

class ParentLearningRecommendationCard extends StatefulWidget {
  final ParentAiContext learning;
  final bool liveGeneration;
  final AIController? assistant;

  const ParentLearningRecommendationCard({
    super.key,
    required this.learning,
    required this.liveGeneration,
    this.assistant,
  });

  @override
  State<ParentLearningRecommendationCard> createState() =>
      _ParentLearningRecommendationCardState();
}

class _ParentLearningRecommendationCardState
    extends State<ParentLearningRecommendationCard> {
  bool _bound = false;
  String? _notice;
  String? _noticeTitle;
  bool _noticeRetry = false;

  AIController get _assistant => widget.assistant ?? AIController.instance;

  @override
  void initState() {
    super.initState();
    _bind();
  }

  @override
  void didUpdateWidget(covariant ParentLearningRecommendationCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.liveGeneration != widget.liveGeneration ||
        oldWidget.assistant != widget.assistant) {
      _unbind(oldWidget.assistant ?? AIController.instance);
      _bind();
    }
  }

  @override
  void dispose() {
    _unbind(_assistant);
    super.dispose();
  }

  void _bind() {
    if (_bound || !widget.liveGeneration) return;
    _assistant.addListener(_refresh);
    AIResultRepository.instance.addListener(_refresh);
    _bound = true;
  }

  void _unbind(AIController assistant) {
    if (!_bound) return;
    assistant.removeListener(_refresh);
    AIResultRepository.instance.removeListener(_refresh);
    _bound = false;
  }

  void _refresh() {
    if (!mounted) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    final building =
        phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks;
    if (building) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
      return;
    }
    setState(() {});
  }

  Future<void> _generate() async {
    final learning = widget.learning;
    final again = _result() != null;
    final prompt = again
        ? 'Suggest a different gentle home learning idea. Age group: ${learning.ageBand}. Interest: ${learning.interest}. Use everyday materials and keep the idea short.'
        : learning.recommendationPrompt;
    setState(() {
      _notice = null;
      _noticeTitle = null;
      _noticeRetry = false;
    });
    await _assistant.submit(
      type: AIFeatureType.parentCoaching,
      prompt: prompt,
      parameters: {
        ...learning.coachParameters,
        'source': parentHomeRecommendationSource,
      },
    );
    if (!mounted) return;
    final failed = _assistant.phase == AIGenerationPhase.error;
    setState(() {
      _notice = failed ? _assistant.errorMessage : null;
      _noticeTitle = failed ? _assistant.failureTitle : null;
      _noticeRetry = failed && _assistant.canRetry;
    });
  }

  AIResult? _result() {
    final owner = AiAccountSession.instance.account?.id;
    if (owner == null || owner.isEmpty) return null;
    final latest = _assistant.latestResult;
    if (latest != null &&
        latest.ownerUserId == owner &&
        latest.parameters['source'] == parentHomeRecommendationSource) {
      return latest;
    }
    final saved = AIResultRepository.instance.resultsFor(owner).where(
      (result) => result.parameters['source'] == parentHomeRecommendationSource,
    );
    if (saved.isEmpty) return null;
    return saved.first;
  }

  @override
  Widget build(BuildContext context) {
    final learning = widget.learning;
    final result = widget.liveGeneration ? _result() : null;
    final busy = widget.liveGeneration && _assistant.isBusy;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF7F2FF), Color(0xFFFFF8F2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.lavenderDark.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            width: double.infinity,
            height: 32,
            child: FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: AiBadge(label: 'Home learning idea', showSparkle: true),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'A home idea for ages ${learning.ageBand}, focused on ${learning.interest}.',
            style: AppTextStyles.body(fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            'This uses the age group and a learning interest only. Nothing is published automatically.',
            style: AppTextStyles.caption(color: AppColors.textMuted),
          ),
          if (!widget.liveGeneration) ...[
            const SizedBox(height: 10),
            Text(
              'Connect the live assistant to generate a new idea. Saved results stay available.',
              style: AppTextStyles.caption(color: AppColors.textSecondary),
            ),
          ],
          if (busy) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(minHeight: 3),
            const SizedBox(height: 8),
            Text(
              'Generating a suggestion…',
              style: AppTextStyles.caption(color: AppColors.lavenderDark),
            ),
          ],
          if (_notice != null) ...[
            const SizedBox(height: 12),
            AIErrorState(
              title: _noticeTitle ?? 'Assistant paused',
              message: _notice!,
              onRetry: _noticeRetry ? _generate : null,
            ),
          ],
          if (result != null) ...[
            const SizedBox(height: 12),
            Text(result.title, style: AppTextStyles.cardTitle(fontSize: 16)),
            if (result.sections.isNotEmpty &&
                result.sections.first.body.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                result.sections.first.body,
                style: AppTextStyles.body(fontSize: 14),
              ),
            ],
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (widget.liveGeneration)
                FilledButton.icon(
                  key: const Key('parent-ai-recommend-generate'),
                  onPressed: busy ? null : _generate,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                  label: Text(
                    result == null
                        ? 'Generate suggestion'
                        : 'Generate another suggestion',
                  ),
                ),
              if (result != null) ...[
                OutlinedButton(
                  key: const Key('parent-ai-recommend-save'),
                  onPressed: () => AIResultRepository.instance.setSaved(
                    result.id,
                    !result.isSaved,
                  ),
                  child: Text(result.isSaved ? 'Saved' : 'Save suggestion'),
                ),
                OutlinedButton(
                  key: const Key('parent-ai-recommend-open'),
                  onPressed: () => openAIResultDetail(context, result.id),
                  child: const Text('Open full result'),
                ),
              ],
              TextButton(
                key: const Key('parent-ai-recommend-results'),
                onPressed: () => openAIResultsPage(context),
                child: const Text('Saved recommendations'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
