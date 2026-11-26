import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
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
                textInputAction: TextInputAction.send,
                onChanged: onChanged,
                onSubmitted: busy || onSend == null ? null : (_) => onSend!(),
                decoration: InputDecoration(
                  hintText: hintText,
                  labelText: labelText,
                  filled: true,
                  fillColor: context.palette.card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: context.palette.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: context.palette.border),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Semantics(
              button: true,
              label: 'Send message',
              child: IconButton.filled(
                key: const Key('ai-send-button'),
                tooltip: 'Send message'.tr(),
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
            style: TextStyle(
              color: context.palette.accentFor(AppColors.error),
              fontSize: 13,
            ),
          ),
        ],
      ],
    );
  }
}

/// Pins the composer above the system gesture area without covering the chat.
class AiChatComposerDock extends StatelessWidget {
  final Widget child;

  const AiChatComposerDock({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.palette.background,
      elevation: 8,
      shadowColor: const Color(0x146B48B8),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: child,
        ),
      ),
    );
  }
}
