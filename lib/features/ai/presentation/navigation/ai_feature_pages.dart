import '../screens/ai_chatbot_screen.dart';
import '../../../../core/config/dashboard_data_policy.dart';
import '../screens/ai_studio_screen.dart';

import 'package:flutter/material.dart';

import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_refine_request.dart';
import '../../domain/ai_account_session.dart';
import '../screens/ai_activity_generator_screen.dart';
import '../screens/ai_parent_coach_screen.dart';
import '../screens/ai_result_detail_screen.dart';
import '../screens/ai_story_generator_screen.dart';
import '../screens/ai_teacher_copilot_screen.dart';
import '../widgets/ai_assistant_scaffold.dart';

void openAIFeaturePage(
  BuildContext context,
  AIFeatureType type, {
  String? initialPrompt,
  Map<String, String> parameters = const {},
}) {
  final session = AiAccountSession.instance;
  if (session.account == null) {
    showAISnackBar(context, 'Sign in is required.');
    return;
  }
  if (session.account!.trusted && !session.account!.hasNursery) {
    showAISnackBar(
      context,
      'The signed-in account is missing a nursery assignment.',
    );
    return;
  }
  if (!session.allows(type)) {
    showAISnackBar(
      context,
      'This assistant tool is not available for the signed-in role.',
    );
    return;
  }

  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (routeContext) {
        void refine(AIRefineRequest request) {
          openAIFeaturePage(
            routeContext,
            request.type,
            initialPrompt: request.prompt,
            parameters: request.parameters,
          );
        }

        if (type == AIFeatureType.assistantChat) return const AIChatbotScreen();
        if (!DashboardDataPolicy.useFixtures) {
          return AIStudioScreen(
            feature: type,
            initialPrompt: initialPrompt,
            onRefine: refine,
          );
        }
        switch (type) {
          case AIFeatureType.assistantChat:
            return const AIChatbotScreen();
          case AIFeatureType.adminInsights:
            return AIStudioScreen(
              feature: type,
              initialPrompt: initialPrompt,
              onRefine: refine,
            );
          case AIFeatureType.teacherCopilot:
            return AITeacherCopilotScreen(
              initialPrompt: initialPrompt,
              initialParameters: parameters,
              onRefine: refine,
            );
          case AIFeatureType.activityGeneration:
            return AIActivityGeneratorScreen(
              initialPrompt: initialPrompt,
              initialParameters: parameters,
              onRefine: refine,
            );
          case AIFeatureType.storyGeneration:
            return AIStoryGeneratorScreen(
              initialPrompt: initialPrompt,
              initialParameters: parameters,
              onRefine: refine,
            );
          case AIFeatureType.parentCoaching:
            return AIParentCoachScreen(
              initialPrompt: initialPrompt,
              initialParameters: parameters,
              onRefine: refine,
            );
        }
      },
    ),
  );
}

Future<void> openAIResultDetail(BuildContext context, String resultId) async {
  final refine = await Navigator.of(context).push<AIRefineRequest>(
    MaterialPageRoute(builder: (_) => AIResultDetailScreen(resultId: resultId)),
  );
  if (refine != null && context.mounted) {
    openAIFeaturePage(
      context,
      refine.type,
      initialPrompt: refine.prompt,
      parameters: refine.parameters,
    );
  }
}
