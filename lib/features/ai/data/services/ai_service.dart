import '../models/ai_request.dart';
import '../models/ai_result.dart';

/// Failure from the demo assistant that the UI can retry.
class AIServiceException implements Exception {
  final String message;

  const AIServiceException(this.message);

  @override
  String toString() => message;
}

/// Replaceable assistant contract.
///
/// [MockAIService] implements this today. A future client can implement the
/// same method and call a backend with [AIRequest.toIntegrationPayload].
/// Do not add API keys or send child profiles from this interface.
abstract class AIService {
  Future<AIResult> generate(AIRequest request);
}
