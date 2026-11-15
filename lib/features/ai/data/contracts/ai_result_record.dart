import '../services/ai_service.dart';

/// Live `ai_results` commands.
///
/// The demo result repository stays in memory. This contract is the
/// authenticated callable path: the body never carries a role, nursery,
/// owner, or prompt.
class AiResultRecord {
  static const summaryLength = 80;

  final String id;
  final String ownerUid;
  final String nurseryId;
  final String sourceFeature;
  final String promptSummary;
  final String output;
  final String modelUsed;
  final String reviewStatus;
  final String visibility;
  final int createdAtMs;
  final int updatedAtMs;
  final String requestId;

  const AiResultRecord({
    required this.id,
    required this.ownerUid,
    required this.nurseryId,
    required this.sourceFeature,
    required this.promptSummary,
    required this.output,
    required this.modelUsed,
    required this.reviewStatus,
    required this.visibility,
    required this.createdAtMs,
    required this.updatedAtMs,
    required this.requestId,
  });

  static final _email = RegExp(
    r"[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}",
    caseSensitive: false,
  );
  static final _phone = RegExp(r"\b\d{3}[-.\s]?\d{3}[-.\s]?\d{4}\b");
  static final _claim = RegExp(
    r"\bdevelopmental delay\b|\bintelligence (?:score|quotient)\b|\biq\b",
    caseSensitive: false,
  );
  static final _credential = RegExp(
    r"GEMINI_API_KEY|AIza[0-9A-Za-z_-]{8,}|AQ\.[0-9A-Za-z_-]{8,}|api[_ -]?key\s*[:=]\s*\S+",
    caseSensitive: false,
  );

  static String summarizePrompt(String prompt) {
    final cleaned = prompt
        .replaceAll(_email, '')
        .replaceAll(_phone, '')
        .replaceAll(_claim, '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.length < 8) return 'Nursery request';
    if (cleaned.length <= summaryLength) return cleaned;
    return cleaned.substring(0, summaryLength);
  }

  static bool outputIsStorable(String output) {
    final trimmed = output.trim();
    if (trimmed.isEmpty || trimmed.length > 8000) return false;
    if (_credential.hasMatch(trimmed) || _claim.hasMatch(trimmed)) return false;
    if (_phone.hasMatch(trimmed) || _email.hasMatch(trimmed)) return false;
    return true;
  }

  static Map<String, Object?> deleteDraft(String resultId) => {
    'resultId': resultId,
  };

  static Map<String, Object?> approvePublish(String resultId) => {
    'resultId': resultId,
  };

  static Map<String, Object?> cancel(String requestId) => {
    'requestId': requestId,
  };

  static bool isClosed(Map<String, Object?> body, Set<String> allowed) {
    return body.keys.every(allowed.contains);
  }
}

abstract class AiResultGateway {
  bool get isReady;

  Future<List<AiResultRecord>> list();

  Future<void> deleteDraft(String resultId);

  Future<void> approvePublish(String resultId);
}

class UnavailableAiResultGateway implements AiResultGateway {
  const UnavailableAiResultGateway();

  @override
  bool get isReady => false;

  @override
  Future<List<AiResultRecord>> list() {
    return Future<List<AiResultRecord>>.error(
      const AIServiceException(
        'Saved results are unavailable until Cloud Functions is connected.',
      ),
    );
  }

  @override
  Future<void> deleteDraft(String resultId) {
    return Future<void>.error(
      const AIServiceException(
        'Saved results are unavailable until Cloud Functions is connected.',
      ),
    );
  }

  @override
  Future<void> approvePublish(String resultId) {
    return Future<void>.error(
      const AIServiceException(
        'Saved results are unavailable until Cloud Functions is connected.',
      ),
    );
  }
}
