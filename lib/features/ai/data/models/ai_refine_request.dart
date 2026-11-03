import 'ai_feature_type.dart';

/// Returned when a person chooses Refine on a demo result.
class AIRefineRequest {
  final AIFeatureType type;
  final String prompt;

  const AIRefineRequest({required this.type, required this.prompt});
}
