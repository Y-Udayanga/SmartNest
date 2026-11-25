import 'ai_feature_type.dart';
import 'ai_request.dart';

/// Form values for a demo nursery story.
///
/// A blank custom idea becomes a prompt built from the selected options.
/// The composed prompt avoids words that would replace the story with an
/// older sample, such as a moon or bedtime tale.
class AIStoryRequest {
  final String theme;
  final String character;
  final String customCharacter;
  final String ageBand;
  final String length;
  final String learning;
  final String setting;
  final String idea;
  final String audience;
  final String refinement;

  const AIStoryRequest({
    required this.theme,
    required this.character,
    this.customCharacter = '',
    required this.ageBand,
    required this.length,
    required this.learning,
    required this.setting,
    this.idea = '',
    required this.audience,
    this.refinement = '',
  });

  String get prompt {
    final typed = idea.trim();
    if (typed.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').length >= 3) {
      return typed;
    }
    final who = character == 'Custom Character'
        ? customCharacter.trim()
        : character;
    final place = setting == 'Garden' ? 'flower patch' : setting;
    final focus = theme == 'Bedtime' ? 'quiet rest' : theme;
    return 'Tell a $focus story starring $who in the $place for $ageBand. Learning focus: $learning. Reading length: $length.';
  }

  Map<String, String> get parameters {
    return {
      'theme': theme,
      'character': character,
      if (character == 'Custom Character')
        'customCharacter': customCharacter.trim(),
      'ageBand': ageBand,
      'length': length,
      'learning': learning,
      'storySetting': setting,
      'audience': audience,
      if (refinement.isNotEmpty) 'refinement': refinement,
    };
  }

  AIRequest toRequest({required String ownerUserId}) {
    return AIRequest.create(
      type: AIFeatureType.storyGeneration,
      prompt: prompt,
      ownerUserId: ownerUserId,
      parameters: parameters,
    );
  }
}
