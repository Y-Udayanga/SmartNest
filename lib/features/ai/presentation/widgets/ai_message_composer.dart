import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class AIMessageComposer extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final VoidCallback? onSend;
  final bool busy;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final String hintText;
  final String labelText;

  const AIMessageComposer({
    super.key,
    required this.controller,
    this.focusNode,
    required this.onSend,
    this.busy = false,
    this.errorText,
    this.onChanged,
    this.hintText = 'Ask for a classroom idea',
    this.labelText = 'Message',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                key: const Key('ai-composer-field'),
                controller: controller,
                focusNode: focusNode,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                onChanged: onChanged,
                decoration: InputDecoration(
                  hintText: hintText,
                  labelText: labelText,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Semantics(
              button: true,
              label: 'Send message',
              child: IconButton.filled(
                key: const Key('ai-send-button'),
                tooltip: 'Send message',
                onPressed: busy ? null : onSend,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.lavenderDark,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.send_rounded),
              ),
            ),
          ],
        ),
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Text(
            errorText!,
            style: const TextStyle(color: AppColors.error, fontSize: 13),
          ),
        ],
      ],
    );
  }
}
