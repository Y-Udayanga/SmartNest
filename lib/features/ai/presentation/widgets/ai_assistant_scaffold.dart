import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class AIAssistantScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  final List<Widget>? actions;

  const AIAssistantScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(
          title,
          style: AppTextStyles.cardTitle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: actions,
      ),
      body: body,
    );
  }
}

void showAISnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
    ),
  );
}
