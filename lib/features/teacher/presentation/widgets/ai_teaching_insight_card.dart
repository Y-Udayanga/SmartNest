import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../../../data/models/classroom_model.dart';
import '../../../ai/data/models/ai_feature_type.dart';
import '../../../ai/data/models/ai_generation_phase.dart';
import '../../../ai/data/models/ai_result.dart';
import '../../../ai/data/repositories/ai_result_repository.dart';
import '../../../ai/domain/ai_account_session.dart';
import '../../../ai/presentation/controllers/ai_controller.dart';
import '../../../ai/presentation/navigation/ai_feature_pages.dart';
import '../../../ai/presentation/navigation/ai_result_handoff.dart';
import '../../../ai/presentation/screens/ai_results_screen.dart';
import '../../../ai/presentation/session/ai_copilot_session.dart';
import '../../../ai/presentation/widgets/ai_error_state.dart';

/// Marks a dashboard suggestion so it is not confused with a copilot chat.
const String teacherInsightSource = 'teaching-insight';

class AiTeachingInsightCard extends StatefulWidget {
  final String insightText;
  final VoidCallback onApplyToLessonPlan;
  final ValueChanged<String> onSuggestionRotated;
  final bool liveGeneration;
  final ClassroomModel? classroom;
  final AIController? assistant;

  const AiTeachingInsightCard({
    super.key,
    required this.insightText,
    required this.onApplyToLessonPlan,
    required this.onSuggestionRotated,
    this.liveGeneration = false,
    this.classroom,
    this.assistant,
  });

  @override
  State<AiTeachingInsightCard> createState() => _AiTeachingInsightCardState();
}

class _AiTeachingInsightCardState extends State<AiTeachingInsightCard> {
  final List<String> _demoSuggestions = [
    'Your class has enjoyed creative activities this week. Consider including a group art activity in your next lesson to encourage teamwork and color discovery.',
    'Morning phonics engagement was highest during the wooden letter trace game. Introducing 2-letter tactile blends could further support early readers.',
    'Outdoor balance beam activity showed 95% confident completion. Adding gentle hopscotch stepping will reinforce gross motor equilibrium.',
  ];

  int _currentIndex = 0;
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
  void didUpdateWidget(covariant AiTeachingInsightCard oldWidget) {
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

  void _rotateSuggestion() {
    setState(() {
      _currentIndex = (_currentIndex + 1) % _demoSuggestions.length;
      widget.onSuggestionRotated(_demoSuggestions[_currentIndex]);
    });
  }

  String get _age {
    final room = widget.classroom;
    if (room == null) return '3–4 years';
    return AICopilotSession.ageBandFor(room);
  }

  String get _roomName {
    final name = widget.classroom?.name.trim() ?? '';
    return name.isEmpty ? 'this classroom' : name;
  }

  Future<void> _generate() async {
    final again = _insightResult() != null;
    final lead = again
        ? 'Suggest a different gentle circle-time idea'
        : 'Suggest one gentle circle-time idea';
    setState(() {
      _notice = null;
      _noticeTitle = null;
      _noticeRetry = false;
    });
    await _assistant.submit(
      type: AIFeatureType.teacherCopilot,
      prompt:
          '$lead for $_roomName. Age group: $_age. Include a lesson title, duration, learning objectives, materials, activity steps, and a teaching tip.',
      parameters: {
        'source': teacherInsightSource,
        'ageBand': _age,
        if (widget.classroom != null) 'classroom': widget.classroom!.name,
        'duration': '15 minutes',
        'group': 'Circle time',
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

  AIResult? _insightResult() {
    final owner = AiAccountSession.instance.account?.id;
    if (owner == null || owner.isEmpty) return null;
    final latest = _assistant.latestResult;
    if (latest != null &&
        latest.ownerUserId == owner &&
        latest.parameters['source'] == teacherInsightSource) {
      return latest;
    }
    final saved = AIResultRepository.instance
        .resultsFor(owner)
        .where((result) => result.parameters['source'] == teacherInsightSource);
    if (saved.isEmpty) return null;
    return saved.first;
  }

  String _preview(AIResult result) {
    for (final section in result.sections) {
      if (section.heading == 'Learning objectives' &&
          section.bullets.isNotEmpty) {
        return section.bullets.join(' ');
      }
    }
    for (final section in result.sections) {
      if (section.body.trim().isNotEmpty) return section.body.trim();
      if (section.bullets.isNotEmpty) return section.bullets.join(' ');
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF7F2FF), Color(0xFFEFF7FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.lavenderDark.withValues(alpha: 0.25),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C6B48B8),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: widget.liveGeneration ? _liveBody() : _demoBody(),
    );
  }

  Widget _liveBody() {
    final result = _insightResult();
    final busy = _assistant.isBusy;
    final preview = result == null ? '' : _preview(result);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          width: double.infinity,
          height: 32,
          child: FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: AiBadge(
              label: 'SmartNest AI Teaching Insight',
              showSparkle: true,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Generate a classroom suggestion for $_roomName, ages $_age.',
          style: TeacherTextStyles.bodyText(
            fontSize: 13.5,
            height: 1.45,
            color: AppColors.primaryText,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Suggestions come from the assistant. Review them before use. Nothing is published automatically.',
          style: TeacherTextStyles.caption(
            fontSize: 11.5,
            color: AppColors.textMuted,
          ),
        ),
        if (busy) ...[
          const SizedBox(height: 14),
          const LinearProgressIndicator(minHeight: 3),
          const SizedBox(height: 8),
          Text(
            'Generating a suggestion…',
            style: TeacherTextStyles.caption(color: AppColors.lavenderDark),
          ),
        ],
        if (_notice != null) ...[
          const SizedBox(height: 14),
          AIErrorState(
            title: _noticeTitle ?? 'Assistant paused',
            message: _notice!,
            onRetry: _noticeRetry ? _generate : null,
          ),
        ],
        if (result != null) ...[
          const SizedBox(height: 14),
          Text(result.title, style: TeacherTextStyles.cardTitle(fontSize: 16)),
          if (preview.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              preview,
              style: TeacherTextStyles.bodyText(
                fontSize: 13.5,
                height: 1.45,
                color: AppColors.primaryText,
              ),
            ),
          ],
        ],
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final narrow = constraints.maxWidth < 420;
            Widget fit(Widget child) {
              if (!narrow) return child;
              return SizedBox(width: constraints.maxWidth, child: child);
            }

            final generateLabel = result == null
                ? 'Generate suggestion'
                : narrow
                ? 'Generate another'
                : 'Generate another suggestion';
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                fit(
                  FilledButton.icon(
                    key: const Key('teacher-ai-insight-generate'),
                    onPressed: busy ? null : _generate,
                    icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                    label: Text(generateLabel),
                  ),
                ),
                if (result != null) ...[
                  fit(
                    OutlinedButton(
                      key: const Key('teacher-ai-insight-save'),
                      onPressed: () => AIResultRepository.instance.setSaved(
                        result.id,
                        !result.isSaved,
                      ),
                      child: Text(result.isSaved ? 'Saved' : 'Save suggestion'),
                    ),
                  ),
                  fit(
                    OutlinedButton(
                      key: const Key('teacher-ai-insight-planner'),
                      onPressed: () =>
                          openResultInLessonPlanner(context, result),
                      child: const Text('Use in lesson planner'),
                    ),
                  ),
                  fit(
                    OutlinedButton(
                      key: const Key('teacher-ai-insight-open'),
                      onPressed: () => openAIResultDetail(context, result.id),
                      child: const Text('Open full result'),
                    ),
                  ),
                ],
                fit(
                  TextButton(
                    key: const Key('teacher-ai-insight-results'),
                    onPressed: () => openAIResultsPage(context),
                    child: const Text('Saved recommendations'),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _demoBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const AiBadge(
              label: 'SmartNest AI Teaching Insight',
              showSparkle: true,
            ),
            InkWell(
              onTap: _rotateSuggestion,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                child: Row(
                  children: [
                    const Icon(
                      Icons.refresh_rounded,
                      size: 14,
                      color: AppColors.lavenderDark,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Refresh',
                      style: TeacherTextStyles.caption(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.lavenderDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 2),
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lightbulb_outline_rounded,
                color: Color(0xFF8B5CF6),
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                widget.insightText,
                style: TeacherTextStyles.bodyText(
                  fontSize: 13.5,
                  height: 1.45,
                  color: AppColors.primaryText,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                '⚡ Demonstration suggestion based on simulated classroom trends.',
                style: TeacherTextStyles.caption(
                  fontSize: 10.5,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: widget.onApplyToLessonPlan,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.lavenderDark,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add_task_rounded, size: 14),
                  const SizedBox(width: 4),
                  Text(
                    'Apply to Plan',
                    style: TeacherTextStyles.button(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
