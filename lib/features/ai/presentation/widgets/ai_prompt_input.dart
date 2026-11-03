import 'package:flutter/material.dart';

import '../../../../core/theme/app_text_styles.dart';

class AIPromptInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hint;
  final String label;
  final ValueChanged<String>? onChanged;
  final String? errorText;

  const AIPromptInput({
    super.key,
    required this.controller,
    this.focusNode,
    this.hint = 'Describe an idea for little learners',
    this.label = 'Your idea',
    this.onChanged,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const Key('ai-prompt-field'),
      controller: controller,
      focusNode: focusNode,
      minLines: 3,
      maxLines: 6,
      textCapitalization: TextCapitalization.sentences,
      scrollPadding: const EdgeInsets.only(bottom: 120),
      onChanged: onChanged,
      style: AppTextStyles.body(),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        alignLabelWithHint: true,
        errorText: errorText,
        errorMaxLines: 3,
      ),
    );
  }
}
