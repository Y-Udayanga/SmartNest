import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_refine_request.dart';
import '../../data/models/ai_result.dart';
import '../../data/repositories/ai_result_repository.dart';
import '../controllers/ai_controller.dart';
import '../widgets/ai_assistant_scaffold.dart';
import '../widgets/ai_empty_state.dart';
import '../widgets/ai_error_state.dart';
import '../widgets/ai_loading_indicator.dart';
import '../widgets/ai_response_feedback.dart';
import '../widgets/ai_result_actions.dart';

class AIResultDetailScreen extends StatefulWidget {
  final String resultId;

  const AIResultDetailScreen({super.key, required this.resultId});

  @override
  State<AIResultDetailScreen> createState() => _AIResultDetailScreenState();
}

class _AIResultDetailScreenState extends State<AIResultDetailScreen> {
  final _repository = AIResultRepository.instance;
  final _controller = AIController.instance;
  final _content = TextEditingController();
  late String _resultId;

  @override
  void initState() {
    super.initState();
    _resultId = widget.resultId;
    _content.text = _repository.find(_resultId)?.content ?? '';
    _repository.addListener(_refresh);
    _controller.addListener(_refresh);
  }

  @override
  void dispose() {
    _repository.removeListener(_refresh);
    _controller.removeListener(_refresh);
    _content.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  AIResult? get _result => _repository.find(_resultId);

  Future<void> _copy(AIResult result) async {
    _repository.setContent(result.id, _content.text);
    final latest = _repository.find(result.id) ?? result;
    await Clipboard.setData(ClipboardData(text: latest.shareText));
    if (!mounted) return;
    showAISnackBar(context, 'Copied the demo text for this session.');
  }

  Future<void> _regenerate(AIResult result) async {
    _repository.setContent(result.id, _content.text);
    final created = await _controller.submit(
      type: result.type,
      prompt: result.promptSnapshot,
      parameters: result.parameters,
    );
    if (!mounted || created == null) return;
    _content.text = created.content;
    setState(() => _resultId = created.id);
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return AIAssistantScaffold(
      title: 'Demo result',
      body: result == null
          ? const AIEmptyState(
              title: 'Result unavailable',
              message: 'This sample is no longer in the current session.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Row(
                  children: [
                    Icon(result.type.icon, color: result.type.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        result.type.title,
                        style: AppTextStyles.bodyMedium(
                          color: result.type.accent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  result.title,
                  style: AppTextStyles.sectionHeading(fontSize: 24),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('MMM d, h:mm a').format(result.createdAt),
                  style: AppTextStyles.caption(),
                ),
                const SizedBox(height: 12),
                Text(
                  'You can edit this demo text before you copy it. Edits stay on this device for this session.',
                  style: AppTextStyles.caption(),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _content,
                  minLines: 5,
                  maxLines: 12,
                  onChanged: (value) =>
                      _repository.setContent(result.id, value),
                  decoration: const InputDecoration(labelText: 'Demo text'),
                ),
                for (final section in result.sections) ...[
                  const SizedBox(height: 14),
                  Text(
                    section.heading,
                    style: AppTextStyles.cardTitle(fontSize: 16),
                  ),
                  if (section.body.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      section.body,
                      style: AppTextStyles.body(fontSize: 14.5),
                    ),
                  ],
                  for (final bullet in section.bullets)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '• $bullet',
                        style: AppTextStyles.body(fontSize: 14.5),
                      ),
                    ),
                ],
                const SizedBox(height: 16),
                Text(
                  'Source: ${AIResult.sourceLabel}',
                  style: AppTextStyles.caption(),
                ),
                const SizedBox(height: 4),
                Text(
                  AIResult.demoDisclaimer,
                  style: AppTextStyles.caption(color: AppColors.lavenderDark),
                ),
                const SizedBox(height: 16),
                AIResultActions(
                  saved: result.isSaved,
                  busy: _controller.isBusy,
                  onSaveToggle: () {
                    final next = !result.isSaved;
                    _repository.setSaved(result.id, next);
                    showAISnackBar(
                      context,
                      next
                          ? 'Saved on this device for this session.'
                          : 'Removed from saved ideas.',
                    );
                  },
                  onCopy: () => _copy(result),
                  onRegenerate: () => _regenerate(result),
                  onRefine: () {
                    Navigator.of(context).pop(
                      AIRefineRequest(
                        type: result.type,
                        prompt: result.promptSnapshot,
                      ),
                    );
                  },
                ),
                if (_controller.isBusy) ...[
                  const SizedBox(height: 16),
                  const AILoadingIndicator(label: 'Preparing another demo…'),
                ],
                if (_controller.canRetry) ...[
                  const SizedBox(height: 16),
                  AIErrorState(
                    message: _controller.errorMessage ?? 'Please try again.',
                    onRetry: () => _regenerate(result),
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
}
