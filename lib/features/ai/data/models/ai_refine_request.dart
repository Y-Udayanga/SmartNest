import 'ai_feature_type.dart';

/// Returned when a person chooses Refine on a demo result.
class AIRefineRequest {
  final AIFeatureType type;
  final String prompt;
  final Map<String, String> parameters;
  final String? sourceResultId;

  const AIRefineRequest({
    required this.type,
    required this.prompt,
    this.parameters = const {},
    this.sourceResultId,
  });
}
