import '../../../../core/config/dashboard_data_policy.dart';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../../auth/data/models/user_role.dart';
import '../../domain/ai_account_session.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_refine_request.dart';
import '../../data/models/ai_result.dart';
import '../../data/repositories/ai_result_repository.dart';
import '../controllers/ai_controller.dart';
import '../navigation/ai_result_handoff.dart';
import '../widgets/ai_assistant_scaffold.dart';
import '../widgets/ai_empty_state.dart';
import '../widgets/ai_error_state.dart';
import '../widgets/ai_loading_indicator.dart';
import '../widgets/ai_response_feedback.dart';
import '../widgets/ai_result_actions.dart';
import '../widgets/ai_result_presentation.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class AIResultDetailScreen extends StatefulWidget {
  final String resultId;
  final AIController? assistant;

  const AIResultDetailScreen({
    super.key,
    required this.resultId,
    this.assistant,
  });

  @override
  State<AIResultDetailScreen> createState() => _AIResultDetailScreenState();
}

class _AIResultDetailScreenState extends State<AIResultDetailScreen> {
  final _repository = AIResultRepository.instance;
  late final AIController _controller;
  late String _resultId;

  @override
  void initState() {
    super.initState();
    _controller = widget.assistant ?? AIController.instance;
    _resultId = widget.resultId;
    _repository.addListener(_refresh);
    _controller.addListener(_refresh);
  }

  @override
  void dispose() {
    _repository.removeListener(_refresh);
    _controller.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;
    final phase = WidgetsBinding.instance.schedulerPhase;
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

  AIResult? get _result => _repository.find(_resultId);

  Future<void> _copy(AIResult result) async {
    await Clipboard.setData(ClipboardData(text: result.shareText));
    if (!mounted) return;
    showAISnackBar(context, 'Copied the text for this session.');
  }

  Future<void> _generateAgain(AIResult result) async {
    final parameters = Map<String, String>.from(result.parameters);
    parameters['refinement'] = parameters['refinement'] == 'another'
        ? 'simpler'
        : 'another';
    final created = await _controller.submit(
      type: result.type,
      prompt: result.promptSnapshot,
      parameters: parameters,
    );
    if (!mounted || created == null) return;
    _repository.linkRefinement(created.id, result.id);
    setState(() => _resultId = created.id);
    showAISnackBar(
      context,
      'A new response was added. The earlier result is still in this session.',
    );
  }

  void _showPrompt(AIResult result) {
    final request = _repository.findRequest(result.requestId);
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Original prompt'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (request == null)
                  const Text(
                    'Original request is missing from this session. The saved snapshot is shown instead.',
                  )
                else
                  const Text(
                    'This request is still in the session. It was not sent to another person.',
                  ),
                const SizedBox(height: 12),
                Text(
                  result.promptSnapshot.isEmpty
                      ? 'No prompt was stored.'
                      : result.promptSnapshot,
                ),
                if (result.parameters.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (final entry in result.parameters.entries)
                    Text('${entry.key}: ${entry.value}'),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Close'.tr()),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return AIAssistantScaffold(
      title: 'AI Results & Recommendations',
      body: result == null
          ? const AIEmptyState(
              title: 'Result unavailable',
              message: 'This result is no longer in the current session.',
              icon: Icons.search_off_rounded,
            )
          : !result.hasDisplayContent
          ? const AIEmptyState(
              title: 'This result needs another look',
              message: 'The response did not include a title or idea. Generate again from the matching tool.',
              icon: Icons.error_outline_rounded,
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                const AiBadge(label: 'Demonstration'),
                const SizedBox(height: 8),
                Text(
                  DateFormat('MMM d, h:mm a').format(result.createdAt),
                  style: AppTextStyles.caption(),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _status('Generated Demo'),
                    if (result.isSaved) _status('Saved'),
                    if (result.isReviewed) _status('Reviewed'),
                    if (result.isFavorite) _status('Favorite'),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Reviewed means you looked at this response. It is not an outside approval.',
                  style: AppTextStyles.caption(),
                ),
                if (result.refinedFromId != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Updated from ${_repository.find(result.refinedFromId!)?.title ?? 'an earlier response'}.',
                    style: AppTextStyles.caption(),
                  ),
                ],
                const SizedBox(height: 12),
                AIResultPresentation(result: result),
                const SizedBox(height: 8),
                Text('Request', style: AppTextStyles.cardTitle(fontSize: 16)),
                const SizedBox(height: 6),
                Text(
                  result.promptSnapshot,
                  style: AppTextStyles.body(fontSize: 14.5),
                ),
                if (result.parameters.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  for (final entry in result.parameters.entries)
                    if (entry.value.isNotEmpty)
                      Text(
                        '${_parameterLabel(entry.key)}: ${entry.value}',
                        style: AppTextStyles.caption(),
                      ),
                ],
                const SizedBox(height: 12),
                Text(
                  'Source: ${AIResult.sourceLabel}',
                  style: AppTextStyles.caption(),
                ),
                const SizedBox(height: 4),
                Text(
                  result.attribution,
                  style: AppTextStyles.caption(color: context.palette.lavender),
                ),
                const SizedBox(height: 16),
                AIResultActions(
                  saved: result.isSaved,
                  favorite: result.isFavorite,
                  reviewed: result.isReviewed,
                  busy: _controller.isBusy,
                  onSaveToggle: () {
                    final next = !result.isSaved;
                    _repository.setSaved(result.id, next);
                    showAISnackBar(
                      context,
                      next ? 'Saved on this device for this session.' : 'Removed from saved ideas. The original request is unchanged.',
                    );
                  },
                  onCopy: () => _copy(result),
                  onRegenerate: () => _generateAgain(result),
                  onRefine: () {
                    Navigator.of(context).pop(
                      AIRefineRequest(
                        type: result.type,
                        prompt: result.promptSnapshot,
                        parameters: result.parameters,
                        sourceResultId: result.id,
                      ),
                    );
                  },
                  onViewPrompt: () => _showPrompt(result),
                  onFavorite: () =>
                      _repository.setFavorite(result.id, !result.isFavorite),
                  onReview: _canReview(result)
                      ? () => _repository.setReviewed(
                          result.id,
                          !result.isReviewed,
                        )
                      : null,
                  handoffLabel: _handoffLabel(result),
                  onHandoff: _handoffLabel(result) == null
                      ? null
                      : () => _handoff(result),
                  secondaryHandoffLabel: _storyLibraryLabel(result),
                  onSecondaryHandoff: _storyLibraryLabel(result) == null
                      ? null
                      : () {
                          _repository.setSaved(result.id, true);
                          confirmStoryLibrarySave(context);
                        },
                ),
                if (_controller.isBusy) ...[
                  const SizedBox(height: 16),
                  const AILoadingIndicator(
                    label: 'Preparing another response…',
                  ),
                ],
                if (_controller.canRetry) ...[
                  const SizedBox(height: 16),
                  AIErrorState(
                    message: _controller.errorMessage ?? 'Please try again.',
                    title: _controller.failureTitle,
                    onRetry: () => _generateAgain(result),
                  ),
                ],
                const SizedBox(height: 16),
                AIResponseFeedback(
                  value: result.feedback,
                  onChanged: (choice) =>
                      _repository.setFeedback(result.id, choice),
                ),
              ],
            ),
    );
  }

  bool _canReview(AIResult result) {
    final role = AiAccountSession.instance.role;
    if (role != UserRole.teacher) {
      return false;
    }
    return result.type == AIFeatureType.teacherCopilot ||
        result.type == AIFeatureType.activityGeneration ||
        result.type == AIFeatureType.storyGeneration;
  }

  String? _handoffLabel(AIResult result) {
    if (!DashboardDataPolicy.useFixtures) return null;
    final role = AiAccountSession.instance.role;
    switch (result.type) {
      case AIFeatureType.assistantChat:
      case AIFeatureType.adminInsights:
        return null;
      case AIFeatureType.teacherCopilot:
        return role == UserRole.teacher ? 'Use in Lesson Planner' : null;
      case AIFeatureType.activityGeneration:
        if (role == UserRole.teacher) return 'Use in Classroom Planning';
        if (role == UserRole.parent) return 'Use in Home Activities';
        return null;
      case AIFeatureType.storyGeneration:
        return role == UserRole.teacher ? 'Use in Lesson Planner' : null;
      case AIFeatureType.parentCoaching:
        return role == UserRole.parent ? 'View Related Home Activity' : null;
    }
  }

  String? _storyLibraryLabel(AIResult result) {
    if (!DashboardDataPolicy.useFixtures) return null;
    if (result.type != AIFeatureType.storyGeneration) return null;
    return 'Save to Story Library';
  }

  void _handoff(AIResult result) {
    final label = _handoffLabel(result);
    if (label == 'Use in Home Activities' ||
        label == 'View Related Home Activity') {
      openResultHomeActivity(context, result);
      return;
    }
    openResultInLessonPlanner(context, result);
  }

  String _parameterLabel(String key) {
    switch (key) {
      case 'ageBand':
        return 'Age group';
      case 'storySetting':
        return 'Setting';
      default:
        return key;
    }
  }

  Widget _status(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: context.palette.lavenderTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: AppTextStyles.caption()),
    );
  }
}
