import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/contracts/ai_callable_client.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_result.dart';
import '../../data/services/firebase_ai_callable_client.dart';
import '../../domain/ai_account_session.dart';
import '../../services/gemini_ai_service.dart';
import '../controllers/ai_controller.dart';
import '../widgets/live_ai_panel.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class AIChatbotButton extends StatelessWidget {
  const AIChatbotButton({super.key});
  @override
  Widget build(BuildContext context) => FloatingActionButton.extended(
    heroTag: 'smartnest-chatbot',
    backgroundColor: AppColors.lavenderDark,
    foregroundColor: Colors.white,
    tooltip: 'SmartNest AI Chatbot'.tr(context),
    icon: const Icon(Icons.chat_bubble_outline_rounded),
    label: Text('AI Chat'.tr(context)),
    onPressed: () =>
        Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const AIChatbotScreen())),
  );
}

class AIChatbotScreen extends StatefulWidget {
  const AIChatbotScreen({super.key, this.assistant});
  final AIController? assistant;
  @override
  State<AIChatbotScreen> createState() => _AIChatbotScreenState();
}

class _AIChatbotScreenState extends State<AIChatbotScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <({String? question, AIResult? answer})>[];
  late final AIController _assistant;
  bool _pending = false;
  String? _error, _owner;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    _assistant =
        widget.assistant ??
        AIController.inject(
          GeminiAiService(
            gateway: const CallableAiGenerationGateway(
              client: FirebaseAiCallableClient(),
            ),
          ),
        );
    _owner = AiAccountSession.instance.account?.id;
    AiAccountSession.instance.addListener(_accountChanged);
  }

  void _accountChanged() {
    final owner = AiAccountSession.instance.account?.id;
    if (owner == _owner || !mounted) return;
    setState(() {
      _owner = owner;
      _generation++;
      _messages.clear();
      _pending = false;
      _error = null;
      _input.clear();
    });
  }

  @override
  void dispose() {
    AiAccountSession.instance.removeListener(_accountChanged);
    _generation++;
    _input.dispose();
    _scroll.dispose();
    if (widget.assistant == null && !_pending) _assistant.dispose();
    super.dispose();
  }

  String _clip(String value, int max) =>
      value.length <= max ? value : value.substring(0, max);
  Future<void> _send() async {
    final question = _input.text.trim();
    if (_pending || question.isEmpty) return;
    final generation = ++_generation;
    final previous = _messages
        .where((m) => m.answer != null)
        .lastOrNull
        ?.answer;
    final prompt =
        '${previous == null ? '' : 'Recent answer (context only): ${_clip(previous.content, 280)}\n'}Latest question: $question';
    setState(() {
      _messages.add((question: question, answer: null));
      _input.clear();
      _pending = true;
      _error = null;
    });
    _scrollDown();
    final result = await _assistant.submit(
      type: AIFeatureType.assistantChat,
      prompt: prompt,
      parameters: const {'ageBand': '3–5 years'},
    );
    if (!mounted || generation != _generation) {
      if (!mounted && widget.assistant == null) _assistant.dispose();
      return;
    }
    setState(() {
      _pending = false;
      if (result != null) {
        _messages.add((question: null, answer: result));
      } else {
        _error =
            _assistant.errorMessage ??
            'Another request is running. Please retry shortly.';
        _input.text = question;
      }
    });
    _scrollDown();
  }

  void _scrollDown() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && _scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  });
  String _cleanChatbotText(AIResult result) {
    if (result.sections.isNotEmpty) {
      final buffer = StringBuffer();
      for (final s in result.sections) {
        final h = LiveAiResponse.stripAiMarks(s.heading);
        final b = LiveAiResponse.stripAiMarks(s.body);
        if (h.isNotEmpty && h != 'Response') {
          buffer.writeln(h);
        }
        if (b.isNotEmpty) {
          buffer.writeln(b);
        }
        for (final bullet in s.bullets) {
          buffer.writeln('• ${LiveAiResponse.stripAiMarks(bullet)}');
        }
        buffer.writeln();
      }
      final text = buffer.toString().trim();
      if (text.isNotEmpty) return text;
    }
    return LiveAiResponse.stripAiMarks(
      result.content.isNotEmpty ? result.content : result.title,
    );
  }

  Widget _buildChatbotAiMessage(AIResult answer, SmartNestPalette palette) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(right: 32),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: palette.isDark
                    ? AppColors.lavenderDark.withValues(alpha: 0.25)
                    : AppColors.lavenderLight,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.lavenderDark.withValues(alpha: 0.3),
                ),
              ),
              child: const Center(
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 17,
                  color: AppColors.lavenderDark,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: palette.card,
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(20),
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                  border: Border.all(color: palette.border),
                  boxShadow: [
                    BoxShadow(
                      color: palette.shadow.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(
                      _cleanChatbotText(answer),
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 14.5,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Text(
                        DateFormat('h:mm a').format(answer.createdAt),
                        style: TextStyle(
                          fontSize: 10,
                          color: palette.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        title: Text('SmartNest AI Chatbot'.tr(context)),
        actions: [
          IconButton(
            tooltip: 'Clear conversation'.tr(context),
            onPressed: _pending
                ? null
                : () => setState(() {
                    _messages.clear();
                    _error = null;
                  }),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.all(16),
                children: [
                  if (_messages.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 42),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.auto_awesome_rounded,
                            color: AppColors.lavenderDark,
                            size: 44,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'What would you like help with?'.tr(context),
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Ask about nursery learning, classroom ideas or everyday routines. Keep names and private records out of your messages.'.tr(context),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  for (final message in _messages)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: message.question != null
                          ? Align(
                              alignment: Alignment.centerRight,
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: palette.isDark
                                      ? palette.skyTint.withValues(alpha: 0.18)
                                      : AppColors.lavenderLight,
                                  borderRadius: BorderRadius.circular(20),
                                  border: palette.isDark
                                      ? Border.all(color: palette.border)
                                      : null,
                                ),
                                child: SelectableText(
                                  message.question!,
                                  style: TextStyle(color: palette.textPrimary),
                                ),
                              ),
                            )
                          : _buildChatbotAiMessage(message.answer!, palette),
                    ),
                  if (_pending)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          const LinearProgressIndicator(color: AppColors.lavenderDark),
                          const SizedBox(height: 8),
                          Text(
                            'Waiting for the AI response…'.tr(context),
                            style: TextStyle(color: palette.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  if (_error != null)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.peachLight,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(_error!, key: const Key('chatbot-error')),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('chatbot-input'),
                      controller: _input,
                      enabled: !_pending,
                      maxLength: 400,
                      minLines: 1,
                      maxLines: 4,
                      style: TextStyle(color: palette.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Ask SmartNest…'.tr(context),
                        hintStyle: TextStyle(color: palette.textSecondary),
                        filled: true,
                        fillColor: palette.card,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide(color: palette.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide(color: palette.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: const BorderSide(
                            color: AppColors.skyBlueDark,
                            width: 1.6,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    key: const Key('chatbot-send'),
                    tooltip: 'Send message'.tr(context),
                    onPressed: _pending ? null : _send,
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
