import 'package:flutter/material.dart';

import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_refine_request.dart';
import 'ai_studio_screen.dart';

class AIActivityGeneratorScreen extends StatelessWidget {
  final String? initialPrompt;
  final ValueChanged<AIRefineRequest>? onRefine;

  const AIActivityGeneratorScreen({
    super.key,
    this.initialPrompt,
    this.onRefine,
  });

  @override
  Widget build(BuildContext context) {
    return AIStudioScreen(
      feature: AIFeatureType.activityGeneration,
      initialPrompt: initialPrompt,
      onRefine: onRefine,
    );
  }
}
