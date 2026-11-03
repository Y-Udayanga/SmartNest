import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class AIResultActions extends StatelessWidget {
  final bool saved;
  final bool busy;
  final VoidCallback onSaveToggle;
  final VoidCallback onCopy;
  final VoidCallback onRegenerate;
  final VoidCallback onRefine;

  const AIResultActions({
    super.key,
    required this.saved,
    required this.onSaveToggle,
    required this.onCopy,
    required this.onRegenerate,
    required this.onRefine,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _action(
          tooltip: saved ? 'Remove saved result' : 'Save result',
          label: saved ? 'Saved' : 'Save',
          icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          onPressed: onSaveToggle,
        ),
        _action(
          tooltip: 'Copy text',
          label: 'Copy',
          icon: Icons.copy_rounded,
          onPressed: onCopy,
        ),
        _action(
          tooltip: 'Regenerate demo',
          label: 'Regenerate',
          icon: Icons.refresh_rounded,
          onPressed: busy ? null : onRegenerate,
        ),
        _action(
          tooltip: 'Refine request',
          label: 'Refine',
          icon: Icons.edit_outlined,
          onPressed: onRefine,
        ),
      ],
    );
  }

  Widget _action({
    required String tooltip,
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryText,
          minimumSize: const Size(44, 44),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
      ),
    );
  }
}
