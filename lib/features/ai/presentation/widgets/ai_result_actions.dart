import 'package:flutter/material.dart';

import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class AIResultActions extends StatelessWidget {
  final bool saved;
  final bool busy;
  final VoidCallback onSaveToggle;
  final VoidCallback onCopy;
  final VoidCallback onRegenerate;
  final VoidCallback onRefine;
  final VoidCallback onViewPrompt;
  final VoidCallback? onFavorite;
  final bool favorite;
  final VoidCallback? onReview;
  final bool reviewed;
  final String? handoffLabel;
  final VoidCallback? onHandoff;
  final String? secondaryHandoffLabel;
  final VoidCallback? onSecondaryHandoff;

  const AIResultActions({
    super.key,
    required this.saved,
    required this.onSaveToggle,
    required this.onCopy,
    required this.onRegenerate,
    required this.onRefine,
    required this.onViewPrompt,
    this.onFavorite,
    this.favorite = false,
    this.onReview,
    this.reviewed = false,
    this.handoffLabel,
    this.onHandoff,
    this.secondaryHandoffLabel,
    this.onSecondaryHandoff,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children:
          [
                _action(
                  key: const Key('result-save'),
                  tooltip: saved ? 'Remove from Saved' : 'Save',
                  label: saved ? 'Remove from Saved' : 'Save',
                  icon: saved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  onPressed: onSaveToggle,
                ),
                _action(
                  key: const Key('result-again'),
                  tooltip: 'Generate Again',
                  label: 'Generate Again',
                  icon: Icons.refresh_rounded,
                  onPressed: busy ? null : onRegenerate,
                ),
                _action(
                  key: const Key('result-refine'),
                  tooltip: 'Refine',
                  label: 'Refine',
                  icon: Icons.edit_outlined,
                  onPressed: onRefine,
                ),
                _action(
                  key: const Key('result-copy'),
                  tooltip: 'Copy'.tr(),
                  label: 'Copy',
                  icon: Icons.copy_rounded,
                  onPressed: onCopy,
                ),
                _action(
                  key: const Key('result-prompt'),
                  tooltip: 'View Original Prompt',
                  label: 'View Original Prompt',
                  icon: Icons.notes_rounded,
                  onPressed: onViewPrompt,
                ),
                if (onFavorite != null)
                  _action(
                    key: const Key('result-favorite'),
                    tooltip: favorite ? 'Remove favorite' : 'Mark favorite',
                    label: favorite ? 'Favorited' : 'Favorite',
                    icon: favorite
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    onPressed: onFavorite,
                  ),
                if (onReview != null)
                  _action(
                    key: const Key('result-review'),
                    tooltip: 'Mark Reviewed',
                    label: reviewed ? 'Reviewed' : 'Mark Reviewed',
                    icon: Icons.fact_check_outlined,
                    onPressed: onReview,
                  ),
                if (handoffLabel != null && onHandoff != null)
                  _action(
                    key: const Key('result-handoff'),
                    tooltip: handoffLabel!,
                    label: handoffLabel!,
                    icon: Icons.open_in_new_rounded,
                    onPressed: onHandoff,
                  ),
                if (secondaryHandoffLabel != null && onSecondaryHandoff != null)
                  _action(
                    key: const Key('result-handoff-secondary'),
                    tooltip: secondaryHandoffLabel!,
                    label: secondaryHandoffLabel!,
                    icon: Icons.menu_book_rounded,
                    onPressed: onSecondaryHandoff,
                  ),
              ]
              .map(
                (child) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: child,
                ),
              )
              .toList(),
    );
  }

  Widget _action({
    required Key key,
    required String tooltip,
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: OutlinedButton.icon(
        key: key,
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: SmartNestPalette.active.textPrimary,
          minimumSize: const Size(44, 44),
          side:  BorderSide(color: SmartNestPalette.active.border),
        ),
      ),
    );
  }
}
