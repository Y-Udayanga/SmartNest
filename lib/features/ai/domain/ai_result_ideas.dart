import '../data/models/ai_feature_type.dart';

class AIResultIdea {
  final String title;
  final String prompt;
  final AIFeatureType type;

  const AIResultIdea({
    required this.title,
    required this.prompt,
    required this.type,
  });
}

/// Deterministic related ideas. The same result type always returns the same list.
class AIResultIdeas {
  static List<AIResultIdea> forType(AIFeatureType type) {
    switch (type) {
      case AIFeatureType.assistantChat:
      case AIFeatureType.adminInsights:
        return const [];
      case AIFeatureType.teacherCopilot:
        return const [
          AIResultIdea(
            title: 'A shorter circle-time version',
            prompt: 'Plan a fun counting lesson for circle time',
            type: AIFeatureType.teacherCopilot,
          ),
          AIResultIdea(
            title: 'A welcome song for a rainy day',
            prompt: 'Plan a rainy-day welcome song and movement game',
            type: AIFeatureType.teacherCopilot,
          ),
          AIResultIdea(
            title: 'Color learning at the art table',
            prompt: 'Suggest a color-learning activity for the art table',
            type: AIFeatureType.teacherCopilot,
          ),
        ];
      case AIFeatureType.activityGeneration:
        return const [
          AIResultIdea(
            title: 'Color sorting with large pieces',
            prompt: 'Suggest a color-learning activity',
            type: AIFeatureType.activityGeneration,
          ),
          AIResultIdea(
            title: 'Counting without tiny pieces',
            prompt: 'Plan a fun counting game with large pieces',
            type: AIFeatureType.activityGeneration,
          ),
          AIResultIdea(
            title: 'Indoor play for a rainy day',
            prompt: 'Suggest a rainy-day activity we can do indoors',
            type: AIFeatureType.activityGeneration,
          ),
        ];
      case AIFeatureType.storyGeneration:
        return const [
          AIResultIdea(
            title: 'A friendly moon story',
            prompt: 'Create a bedtime story about a friendly moon',
            type: AIFeatureType.storyGeneration,
          ),
          AIResultIdea(
            title: 'Animals who share a garden',
            prompt: 'Tell a story about animals who share a garden',
            type: AIFeatureType.storyGeneration,
          ),
          AIResultIdea(
            title: 'Trying something new',
            prompt: 'Create a short story about trying something new',
            type: AIFeatureType.storyGeneration,
          ),
        ];
      case AIFeatureType.parentCoaching:
        return const [
          AIResultIdea(
            title: 'Reading together at home',
            prompt: 'How can I make reading fun?',
            type: AIFeatureType.parentCoaching,
          ),
          AIResultIdea(
            title: 'Play without a screen',
            prompt: 'Suggest activities without screens.',
            type: AIFeatureType.parentCoaching,
          ),
          AIResultIdea(
            title: 'A short sharing game',
            prompt: 'How can I support sharing skills?',
            type: AIFeatureType.parentCoaching,
          ),
        ];
    }
  }
}
