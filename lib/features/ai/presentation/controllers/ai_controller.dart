import '../../../../core/config/dashboard_data_policy.dart';

import 'package:flutter/foundation.dart';

import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_generation_phase.dart';
import '../../data/models/ai_request.dart';
import '../../data/models/ai_result.dart';
import '../../data/repositories/ai_result_repository.dart';
import '../../data/contracts/ai_callable_client.dart';
import '../../data/services/ai_service.dart';
import '../../data/services/firebase_ai_callable_client.dart';
import '../../data/services/mock_ai_service.dart';
import '../../domain/ai_account_session.dart';
import '../../services/gemini_ai_service.dart';

/// Session controller for the assistant screens.
///
/// The shared instance calls `generateAi`. Resetting runtime state preserves
/// the live gateway. Widget tests can explicitly enable fixtures or inject a service.
class AIController extends ChangeNotifier {
  AIController._()
    : _service = GeminiAiService(
        gateway: const CallableAiGenerationGateway(
          client: FirebaseAiCallableClient(),
        ),
      ),
      _repository = AIResultRepository.instance;

  AIController.inject(AIService service, {AIResultRepository? repository})
    : _service = service,
      _repository = repository ?? AIResultRepository.instance;

  static final AIController instance = AIController._();

  AIService _service;
  final AIResultRepository _repository;

  AIGenerationPhase _phase = AIGenerationPhase.idle;
  AiAssistantStatus _status = AiAssistantStatus.idle;
  String? _errorMessage;
  AIRequest? _lastRequest;
  AIResult? _latestResult;
  bool _serviceFailed = false;

  AIGenerationPhase get phase => _phase;
  AiAssistantStatus get status => _status;
  String? get errorMessage => _errorMessage;
  AIRequest? get lastRequest => _lastRequest;
  AIResult? get latestResult => _latestResult;
  bool get liveGatewayBound => _service is GeminiAiService;
  bool get isBusy =>
      _phase == AIGenerationPhase.validating ||
      _phase == AIGenerationPhase.generating;
  bool get canRetry =>
      _phase == AIGenerationPhase.error &&
      _serviceFailed &&
      _lastRequest != null;

  String get failureTitle {
    switch (_status) {
      case AiAssistantStatus.offline:
        return 'Offline';
      case AiAssistantStatus.timeout:
        return 'Timed out';
      case AiAssistantStatus.unavailable:
        return 'Assistant unavailable';
      case AiAssistantStatus.empty:
        return 'Empty response';
      case AiAssistantStatus.unauthenticated:
        return 'Sign in required';
      case AiAssistantStatus.permissionDenied:
        return 'Not permitted';
      case AiAssistantStatus.loading:
        return 'Loading';
      case AiAssistantStatus.generating:
        return 'Generating';
      case AiAssistantStatus.idle:
      case AiAssistantStatus.success:
      case AiAssistantStatus.error:
        return 'Assistant paused';
    }
  }

  /// Test hook so a stand-in service can replace the demo client.
  void debugUseService(AIService service) {
    _service = service;
  }

  void prepareForScreen() {
    if (isBusy) return;
    _phase = AIGenerationPhase.idle;
    _status = AiAssistantStatus.idle;
    _errorMessage = null;
    _serviceFailed = false;
    notifyListeners();
  }

  void clearValidationError() {
    if (isBusy || _serviceFailed) return;
    if (_phase != AIGenerationPhase.error) return;
    _phase = AIGenerationPhase.idle;
    _status = AiAssistantStatus.idle;
    _errorMessage = null;
    notifyListeners();
  }

  void reset() {
    _phase = AIGenerationPhase.idle;
    _status = AiAssistantStatus.idle;
    _errorMessage = null;
    _lastRequest = null;
    _latestResult = null;
    _serviceFailed = false;
    _service = DashboardDataPolicy.useFixtures
        ? MockAIService.instance
        : GeminiAiService(
            gateway: const CallableAiGenerationGateway(
              client: FirebaseAiCallableClient(),
            ),
          );
    notifyListeners();
  }

  Future<AIResult?> submit({
    required AIFeatureType type,
    required String prompt,
    Map<String, String> parameters = const {},
  }) async {
    if (isBusy) return null;

    _phase = AIGenerationPhase.validating;
    _status = AiAssistantStatus.loading;
    _errorMessage = null;
    _serviceFailed = false;
    notifyListeners();

    final trimmed = prompt.trim();
    final meaningful = trimmed.replaceAll(RegExp(r'[\s\p{P}\p{S}]+', unicode: true), '');
    final fallbackMeaningful = meaningful.isEmpty
        ? trimmed.replaceAll(RegExp(r'\s+'), '')
        : meaningful;
    if (fallbackMeaningful.length < 3) {
      _failValidation(
        'Add a few words so the assistant knows what to suggest.',
      );
      return null;
    }

    final account = AiAccountSession.instance.account;
    if (account == null) {
      _failValidation(
        'Sign in is required.',
        status: AiAssistantStatus.unauthenticated,
      );
      return null;
    }
    if (account.trusted && !account.hasNursery) {
      _failValidation(
        'The signed-in account is missing a nursery assignment.',
        status: AiAssistantStatus.permissionDenied,
      );
      return null;
    }
    if (!AiAccountSession.instance.allows(type)) {
      _failValidation(
        'This assistant tool is not available for the signed-in role.',
        status: AiAssistantStatus.permissionDenied,
      );
      return null;
    }

    final request = AIRequest.create(
      type: type,
      prompt: trimmed,
      ownerUserId: account.id,
      parameters: parameters,
    );
    _lastRequest = request;
    _repository.recordRequest(request);

    _phase = AIGenerationPhase.generating;
    _status = AiAssistantStatus.generating;
    notifyListeners();

    try {
      final result = await _service.generate(request);
      final current = AiAccountSession.instance.account;
      if (current?.id != account.id ||
          current?.nurseryId != account.nurseryId) {
        _latestResult = null;
        _phase = AIGenerationPhase.idle;
        _status = AiAssistantStatus.idle;
        notifyListeners();
        return null;
      }
      if (!DashboardDataPolicy.useFixtures && !result.fromCallable) {
        throw const AIServiceException(
          'The assistant did not return a verified server response. Please retry.',
        );
      }
      if (result.content.trim().isEmpty && result.sections.isEmpty) {
        _failService(
          const AIServiceException(
            'The assistant returned an empty response. Nothing was saved.',
            kind: AiFailureKind.empty,
          ),
        );
        return null;
      }
      _repository.addResult(result);
      _latestResult = result;
      _phase = AIGenerationPhase.success;
      _status = AiAssistantStatus.success;
      _errorMessage = null;
      _serviceFailed = false;
      notifyListeners();
      return result;
    } on AIServiceException catch (error) {
      _failService(error);
      return null;
    } catch (_) {
      _failService(
        AIServiceException(
          _service is MockAIService
              ? 'The demo assistant could not finish that idea. Please try again.'
              : 'The assistant could not finish that request. Please try again.',
        ),
      );
      return null;
    }
  }

  Future<AIResult?> retry() {
    final request = _lastRequest;
    if (!canRetry || request == null) {
      return Future<AIResult?>.value(null);
    }
    return submit(
      type: request.type,
      prompt: request.prompt,
      parameters: request.parameters,
    );
  }

  void _failValidation(
    String message, {
    AiAssistantStatus status = AiAssistantStatus.error,
  }) {
    _phase = AIGenerationPhase.error;
    _status = status;
    _errorMessage = message;
    _serviceFailed = false;
    notifyListeners();
  }

  void _failService(AIServiceException error) {
    _phase = AIGenerationPhase.error;
    _status = _statusFor(error.kind);
    _errorMessage = error.message;
    _serviceFailed = _retryable(error.kind);
    notifyListeners();
  }

  bool _retryable(AiFailureKind kind) {
    switch (kind) {
      case AiFailureKind.validation:
      case AiFailureKind.unauthenticated:
      case AiFailureKind.permissionDenied:
        return false;
      case AiFailureKind.offline:
      case AiFailureKind.timeout:
      case AiFailureKind.unavailable:
      case AiFailureKind.empty:
      case AiFailureKind.failed:
        return true;
    }
  }

  AiAssistantStatus _statusFor(AiFailureKind kind) {
    switch (kind) {
      case AiFailureKind.validation:
      case AiFailureKind.failed:
        return AiAssistantStatus.error;
      case AiFailureKind.unauthenticated:
        return AiAssistantStatus.unauthenticated;
      case AiFailureKind.permissionDenied:
        return AiAssistantStatus.permissionDenied;
      case AiFailureKind.offline:
        return AiAssistantStatus.offline;
      case AiFailureKind.timeout:
        return AiAssistantStatus.timeout;
      case AiFailureKind.unavailable:
        return AiAssistantStatus.unavailable;
      case AiFailureKind.empty:
        return AiAssistantStatus.empty;
    }
  }
}
