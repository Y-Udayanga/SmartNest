import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class AIChatBubble extends StatelessWidget {
  final String text;
  final bool fromUser;
  final bool pending;

  const AIChatBubble({
    super.key,
    required this.text,
    required this.fromUser,
    this.pending = false,
  });

  @override
  Widget build(BuildContext context) {
    final align = fromUser ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final color = fromUser ? AppColors.skyBlueLight : AppColors.lavenderLight;
    return Semantics(
      label: fromUser ? 'You said: $text' : 'Demo assistant: $text',
      child: Column(
        crossAxisAlignment: align,
        children: [
          Container(
            constraints: const BoxConstraints(maxWidth: 320),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(fromUser ? 18 : 6),
                bottomRight: Radius.circular(fromUser ? 6 : 18),
              ),
            ),
            child: Text(
              text,
              style: AppTextStyles.body(fontSize: 14.5, height: 1.4),
            ),
          ),
          if (!fromUser && !pending) ...[
            const SizedBox(height: 4),
            Text(
              'Sample draft',
              style: AppTextStyles.caption(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
