import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_refine_request.dart';
import '../../domain/ai_audience_context.dart';
import '../controllers/ai_controller.dart';
import '../widgets/ai_assistant_scaffold.dart';
import '../widgets/ai_chat_bubble.dart';
import '../widgets/ai_error_state.dart';
import '../widgets/ai_loading_indicator.dart';
import '../widgets/ai_message_composer.dart';
import '../widgets/suggestion_chip.dart';
import 'ai_result_detail_screen.dart';

class _CopilotMessage {
  final bool fromUser;
  final String text;
  final String? resultId;

  const _CopilotMessage({
    required this.fromUser,
    required this.text,
    this.resultId,
  });
}

class AITeacherCopilotScreen extends StatefulWidget {
  final String? initialPrompt;
  final ValueChanged<AIRefineRequest>? onRefine;

  const AITeacherCopilotScreen({super.key, this.initialPrompt, this.onRefine});

  @override
  State<AITeacherCopilotScreen> createState() => _AITeacherCopilotScreenState();
}

class _AITeacherCopilotScreenState extends State<AITeacherCopilotScreen> {
  final _composer = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final _controller = AIController.instance;
  late Map<String, String> _parameters;
  String? _validation;
  final List<_CopilotMessage> _messages = const [
    _CopilotMessage(
      fromUser: false,
      text: 'Hi! I can draft circle-time ideas from SmartNest sample content. Tell me what you would like to plan, then review it before you teach.',
    ),
  ].toList();

  @override
  void initState() {
    super.initState();
    _composer.text = widget.initialPrompt ?? '';
    _parameters = AIAudienceContext.defaultParameters(
      AIFeatureType.teacherCopilot,
    );
    _controller.prepareForScreen();
    _controller.addListener(_refresh);
  }

  @override
  void dispose() {
    _controller.removeListener(_refresh);
    _composer.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _send() async {
    final text = _composer.text.trim();
    if (text.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').length < 3) {
      setState(
        () => _validation =
            'Add a few words so the demo assistant knows what to suggest.',
      );
      return;
    }
    setState(() {
      _validation = null;
      _messages.add(_CopilotMessage(fromUser: true, text: text));
      _composer.clear();
    });
    _scrollToEnd();
    final result = await _controller.submit(
      type: AIFeatureType.teacherCopilot,
      prompt: text,
      parameters: _parameters,
    );
    if (!mounted) return;
    if (result != null) {
      setState(() {
        _messages.add(
          _CopilotMessage(
            fromUser: false,
            text: result.content,
            resultId: result.id,
          ),
        );
      });
    }
    _scrollToEnd();
  }

  Future<void> _retry() async {
    final result = await _controller.retry();
    if (!mounted || result == null) return;
    setState(() {
      _messages.add(
        _CopilotMessage(
          fromUser: false,
          text: result.content,
          resultId: result.id,
        ),
      );
    });
    _scrollToEnd();
  }

  Future<void> _openResult(String id) async {
    final refine = await Navigator.of(context).push<AIRefineRequest>(
      MaterialPageRoute(builder: (_) => AIResultDetailScreen(resultId: id)),
    );
    if (!mounted || refine == null) return;
    if (refine.type == AIFeatureType.teacherCopilot) {
      _composer.text = refine.prompt;
      _focus.requestFocus();
      return;
    }
    widget.onRefine?.call(refine);
  }

  @override
  Widget build(BuildContext context) {
    final feature = AIFeatureType.teacherCopilot;
    return AIAssistantScaffold(
      title: feature.title,
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              children: [
                Text(
                  'Demonstration chat. Replies are sample teaching ideas, not a live analysis of your class.',
                  style: AppTextStyles.caption(),
                ),
                const SizedBox(height: 12),
                Text('Group', style: AppTextStyles.bodyMedium(fontSize: 14)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final choice in feature.parameterGroups.first.choices)
                      SuggestionChip(
                        label: choice,
                        accent: feature.accent,
                        selected: _parameters['group'] == choice,
                        onTap: () =>
                            setState(() => _parameters['group'] = choice),
                      ),
                  ],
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
                        onTap: () => setState(() => _composer.text = starter),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                for (final message in _messages) ...[
                  Align(
                    alignment: message.fromUser
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: AIChatBubble(
                      text: message.text,
                      fromUser: message.fromUser,
                    ),
                  ),
                  if (message.resultId != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => _openResult(message.resultId!),
                        child: const Text('Open result'),
                      ),
                    ),
                  const SizedBox(height: 10),
                ],
                if (_controller.isBusy)
                  const AILoadingIndicator(label: 'Drafting a demo plan…'),
                if (_controller.canRetry)
                  AIErrorState(
                    message: _controller.errorMessage ?? 'Please try again.',
                    onRetry: _retry,
                  ),
              ],
            ),
          ),
          Material(
            color: AppColors.backgroundCream,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: AIMessageComposer(
                controller: _composer,
                focusNode: _focus,
                busy: _controller.isBusy,
                errorText: _validation,
                onChanged: (_) {
                  if (_validation != null) setState(() => _validation = null);
                },
                onSend: _send,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
