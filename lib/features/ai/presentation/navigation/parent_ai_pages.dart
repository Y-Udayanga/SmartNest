import 'package:flutter/material.dart';

import '../../data/models/ai_feature_type.dart';
import '../../domain/parent_ai_context.dart';
import '../screens/ai_assistant_home_screen.dart';
import '../screens/ai_results_screen.dart';
import 'ai_feature_pages.dart';

/// Opens a parent AI tool with minimized context for the selected child.
///
/// Mount from the parent dashboard:
/// ```dart
/// ParentAiAssistantSection(
///   learning: ParentAiContext.fromChild(selectedChild),
///   liveGeneration: AIController.instance.liveGatewayBound &&
///       !AiAccountSession.instance.isDemonstration,
/// )
/// ```
void openParentAssistant(BuildContext context) {
  openAIHome(context);
}

void openParentCoach(BuildContext context, ParentAiContext learning) {
  openAIFeaturePage(
    context,
    AIFeatureType.parentCoaching,
    parameters: learning.coachParameters,
  );
}

void openParentActivity(BuildContext context, ParentAiContext learning) {
  openAIFeaturePage(
    context,
    AIFeatureType.activityGeneration,
    parameters: learning.activityParameters,
  );
}

void openParentStory(BuildContext context, ParentAiContext learning) {
  openAIFeaturePage(
    context,
    AIFeatureType.storyGeneration,
    initialPrompt: learning.storyPrompt,
    parameters: learning.storyParameters,
  );
}

void openParentSavedResults(BuildContext context) {
  openAIResultsPage(context, savedOnly: true);
}
