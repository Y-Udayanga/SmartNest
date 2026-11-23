import 'package:flutter/material.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_generation_phase.dart';
import '../../data/models/ai_refine_request.dart';
import '../../data/repositories/ai_result_repository.dart';
import '../../domain/ai_audience_context.dart';
import '../controllers/ai_controller.dart';
import '../widgets/ai_assistant_scaffold.dart';
import '../widgets/ai_section_card.dart';
import '../widgets/ai_empty_state.dart';
import '../widgets/ai_error_state.dart';
import '../widgets/ai_loading_indicator.dart';
import '../widgets/ai_prompt_input.dart';
import '../widgets/ai_result_card.dart';
import '../widgets/suggestion_chip.dart';
import 'ai_result_detail_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class AIStudioScreen extends StatefulWidget {
  final AIFeatureType feature;
  final String? initialPrompt;
  final ValueChanged<AIRefineRequest>? onRefine;
  final AIController? assistant;

  const AIStudioScreen({
    super.key,
    required this.feature,
    this.initialPrompt,
    this.onRefine,
    this.assistant,
  });

  @override
  State<AIStudioScreen> createState() => _AIStudioScreenState();
}

class _AIStudioScreenState extends State<AIStudioScreen> {
  final _prompt = TextEditingController();
  final _focus = FocusNode();
  final _repository = AIResultRepository.instance;
  late final AIController _controller;
  late Map<String, String> _parameters;
  String? _resultId;

  @override
  void initState() {
    super.initState();
    _controller = widget.assistant ?? AIController.instance;
    _prompt.text = widget.initialPrompt ?? '';
    _parameters = AIAudienceContext.defaultParameters(widget.feature);
    _controller.prepareForScreen();
    _controller.addListener(_refresh);
    _repository.addListener(_refresh);
  }

  @override
  void dispose() {
    _controller.removeListener(_refresh);
    _repository.removeListener(_refresh);
    _prompt.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _generate() async {
    final result = await _controller.submit(
      type: widget.feature,
      prompt: _prompt.text,
      parameters: _parameters,
    );
    if (!mounted || result == null) return;
    setState(() => _resultId = result.id);
  }

  Future<void> _openResult() async {
    final id = _resultId;
    if (id == null) return;
    final refine = await Navigator.of(context).push<AIRefineRequest>(
      MaterialPageRoute(builder: (_) => AIResultDetailScreen(resultId: id)),
    );
    if (!mounted || refine == null) return;
    if (refine.type == widget.feature) {
      _prompt.text = refine.prompt;
      _focus.requestFocus();
      return;
    }
    widget.onRefine?.call(refine);
  }

  @override
  Widget build(BuildContext context) {
    final feature = widget.feature;
    final result = _resultId == null ? null : _repository.find(_resultId!);
    final validationError =
        _controller.phase == AIGenerationPhase.error && !_controller.canRetry
        ? _controller.errorMessage
        : null;

    return AIAssistantScaffold(
      title: feature.title,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          AISectionCard(
            accent: feature.accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: context.palette.surfaceFor(feature.tint),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    feature.icon,
                    color: context.palette.accentFor(feature.accent),
                    size: 28,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  feature.title,
                  style: AppTextStyles.screenTitle(fontSize: 24),
                ),
                const SizedBox(height: 6),
                Text(
                  feature.studioIntro,
                  style: AppTextStyles.body(
                    color: context.palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AISectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AIPromptInput(
                  controller: _prompt,
                  focusNode: _focus,
                  errorText: validationError,
                  onChanged: (_) => _controller.clearValidationError(),
                ),
                const SizedBox(height: 14),
                for (final group in feature.parameterGroups) ...[
                  Text(
                    group.label,
                    style: AppTextStyles.bodyMedium(fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final choice in group.choices)
                        SuggestionChip(
                          label: choice,
                          selected: _parameters[group.key] == choice,
                          accent: feature.accent,
                          onTap: () =>
                              setState(() => _parameters[group.key] = choice),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                  'Choose options for a general educational idea. These options do not update child records.',
                  style: AppTextStyles.caption(fontSize: 12),
                ),
                const SizedBox(height: 12),
                Text(
                  'Try a starter',
                  style: AppTextStyles.bodyMedium(fontSize: 14),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final starter in feature.starterPrompts)
                      SuggestionChip(
                        label: starter,
                        accent: feature.accent,
                        onTap: () {
                          _prompt.text = starter;
                          _controller.clearValidationError();
                          setState(() {});
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('ai-generate-button'),
            onPressed: _controller.isBusy ? null : _generate,
            style: FilledButton.styleFrom(
              backgroundColor: feature.accent,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            child: Text(_controller.isBusy ? 'Generating…' : 'Generate idea'),
          ),
          const SizedBox(height: 16),
          if (_controller.isBusy)
            AILoadingIndicator(
              label: _controller.status == AiAssistantStatus.loading
                  ? 'Checking your request…'
                  : 'Generating a suggestion…',
            ),
          if (_controller.canRetry)
            AIErrorState(
              message: _controller.errorMessage ?? 'Please try again.',
              title: _controller.failureTitle,
              onRetry: () async {
                final created = await _controller.retry();
                if (!mounted || created == null) return;
                setState(() => _resultId = created.id);
              },
            ),
          if (result != null) ...[
            const SizedBox(height: 8),
            AIResultCard(result: result, onOpen: _openResult),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _openResult,
                child: const Text('Open result'),
              ),
            ),
          ] else if (!_controller.isBusy &&
              _controller.phase != AIGenerationPhase.error)
            AIEmptyState(
              compact: true,
              title: 'No result yet',
              message: 'Add an idea and generate a response. You can review it before using it.',
            ),
        ],
      ),
    );
  }
}
