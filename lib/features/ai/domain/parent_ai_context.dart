import '../../../data/models/child_model.dart';

/// Minimized learning context for one parent-selected child.
///
/// Only an age band and a safe interest are kept. The child's name, contact
/// details, health information, and teacher notes are not included.
class ParentAiContext {
  final String ageBand;
  final String interest;

  const ParentAiContext({required this.ageBand, required this.interest});

  static const List<String> safeInterests = [
    'Play',
    'Stories',
    'Art',
    'Music',
    'Nature',
    'Blocks',
  ];

  /// [child] must already be the child the parent is allowed to view.
  factory ParentAiContext.fromChild(ChildModel? child) {
    if (child == null) {
      return const ParentAiContext(ageBand: '3–4 years', interest: 'Play');
    }
    return ParentAiContext(
      ageBand: ageBandForAge(child.age),
      interest: interestFor(child.interests),
    );
  }

  static String ageBandForAge(int age) {
    if (age <= 2) return '2–3 years';
    if (age == 3) return '3–4 years';
    if (age == 4) return '4–5 years';
    return '5–6 years';
  }

  static String interestFor(List<String> raw) {
    final joined = raw.join(' ').toLowerCase();
    if (joined.contains('story') || joined.contains('book')) return 'Stories';
    if (joined.contains('art') ||
        joined.contains('paint') ||
        joined.contains('color')) {
      return 'Art';
    }
    if (joined.contains('music') ||
        joined.contains('clap') ||
        joined.contains('rhyme')) {
      return 'Music';
    }
    if (joined.contains('nature') ||
        joined.contains('garden') ||
        joined.contains('animal')) {
      return 'Nature';
    }
    if (joined.contains('block')) return 'Blocks';
    return 'Play';
  }

  String get recommendationPrompt =>
      'Suggest one gentle home learning idea. Age group: $ageBand. Interest: $interest. Use everyday materials and keep the idea short.';

  String get storyPrompt =>
      'Write a gentle friendship story for the $ageBand age group.';

  Map<String, String> get coachParameters => {
    'ageBand': ageBand,
    'interest': interest,
    'topic': 'Learning at Home',
  };

  Map<String, String> get activityParameters => {
    'ageBand': ageBand,
    'location': 'Home',
    'duration': '10–15 minutes',
    'children': '1',
    'category': activityCategory,
  };

  Map<String, String> get storyParameters => {
    'ageBand': ageBand,
    'theme': 'Friendship',
    'length': 'Short: 2–3 minutes',
    'learning': storyLearning,
  };

  String get activityCategory {
    switch (interest) {
      case 'Stories':
        return 'Language';
      case 'Music':
        return 'Music';
      case 'Nature':
        return 'Nature';
      case 'Blocks':
        return 'Motor Skills';
      case 'Art':
      case 'Play':
        return 'Creativity';
      default:
        return 'Creativity';
    }
  }

  String get storyLearning {
    switch (interest) {
      case 'Stories':
        return 'Curiosity';
      case 'Music':
        return 'Kind words';
      case 'Nature':
        return 'Curiosity';
      default:
        return 'Sharing';
    }
  }
}
