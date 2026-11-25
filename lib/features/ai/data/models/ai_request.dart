import 'ai_feature_type.dart';
import 'ai_ids.dart';

/// A single assistant request.
///
/// [toIntegrationPayload] is the legacy demo shape. It omits account ids.
/// Live calls send only feature, prompt, and age band through
/// AiCallableContract. Callers must not add names, health details, or
/// contact data.
class AIRequest {
  final String id;
  final AIFeatureType type;
  final DateTime createdAt;
  final String prompt;
  final String ownerUserId;
  final Map<String, String> parameters;

  const AIRequest({
    required this.id,
    required this.type,
    required this.createdAt,
    required this.prompt,
    required this.ownerUserId,
    this.parameters = const {},
  });

  factory AIRequest.create({
    required AIFeatureType type,
    required String prompt,
    required String ownerUserId,
    Map<String, String> parameters = const {},
  }) {
    return AIRequest(
      id: AIIds.next('ai_req'),
      type: type,
      createdAt: DateTime.now(),
      prompt: prompt.trim(),
      ownerUserId: ownerUserId,
      parameters: Map<String, String>.unmodifiable(
        Map<String, String>.of(parameters),
      ),
    );
  }

  /// Payload safe to hand to a future AI integration.
  Map<String, Object?> toIntegrationPayload() {
    return {
      'id': id,
      'type': type.name,
      'createdAt': createdAt.toIso8601String(),
      'prompt': prompt,
      'parameters': parameters,
    };
  }
}
