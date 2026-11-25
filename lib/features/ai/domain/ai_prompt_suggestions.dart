import '../../auth/data/models/user_role.dart';
import '../data/models/ai_feature_type.dart';

class AIPromptSuggestion {
  final String label;
  final AIFeatureType feature;
  final String prompt;

  const AIPromptSuggestion({
    required this.label,
    required this.feature,
    required this.prompt,
  });
}

/// Inspiration chips for the home hub.
///
/// A chip only opens a feature the signed-in role is allowed to use.
/// The counting chip opens Teacher Copilot for teachers and the activity
/// generator for parents.
class AIPromptSuggestions {
  static List<AIPromptSuggestion> forRole(UserRole? role) {
    if (role != UserRole.parent && role != UserRole.teacher) {
      return const [];
    }

    final countingFeature = role == UserRole.teacher
        ? AIFeatureType.teacherCopilot
        : AIFeatureType.activityGeneration;

    return [
      const AIPromptSuggestion(
        label: 'Suggest a color-learning activity',
        feature: AIFeatureType.activityGeneration,
        prompt: 'Suggest a color-learning activity',
      ),
      const AIPromptSuggestion(
        label: 'Create a bedtime story',
        feature: AIFeatureType.storyGeneration,
        prompt: 'Create a bedtime story about a friendly moon',
      ),
      AIPromptSuggestion(
        label: 'Plan a fun counting lesson',
        feature: countingFeature,
        prompt: 'Plan a fun counting lesson',
      ),
      const AIPromptSuggestion(
        label: 'Suggest a rainy-day activity',
        feature: AIFeatureType.activityGeneration,
        prompt: 'Suggest a rainy-day activity we can do indoors',
      ),
    ];
  }
}
