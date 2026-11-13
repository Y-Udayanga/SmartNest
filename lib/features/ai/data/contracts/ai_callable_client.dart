import '../services/ai_service.dart';
import 'ai_generation_gateway.dart';

/// Transport for one named Cloud Function.
///
/// The body is the callable payload. This client does not read a Gemini key
/// and does not choose a role, nursery, or owner.
abstract class AiCallableClient {
  bool get isReady;

  Future<Map<String, Object?>> call(String name, Map<String, Object?> body);
}

enum AiCallableTransportKind { offline, unbound, failed }

class AiCallableTransportException implements Exception {
  final AiCallableTransportKind kind;

  const AiCallableTransportException(this.kind);
}

/// Used until the integration lead binds the callable client to `generateAi`.
class UnboundAiCallableClient implements AiCallableClient {
  const UnboundAiCallableClient();

  @override
  bool get isReady => false;

  @override
  Future<Map<String, Object?>> call(String name, Map<String, Object?> body) {
    return Future<Map<String, Object?>>.error(
      const AiCallableTransportException(AiCallableTransportKind.unbound),
    );
  }
}

/// `generateAi` gateway. A fake client stands in for the emulator and tests.
class CallableAiGenerationGateway implements AiGenerationGateway {
  final AiCallableClient client;

  const CallableAiGenerationGateway({
    this.client = const UnboundAiCallableClient(),
  });

  @override
  bool get isReady => client.isReady;

  @override
  Future<AiCallableResponse> generate(AiCallableRequest request) async {
    try {
      final raw = await client.call('generateAi', request.toJson());
      return AiCallableResponse.parse(raw);
    } on AiCallableTransportException catch (error) {
      switch (error.kind) {
        case AiCallableTransportKind.offline:
          throw const AIServiceException(
            'You appear to be offline. Check the connection and try again.',
          );
        case AiCallableTransportKind.unbound:
          throw const AIServiceException(
            'Live AI generation is unavailable. The assistant runs only through Cloud Functions.',
          );
        case AiCallableTransportKind.failed:
          throw const AIServiceException(
            'The assistant could not finish that request.',
          );
      }
    }
  }
}
