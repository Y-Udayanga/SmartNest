import '../contracts/ai_callable_contract.dart';
import '../services/ai_service.dart';

enum AiGenerationState { completed, unavailable }

/// Response from the `generateAi` callable.
class AiCallableResponse {
  final String requestId;
  final String? modelUsed;
  final AiGenerationState generationState;
  final String? output;
  final String? safetyInstructions;

  const AiCallableResponse({
    required this.requestId,
    required this.modelUsed,
    required this.generationState,
    required this.output,
    this.safetyInstructions,
  });

  static const _fields = {
    'requestId',
    'modelUsed',
    'generationState',
    'output',
    'safetyInstructions',
  };

  factory AiCallableResponse.parse(Map<String, Object?> json) {
    if (json.keys.any((key) => !_fields.contains(key)) ||
        !json.keys.contains('requestId') ||
        !json.keys.contains('modelUsed') ||
        !json.keys.contains('generationState')) {
      throw const AIServiceException(
        'The assistant response could not be read.',
      );
    }
    final requestId = json['requestId'];
    final stateName = json['generationState'];
    if (requestId is! String ||
        !requestId.startsWith('ai_req_') ||
        requestId.trim().length < 8) {
      throw const AIServiceException(
        'The assistant response could not be read.',
      );
    }
    if (stateName == 'unavailable') {
      if (json['modelUsed'] != null || json['output'] != null) {
        throw const AIServiceException(
          'The assistant response could not be read.',
        );
      }
      return AiCallableResponse(
        requestId: requestId,
        modelUsed: null,
        generationState: AiGenerationState.unavailable,
        output: null,
      );
    }
    if (stateName != 'completed') {
      throw const AIServiceException(
        'The assistant response could not be read.',
      );
    }
    final modelUsed = json['modelUsed'];
    final output = json['output'];
    final safety = json['safetyInstructions'];
    if (modelUsed is! String ||
        !AiCallableContract.approvedModels.contains(modelUsed.trim()) ||
        output is! String ||
        output.trim().isEmpty ||
        output.trim().length > AiCallableContract.maxOutputLength) {
      throw const AIServiceException(
        'The assistant could not use an approved model.',
      );
    }
    if (safety is! String ||
        safety != AiCallableContract.educationalSafetyInstructions) {
      throw const AIServiceException(
        'The assistant response could not be read.',
      );
    }
    if (_containsSensitive(output)) {
      throw const AIServiceException(
        'The assistant could not finish that request.',
      );
    }
    return AiCallableResponse(
      requestId: requestId,
      modelUsed: modelUsed.trim(),
      generationState: AiGenerationState.completed,
      output: output.trim(),
      safetyInstructions: safety,
    );
  }
}

bool _containsSensitive(String value) {
  final lowered = value.toLowerCase();
  if (lowered.contains('gemini_api_key')) return true;
  if (RegExp(r'AIza[0-9A-Za-z_-]{8,}').hasMatch(value)) return true;
  if (RegExp(r'AQ\.[0-9A-Za-z_-]{8,}').hasMatch(value)) return true;
  return false;
}

/// Failure details from `generateAi`. Provider text is not shown.
class AiCallableFailure {
  final String requestId;
  final String reason;
  final String message;
  final String safetyInstructions;

  const AiCallableFailure({
    required this.requestId,
    required this.reason,
    required this.message,
    required this.safetyInstructions,
  });

  static const _fields = {
    'requestId',
    'reason',
    'message',
    'safetyInstructions',
    'code',
  };

  static const genericMessage = 'The assistant could not finish that request.';

  factory AiCallableFailure.parse(Map<String, Object?> json) {
    if (json.keys.any((key) => !_fields.contains(key)) ||
        !json.containsKey('requestId') ||
        !json.containsKey('reason') ||
        !json.containsKey('safetyInstructions')) {
      throw const AIServiceException(
        'The assistant response could not be read.',
      );
    }
    final requestId = json['requestId'];
    final reason = json['reason'];
    final safety = json['safetyInstructions'];
    if (requestId is! String ||
        !requestId.startsWith('ai_req_') ||
        reason is! String ||
        reason.trim().isEmpty ||
        safety is! String ||
        safety != AiCallableContract.educationalSafetyInstructions) {
      throw const AIServiceException(
        'The assistant response could not be read.',
      );
    }
    final rawMessage = json['message'];
    final message =
        rawMessage is String &&
            rawMessage.trim().isNotEmpty &&
            !_containsSensitive(rawMessage)
        ? rawMessage.trim()
        : genericMessage;
    return AiCallableFailure(
      requestId: requestId,
      reason: reason,
      message: message,
      safetyInstructions: safety,
    );
  }
}

/// The body the live service is allowed to hand to Cloud Functions.
class AiCallableRequest {
  final String feature;
  final String prompt;
  final String ageBand;

  const AiCallableRequest({
    required this.feature,
    required this.prompt,
    required this.ageBand,
  });

  Map<String, Object?> toJson() {
    return {'feature': feature, 'prompt': prompt, 'ageBand': ageBand};
  }
}

/// Server generation port. Implementations must not embed a Gemini key.
abstract class AiGenerationGateway {
  bool get isReady;

  Future<AiCallableResponse> generate(AiCallableRequest request);
}

/// Used until the coordinator adds `cloud_functions` and exports `generateAi`.
class UnavailableAiGenerationGateway implements AiGenerationGateway {
  const UnavailableAiGenerationGateway();

  @override
  bool get isReady => false;

  @override
  Future<AiCallableResponse> generate(AiCallableRequest request) {
    throw const AIServiceException(
      'Live AI generation is unavailable. The assistant runs only through Cloud Functions.',
      kind: AiFailureKind.unavailable,
    );
  }
}
