import '../models/ai_request.dart';
import '../models/ai_result.dart';

/// Why a live or demo generation stopped.
///
/// The UI uses this to choose a message. A failure never becomes a made-up answer.
enum AiFailureKind {
  validation,
  unauthenticated,
  permissionDenied,
  offline,
  timeout,
  unavailable,
  empty,
  failed,
}

/// Failure from the assistant that the UI can show.
class AIServiceException implements Exception {
  final String message;
  final AiFailureKind kind;

  const AIServiceException(
    this.message, {
    this.kind = AiFailureKind.failed,
  });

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
