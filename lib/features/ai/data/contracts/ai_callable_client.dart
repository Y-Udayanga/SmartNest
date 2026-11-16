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

enum AiCallableTransportKind {
  offline,
  unbound,
  failed,
  unauthenticated,
  permissionDenied,
  timeout,
  unavailable,
  empty,
}

class AiCallableTransportException implements Exception {
  final AiCallableTransportKind kind;
  final String? message;

  const AiCallableTransportException(this.kind, {this.message});
}

/// Maps a Cloud Functions error code to a transport failure.
///
/// Provider text that mentions a credential is dropped. The gateway then uses
/// a fixed sentence.
AiCallableTransportException mapAiCallableTransport({
  required String code,
  String? message,
}) {
  final lowered = (message ?? '').toLowerCase();
  final safe = _safeTransportMessage(message);
  if (lowered.contains('app check') || lowered.contains('could not be verified')) {
    return AiCallableTransportException(
      AiCallableTransportKind.unavailable,
      message:
          safe ??
          'This app could not be verified. AI stays on the secure backend until App Check succeeds.',
    );
  }
  switch (code) {
    case 'unauthenticated':
      return AiCallableTransportException(
        AiCallableTransportKind.unauthenticated,
        message: safe ?? 'Your session has expired. Sign in again.',
      );
    case 'permission-denied':
      return AiCallableTransportException(
        AiCallableTransportKind.permissionDenied,
        message:
            safe ??
            'This assistant tool is not available for the signed-in role.',
      );
    case 'deadline-exceeded':
      return const AiCallableTransportException(
        AiCallableTransportKind.timeout,
        message: 'The assistant took too long to respond. Please try again.',
      );
    case 'unavailable':
      if (_looksOffline(lowered)) {
        return const AiCallableTransportException(
          AiCallableTransportKind.offline,
          message:
              'You appear to be offline. Check the connection and try again.',
        );
      }
      return AiCallableTransportException(
        AiCallableTransportKind.unavailable,
        message:
            safe ??
            'The assistant is not available right now. Please try again later.',
      );
    case 'resource-exhausted':
      return AiCallableTransportException(
        AiCallableTransportKind.unavailable,
        message:
            safe ??
            'The assistant is receiving too many requests. Please wait a moment and try again.',
      );
    case 'not-found':
    case 'unimplemented':
    case 'failed-precondition':
      return AiCallableTransportException(
        AiCallableTransportKind.unavailable,
        message:
            safe ??
            'The assistant is not available right now. Please try again later.',
      );
    default:
      if (_looksOffline(lowered)) {
        return const AiCallableTransportException(
          AiCallableTransportKind.offline,
          message:
              'You appear to be offline. Check the connection and try again.',
        );
      }
      return AiCallableTransportException(
        AiCallableTransportKind.failed,
        message: safe ?? 'The assistant could not finish that request.',
      );
  }
}

bool _looksOffline(String lowered) {
  return lowered.contains('network') ||
      lowered.contains('socket') ||
      lowered.contains('offline') ||
      lowered.contains('internet') ||
      lowered.contains('connection');
}

String? _safeTransportMessage(String? message) {
  final trimmed = message?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  final lowered = trimmed.toLowerCase();
  if (lowered.contains('gemini_api_key') ||
      lowered.contains('api_key') ||
      lowered.contains('api key')) {
    return null;
  }
  return trimmed;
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
      throw AIServiceException(
        _messageFor(error),
        kind: _kindFor(error.kind),
      );
    }
  }
}

AiFailureKind _kindFor(AiCallableTransportKind kind) {
  switch (kind) {
    case AiCallableTransportKind.offline:
      return AiFailureKind.offline;
    case AiCallableTransportKind.unbound:
    case AiCallableTransportKind.unavailable:
      return AiFailureKind.unavailable;
    case AiCallableTransportKind.unauthenticated:
      return AiFailureKind.unauthenticated;
    case AiCallableTransportKind.permissionDenied:
      return AiFailureKind.permissionDenied;
    case AiCallableTransportKind.timeout:
      return AiFailureKind.timeout;
    case AiCallableTransportKind.empty:
      return AiFailureKind.empty;
    case AiCallableTransportKind.failed:
      return AiFailureKind.failed;
  }
}

String _messageFor(AiCallableTransportException error) {
  final provided = error.message?.trim();
  if (provided != null &&
      provided.isNotEmpty &&
      !_messageLooksSensitive(provided)) {
    return provided;
  }
  switch (error.kind) {
    case AiCallableTransportKind.offline:
      return 'You appear to be offline. Check the connection and try again.';
    case AiCallableTransportKind.unbound:
      return 'Live AI generation is unavailable. The assistant runs only through Cloud Functions.';
    case AiCallableTransportKind.unauthenticated:
      return 'Sign in is required.';
    case AiCallableTransportKind.permissionDenied:
      return 'This assistant tool is not available for the signed-in role.';
    case AiCallableTransportKind.timeout:
      return 'The assistant took too long to respond. Please try again.';
    case AiCallableTransportKind.unavailable:
      return 'The assistant is not available right now. Please try again later.';
    case AiCallableTransportKind.empty:
      return 'The assistant returned an empty response. Nothing was saved.';
    case AiCallableTransportKind.failed:
      return 'The assistant could not finish that request.';
  }
}

bool _messageLooksSensitive(String value) {
  final lowered = value.toLowerCase();
  return lowered.contains('gemini_api_key') ||
      lowered.contains('api_key') ||
      lowered.contains('api key');
}
