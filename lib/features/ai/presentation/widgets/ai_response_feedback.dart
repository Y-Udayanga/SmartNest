import 'package:flutter/material.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/ai_result.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class AIResponseFeedback extends StatelessWidget {
  final AIFeedbackChoice value;
  final ValueChanged<AIFeedbackChoice> onChanged;

  const AIResponseFeedback({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Was this sample useful?',
          style: AppTextStyles.bodyMedium(fontSize: 14),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _choice(
              context,
              label: 'Helpful',
              icon: Icons.thumb_up_alt_outlined,
              selected: value == AIFeedbackChoice.helpful,
              onTap: () => onChanged(
                value == AIFeedbackChoice.helpful
                    ? AIFeedbackChoice.none
                    : AIFeedbackChoice.helpful,
              ),
            ),
            _choice(
              context,
              label: 'Not helpful',
              icon: Icons.thumb_down_alt_outlined,
              selected: value == AIFeedbackChoice.notHelpful,
              onTap: () => onChanged(
                value == AIFeedbackChoice.notHelpful
                    ? AIFeedbackChoice.none
                    : AIFeedbackChoice.notHelpful,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _choice(
    BuildContext context, {
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: selected
            ? context.palette.lavender
            : context.palette.textPrimary,
        backgroundColor: selected
            ? context.palette.lavenderTint
            : context.palette.card,
        minimumSize: const Size(44, 44),
        side: BorderSide(
          color: selected ? context.palette.lavender : context.palette.border,
        ),
      ),
    );
  }
}
