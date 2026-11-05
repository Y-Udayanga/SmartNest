import 'package:flutter/material.dart';

import '../../../auth/data/repositories/mock_auth_repository.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_refine_request.dart';
import '../../domain/ai_feature_access.dart';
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
  final role = MockAuthRepository.instance.currentUser?.role;
  if (!AIFeatureAccess.allows(role, type)) {
    showAISnackBar(
      context,
      'That demo tool is not available for this account.',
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

        switch (type) {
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
