import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../data/models/ai_result.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class AITeachingAnswerCard extends StatefulWidget {
  final AIResult result;
  final ValueChanged<String> onRefine;
  final VoidCallback onSaveToggle;
  final VoidCallback onOpen;
  final VoidCallback onViewSaved;
  final VoidCallback onUseInPlanner;

  const AITeachingAnswerCard({
    super.key,
    required this.result,
    required this.onRefine,
    required this.onSaveToggle,
    required this.onOpen,
    required this.onViewSaved,
    required this.onUseInPlanner,
  });

  @override
  State<AITeachingAnswerCard> createState() => _AITeachingAnswerCardState();
}

class _AITeachingAnswerCardState extends State<AITeachingAnswerCard> {
  final Set<String> _open = {'Steps'};

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final age =
        _sectionBody('Age group') ??
        result.parameters['ageBand'] ??
        'Not specified';
    final duration =
        _sectionBody('Duration') ??
        result.parameters['duration'] ??
        'Not specified';
    final details = result.sections.where(
      (section) =>
          section.heading != 'Age group' && section.heading != 'Duration',
    );

    return Container(
      key: Key('copilot-answer-${result.id}'),
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.secondaryMintGreen),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AiBadge(label: 'AI response'),
          const SizedBox(height: 8),
          Text(result.title, style: AppTextStyles.cardTitle(fontSize: 17)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _metaChip(Icons.cake_outlined, 'Age group: $age'),
              _metaChip(Icons.timer_outlined, 'Duration: $duration'),
            ],
          ),
          const SizedBox(height: 8),
          for (final section in details) _sectionTile(section),
          const SizedBox(height: 8),
          Text(
            'Refine this response',
            style: AppTextStyles.bodyMedium(fontSize: 13.5),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _refine('Make it simpler', 'simpler'),
              _refine('Make it more creative', 'creative'),
              _refine('Use fewer materials', 'fewer'),
              _refine('Adapt for younger children', 'younger'),
              _refine('Suggest another idea', 'another'),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _action(
                key: Key('copilot-save-${result.id}'),
                icon: result.isSaved
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                label: result.isSaved ? 'Saved' : 'Save result',
                onPressed: widget.onSaveToggle,
              ),
              _action(
                key: Key('copilot-open-${result.id}'),
                icon: Icons.open_in_new_rounded,
                label: 'Open details',
                onPressed: widget.onOpen,
              ),
              _action(
                key: Key('copilot-view-saved-${result.id}'),
                icon: Icons.bookmarks_outlined,
                label: 'View saved',
                onPressed: widget.onViewSaved,
              ),
              _action(
                key: Key('copilot-planner-${result.id}'),
                icon: Icons.menu_book_rounded,
                label: 'Use in Lesson Planner',
                onPressed: widget.onUseInPlanner,
              ),
            ],
          ),
        ],
      ),
    );
  }

  String? _sectionBody(String heading) {
    for (final section in widget.result.sections) {
      if (section.heading == heading && section.body.isNotEmpty) {
        return section.body;
      }
    }
    return null;
  }

  Widget _metaChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: context.palette.mintTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.mintGreenDark),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.caption(
              color: AppColors.mintGreenDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTile(AIResultSection section) {
    final open = _open.contains(section.heading);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Material(
        color: context.palette.background,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            setState(() {
              if (open) {
                _open.remove(section.heading);
              } else {
                _open.add(section.heading);
              }
            });
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        section.heading,
                        style: AppTextStyles.bodyMedium(fontSize: 14.5),
                      ),
                    ),
                    Icon(
                      open
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      color: context.palette.textSecondary,
                    ),
                  ],
                ),
                if (open) ...[
                  if (section.body.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(section.body, style: AppTextStyles.body(fontSize: 14)),
                  ],
                  for (final bullet in section.bullets)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '• $bullet',
                        style: AppTextStyles.body(fontSize: 14),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _refine(String label, String key) {
    return OutlinedButton(
      key: Key('copilot-refine-$key-${widget.result.id}'),
      onPressed: () => widget.onRefine(key),
      style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44)),
      child: Text(label),
    );
  }

  Widget _action({
    required Key key,
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton.icon(
      key: key,
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44)),
    );
  }
}
