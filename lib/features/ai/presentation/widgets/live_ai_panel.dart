import '../../domain/ai_account_session.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_result.dart';
import '../controllers/ai_controller.dart';
import '../navigation/ai_feature_pages.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// Dashboard generation has no sample-answer or rotating-suggestion path.
class LiveAiPanel extends StatefulWidget {
  const LiveAiPanel({
    super.key,
    required this.title,
    required this.type,
    required this.contextKey,
    required this.prompt,
    required this.parameters,
    required this.source,
    this.assistant,
  });
  final String title, contextKey, source;
  final AIFeatureType type;
  final String Function() prompt;
  final Map<String, String> parameters;
  final AIController? assistant;

  @override
  State<LiveAiPanel> createState() => _LiveAiPanelState();
}

class _LiveAiPanelState extends State<LiveAiPanel> {
  AIController get _assistant => widget.assistant ?? AIController.instance;
  AIResult? _result;
  String? _error;
  bool _pending = false;
  int _generation = 0;
  String? _owner;
  @override
  void initState() {
    super.initState();
    _owner = AiAccountSession.instance.account?.id;
    AiAccountSession.instance.addListener(_accountChanged);
  }

  void _accountChanged() {
    final owner = AiAccountSession.instance.account?.id;
    if (owner == _owner || !mounted) return;
    setState(() {
      _owner = owner;
      _generation++;
      _result = null;
      _error = null;
      _pending = false;
    });
  }

  @override
  void dispose() {
    AiAccountSession.instance.removeListener(_accountChanged);
    super.dispose();
  }

  @override
  void didUpdateWidget(LiveAiPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contextKey != widget.contextKey ||
        oldWidget.assistant != widget.assistant) {
      _generation++;
      _result = null;
      _error = null;
      _pending = false;
    }
  }

  Future<void> _generate() async {
    final generation = ++_generation;
    setState(() {
      _pending = true;
      _error = null;
    });
    final result = await _assistant.submit(
      type: widget.type,
      prompt: widget.prompt(),
      parameters: {...widget.parameters, 'source': widget.source},
    );
    if (!mounted || generation != _generation) return;
    setState(() {
      _pending = false;
      if (result != null) {
        _result = result;
      } else {
        _error =
            _assistant.errorMessage ??
            'Another request is running. Please try again when it finishes.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.type.accent;
    final isDark = context.palette.isDark;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? context.palette.card : null,
        gradient: isDark
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [widget.type.tint, Colors.white],
              ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: isDark ? context.palette.border : color.withValues(alpha: 0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: isDark ? 0.02 : 0.07),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: AppTextStyles.cardTitle(
                        fontSize: 17,
                        color: context.palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Fresh responses from your AI assistant',
                      style: AppTextStyles.caption(
                        fontSize: 11.5,
                        color: isDark ? context.palette.textSecondary : color,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_pending) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                color: color,
                backgroundColor: color.withValues(alpha: 0.12),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Generating a fresh response…',
              style: AppTextStyles.body(fontSize: 13),
            ),
          ] else if (_error != null)
            Container(
              key: Key('${widget.source}-error'),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.palette.surfaceFor(const Color(0xFFFFF3E9)),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: context.palette.peach,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _error!,
                      style: AppTextStyles.body(fontSize: 13),
                    ),
                  ),
                ],
              ),
            )
          else if (_result == null)
            Text(
              'Generate a response when you need one. Suggestions are created from the current context and are ready for your review.',
              style: AppTextStyles.body(
                fontSize: 13,
                color: SmartNestPalette.active.textSecondary,
              ),
            ),
          if (_result != null) ...[
            if (_pending || _error != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  'Previous response',
                  style: AppTextStyles.caption(),
                ),
              ),
            const SizedBox(height: 12),
            LiveAiResponse(result: _result!),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                key: Key('${widget.source}-generate'),
                style: FilledButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                ),
                onPressed: _pending ? null : _generate,
                icon: Icon(
                  _result == null
                      ? Icons.auto_awesome_rounded
                      : Icons.refresh_rounded,
                  size: 18,
                ),
                label: Text(
                  _pending
                      ? 'Generating…'
                      : _result == null
                      ? 'Generate response'
                      : 'Generate again',
                ),
              ),
              if (_result != null) ...[
                OutlinedButton.icon(
                  onPressed: () => openAIResultDetail(context, _result!.id),
                  icon: const Icon(Icons.open_in_new_rounded, size: 17),
                  label: const Text('Full response'),
                ),
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: _result!.shareText),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Response copied')),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy_rounded, size: 17),
                  label: Text('Copy'.tr()),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Displays provider content as ordered, selectable sections rather than JSON
/// dumps, simulated typing, or generated-looking sample text.
class LiveAiResponse extends StatelessWidget {
  const LiveAiResponse({super.key, required this.result, this.compact = false});
  final AIResult result;
  final bool compact;

  static String stripAiMarks(String text) {
    return text
        // Remove leading markdown header marks like "# ", "## ", "### ", "#### "
        .replaceAll(RegExp(r'^#+\s*', multiLine: true), '')
        // Remove inline standalone markdown header markers e.g. "### " or "## "
        .replaceAll(RegExp(r'(^|\s)#{1,6}\s+'), ' ')
        // Clean bold/italic asterisks markdown markers e.g. **Heading** -> Heading
        .replaceAll(RegExp(r'\*\*([^*]+)\*\*'), r'$1')
        .replaceAll(RegExp(r'\*([^*]+)\*'), r'$1')
        // Remove gemini 3.8 / gemini mentions if present in response
        .replaceAll(
          RegExp(r'gemini[\s-]*3\.8[\s-]*flash', caseSensitive: false),
          'SmartNest AI',
        )
        .replaceAll(
          RegExp(r'gemini[\s-]*3\.8', caseSensitive: false),
          'SmartNest AI',
        )
        .trim();
  }

  List<AIResultSection> _sections() {
    if (result.sections.isNotEmpty) {
      return result.sections
          .map(
            (s) => AIResultSection(
              heading: stripAiMarks(s.heading),
              body: stripAiMarks(s.body),
              bullets: s.bullets.map(stripAiMarks).toList(),
            ),
          )
          .toList();
    }
    final chunks = result.content.split(
      RegExp(r'(?=^#{1,3}\s)', multiLine: true),
    );
    return chunks.where((text) => text.trim().isNotEmpty).map((text) {
      final lines = text.trim().split('\n');
      final heading = lines.first.startsWith('#')
          ? lines.removeAt(0).replaceFirst(RegExp(r'^#+\s*'), '').trim()
          : 'Response';
      return AIResultSection(
        heading: stripAiMarks(heading),
        body: stripAiMarks(lines.join('\n').trim()),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final sections = _sections();
    final isDark = context.palette.isDark;
    const colors = [
      Color(0xFFEAF2FE),
      Color(0xFFE9F6EF),
      Color(0xFFFFF2E6),
      Color(0xFFF2EDFC),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _chip(
              context,
              result.isSafetyRedirect ? 'Guidance notice' : 'AI response',
              result.type.accent,
            ),
            _chip(
              context,
              DateFormat('MMM d · h:mm a').format(result.createdAt),
              context.palette.textSecondary,
            ),
          ],
        ),
        const SizedBox(height: 12),
        SelectableText(
          stripAiMarks(result.title),
          style: AppTextStyles.cardTitle(
            fontSize: compact ? 16 : 19,
            color: context.palette.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        if (result.sections.isNotEmpty &&
            result.content.trim() != result.title.trim() &&
            !result.content.trimLeft().startsWith('{') &&
            result.content.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SelectableText(
              stripAiMarks(result.content),
              style: AppTextStyles.body(
                fontSize: 13.5,
                height: 1.5,
                color: context.palette.textPrimary,
              ),
            ),
          ),
        for (var i = 0; i < sections.length && (!compact || i < 2); i++)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: isDark ? context.palette.card : colors[i % colors.length],
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: isDark
                    ? context.palette.border
                    : colors[i % colors.length].withValues(alpha: 0.8),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sections[i].heading,
                  style: AppTextStyles.cardTitle(
                    fontSize: 13.5,
                    color: context.palette.textPrimary,
                  ),
                ),
                if (sections[i].body.trim().isNotEmpty) ...[
                  const SizedBox(height: 7),
                  SelectableText(
                    sections[i].body,
                    style: AppTextStyles.body(
                      fontSize: 13,
                      height: 1.5,
                      color: context.palette.textPrimary,
                    ),
                  ),
                ],
                for (final bullet in sections[i].bullets)
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 16,
                          color: result.type.accent,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SelectableText(
                            bullet,
                            style: AppTextStyles.body(
                              fontSize: 13,
                              height: 1.5,
                              color: context.palette.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _chip(BuildContext context, String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: context.palette.card,
      borderRadius: BorderRadius.circular(30),
      border: Border.all(
        color: context.palette.isDark
            ? context.palette.border
            : color.withValues(alpha: 0.18),
      ),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: context.palette.isDark ? context.palette.textPrimary : color,
      ),
    ),
  );
}
