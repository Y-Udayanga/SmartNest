/// A parent question prepared for the demo coach.
///
/// The prompt and parameters stay free of child names and health details.
class AIParentCoachRequest {
  final String question;
  final String topic;
  final String ageBand;
  final String interest;
  final String refinement;

  const AIParentCoachRequest({
    required this.question,
    required this.topic,
    required this.ageBand,
    required this.interest,
    this.refinement = '',
  });

  String get prompt {
    final trimmed = question.trim();
    final meaningful = trimmed.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (meaningful.length >= 3) return trimmed;
    return 'Share a gentle $topic idea for ages $ageBand.';
  }

  Map<String, String> get parameters => {
    'topic': topic,
    'ageBand': ageBand,
    'interest': interest,
    'refinement': refinement,
  };
}
