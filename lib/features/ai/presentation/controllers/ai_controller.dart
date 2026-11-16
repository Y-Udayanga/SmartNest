import '../../../../core/config/dashboard_data_policy.dart';

import 'package:flutter/foundation.dart';

import '../../../auth/data/repositories/auth_repository.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_generation_phase.dart';
import '../../data/models/ai_request.dart';
import '../../data/models/ai_result.dart';
import '../../data/repositories/ai_result_repository.dart';
import '../../data/contracts/ai_callable_client.dart';
import '../../data/services/ai_service.dart';
import '../../data/services/mock_ai_service.dart';
import '../../services/gemini_ai_service.dart';
import '../../domain/ai_feature_access.dart';

/// Session controller for the assistant screens.
///
/// The shared instance calls `generateAi`. Resetting runtime state preserves
/// the live gateway. Widget tests can explicitly enable fixtures or inject a service.
class AIController extends ChangeNotifier {
  AIController._()
    : _service = GeminiAiService(gateway: const CallableAiGenerationGateway()),
      _repository = AIResultRepository.instance;

  AIController.inject(AIService service, {AIResultRepository? repository})
    : _service = service,
      _repository = repository ?? AIResultRepository.instance;

  static final AIController instance = AIController._();

  AIService _service;
  final AIResultRepository _repository;

  AIGenerationPhase _phase = AIGenerationPhase.idle;
  String? _errorMessage;
  AIRequest? _lastRequest;
  AIResult? _latestResult;
  bool _serviceFailed = false;

  AIGenerationPhase get phase => _phase;
  String? get errorMessage => _errorMessage;
  AIRequest? get lastRequest => _lastRequest;
  AIResult? get latestResult => _latestResult;
  bool get isBusy =>
      _phase == AIGenerationPhase.validating ||
      _phase == AIGenerationPhase.generating;
  bool get canRetry =>
      _phase == AIGenerationPhase.error &&
      _serviceFailed &&
      _lastRequest != null;

  /// Test hook so a stand-in service can replace the demo client.
  void debugUseService(AIService service) {
    _service = service;
  }

  void prepareForScreen() {
    if (isBusy) return;
    _phase = AIGenerationPhase.idle;
    _errorMessage = null;
    _serviceFailed = false;
    notifyListeners();
  }

  void clearValidationError() {
    if (isBusy || _serviceFailed) return;
    if (_phase != AIGenerationPhase.error) return;
    _phase = AIGenerationPhase.idle;
    _errorMessage = null;
    notifyListeners();
  }

  void reset() {
    _phase = AIGenerationPhase.idle;
    _errorMessage = null;
    _lastRequest = null;
    _latestResult = null;
    _serviceFailed = false;
    _service = DashboardDataPolicy.useFixtures
        ? MockAIService.instance
        : GeminiAiService(gateway: const CallableAiGenerationGateway());
    notifyListeners();
  }

  Future<AIResult?> submit({
    required AIFeatureType type,
    required String prompt,
    Map<String, String> parameters = const {},
  }) async {
    if (isBusy) return null;

    _phase = AIGenerationPhase.validating;
    _errorMessage = null;
    _serviceFailed = false;
    notifyListeners();

    final trimmed = prompt.trim();
    final meaningful = trimmed.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (meaningful.length < 3) {
      _failValidation(
        'Add a few words so the demo assistant knows what to suggest.',
      );
      return null;
    }

    final user = AuthRepositoryProvider.instance.currentUser;
    if (user == null || !AIFeatureAccess.allows(user.role, type)) {
      _failValidation(
        'This demo tool is not available for the current account.',
      );
      return null;
    }

    final request = AIRequest.create(
      type: type,
      prompt: trimmed,
      ownerUserId: user.id,
      parameters: parameters,
    );
    _lastRequest = request;
    _repository.recordRequest(request);

    _phase = AIGenerationPhase.generating;
    notifyListeners();

    try {
      final result = await _service.generate(request);
      _repository.addResult(result);
      _latestResult = result;
      _phase = AIGenerationPhase.success;
      _errorMessage = null;
      _serviceFailed = false;
      notifyListeners();
      return result;
    } on AIServiceException catch (error) {
      _phase = AIGenerationPhase.error;
      _errorMessage = error.message;
      _serviceFailed = true;
      notifyListeners();
      return null;
    } catch (_) {
      _phase = AIGenerationPhase.error;
      _errorMessage = _service is MockAIService
          ? 'The demo assistant could not finish that idea. Please try again.'
          : 'The assistant could not finish that request. Please try again.';
      _serviceFailed = true;
      notifyListeners();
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

  void _failValidation(String message) {
    _phase = AIGenerationPhase.error;
    _errorMessage = message;
    _serviceFailed = false;
    notifyListeners();
  }
}
