import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../data/models/ai_result.dart';
import 'ai_assistant_scaffold.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class AIStoryReader extends StatefulWidget {
  final AIResult result;
  final bool teacher;
  final VoidCallback onSave;
  final VoidCallback onAnother;
  final ValueChanged<String> onRefine;
  final VoidCallback onReturnToForm;
  final VoidCallback onOpenResults;
  final VoidCallback? onPlanner;

  const AIStoryReader({
    super.key,
    required this.result,
    required this.teacher,
    required this.onSave,
    required this.onAnother,
    required this.onRefine,
    required this.onReturnToForm,
    required this.onOpenResults,
    required this.onPlanner,
  });

  @override
  State<AIStoryReader> createState() => _AIStoryReaderState();
}

class _AIStoryReaderState extends State<AIStoryReader> {
  int _page = 0;

  @override
  void didUpdateWidget(covariant AIStoryReader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.result.id != widget.result.id) _page = 0;
  }

  List<_StoryPage> get _pages {
    final result = widget.result;
    final story = _section('Story') ?? result.content;
    final paragraphs = story
        .split(RegExp(r'\n\s*\n'))
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    final pages = <_StoryPage>[
      _StoryPage(kind: 'Cover', text: result.title),
      for (var i = 0; i < paragraphs.length; i++)
        _StoryPage(kind: 'Page ${i + 1}', text: paragraphs[i]),
      _StoryPage(
        kind: 'Moral',
        text: _section('Moral') ?? 'Kindness grows when we share it.',
      ),
    ];
    return pages;
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final pages = _pages;
    final index = _page.clamp(0, pages.length - 1);
    final page = pages[index];
    final reduce = MediaQuery.disableAnimationsOf(context);
    final age = _section('Age group') ?? result.parameters['ageBand'] ?? '';
    final minutes = _section('Reading time') ?? '';
    final theme = _section('Theme') ?? result.parameters['theme'] ?? '';
    final name = _section('Character') ?? 'Friend';

    return Container(
      key: const Key('story-reader'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primarySkyBlue),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AiBadge(label: 'AI response'),
          const SizedBox(height: 10),
          Row(
            children: [
              _HeroBadge(emoji: storyEmoji(name)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  result.title,
                  style: AppTextStyles.cardTitle(fontSize: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (age.isNotEmpty) _pill(age),
              if (minutes.isNotEmpty) _pill(minutes),
              if (theme.isNotEmpty) _pill(theme),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: reduce
                ? Duration.zero
                : const Duration(milliseconds: 240),
            child: Container(
              key: ValueKey('story-page-$index-${result.id}'),
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 140),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.palette.skyTint,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    page.kind,
                    style: AppTextStyles.caption(color: AppColors.skyBlueDark),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    page.text,
                    style: AppTextStyles.body(fontSize: 16, height: 1.45),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              OutlinedButton(
                key: const Key('story-previous'),
                onPressed: index == 0
                    ? null
                    : () => setState(() => _page = index - 1),
                child: Text('Previous'.tr()),
              ),
              const SizedBox(width: 8),
              Text(
                '${index + 1} of ${pages.length}',
                style: AppTextStyles.caption(),
              ),
              const Spacer(),
              OutlinedButton(
                key: const Key('story-next'),
                onPressed: index == pages.length - 1
                    ? null
                    : () => setState(() => _page = index + 1),
                child: Text('Next'.tr()),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _outline(
                result.isSaved ? 'Remove saved story' : 'Save Story',
                Key('story-save-${result.id}'),
                widget.onSave,
              ),
              _outline(
                'Generate Another Story',
                const Key('story-again'),
                widget.onAnother,
              ),
              _outline(
                'Copy Story',
                const Key('story-copy'),
                () => _copy(context),
              ),
              _outline(
                'Return to Story Form',
                const Key('story-back-to-form'),
                widget.onReturnToForm,
              ),
              _outline(
                'Open AI Results',
                const Key('story-open-results'),
                widget.onOpenResults,
              ),
              _outline(
                'Make it shorter',
                Key('story-refine-shorter-${result.id}'),
                () => widget.onRefine('shorter'),
              ),
              _outline(
                'Make it longer',
                Key('story-refine-longer-${result.id}'),
                () => widget.onRefine('longer'),
              ),
              _outline(
                'Add more dialogue',
                Key('story-refine-dialogue-${result.id}'),
                () => widget.onRefine('dialogue'),
              ),
              _outline(
                'Use simpler words',
                Key('story-refine-simpler-${result.id}'),
                () => widget.onRefine('simpler'),
              ),
              _outline(
                'Change the ending',
                Key('story-refine-ending-${result.id}'),
                () => widget.onRefine('ending'),
              ),
              _outline(
                'Make it funnier',
                Key('story-refine-funnier-${result.id}'),
                () => widget.onRefine('funnier'),
              ),
              if (widget.teacher && widget.onPlanner != null)
                _outline(
                  'Use in Lesson Planner',
                  Key('story-planner-${result.id}'),
                  widget.onPlanner!,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: widget.result.shareText));
    if (!context.mounted) return;
    showAISnackBar(context, 'AI story copied.');
  }

  String? _section(String heading) {
    for (final section in widget.result.sections) {
      if (section.heading == heading && section.body.isNotEmpty) {
        return section.body;
      }
    }
    return null;
  }

  Widget _pill(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: context.palette.skyTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: AppTextStyles.caption(fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _outline(String label, Key key, VoidCallback onPressed) {
    return OutlinedButton(
      key: key,
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44)),
      child: Text(label),
    );
  }
}

class _StoryPage {
  final String kind;
  final String text;

  const _StoryPage({required this.kind, required this.text});
}

class _HeroBadge extends StatelessWidget {
  final String emoji;

  const _HeroBadge({required this.emoji});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.softYellow,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(emoji, style: const TextStyle(fontSize: 32)),
    );
  }
}

String storyEmoji(String name) {
  final lower = name.toLowerCase();
  if (lower.contains('tilly')) return '🧸';
  if (lower.contains('elia')) return '🐘';
  if (lower.contains('beep')) return '🤖';
  if (lower.contains('lila')) return '🦋';
  if (lower.contains('nova')) return '🧭';
  if (lower.contains('benny') || lower.contains('bunny')) return '🐰';
  return '📖';
}

String storyCharacterEmoji(String character) {
  return switch (character) {
    'Bunny' => '🐰',
    'Teddy Bear' => '🧸',
    'Little Elephant' => '🐘',
    'Friendly Robot' => '🤖',
    'Butterfly' => '🦋',
    'Little Explorer' => '🧭',
    'Custom Character' => '✏️',
    _ => '📖',
  };
}
