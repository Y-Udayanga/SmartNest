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
/// MockAIService is the local demo and test path. GeminiAiService is the
/// live path: it sends feature, prompt, and age band to Cloud Functions and
/// never holds a Gemini API key. Do not send child profiles from this interface.
abstract class AIService {
  Future<AIResult> generate(AIRequest request);
}
