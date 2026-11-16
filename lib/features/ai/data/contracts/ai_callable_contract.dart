import '../../../auth/data/models/user_role.dart';
import '../../domain/ai_feature_access.dart';
import '../models/ai_feature_type.dart';
import '../models/ai_request.dart';
import 'activity_story.dart';
import 'parent_guidance.dart';

/// Callable contract for `generateAi`.
///
/// The body carries a feature, a bounded prompt, and an age band.
/// Role, nursery, student, and author identity are not accepted from the caller.
/// The Dart checks mirror `functions/src/modules/ai/contract.ts`.
class AiCallableContract {
  static const maxPromptLength = 800;
  static const minMeaningfulCharacters = 3;
  static const maxOutputLength = 8000;
  static const geminiSecretName = 'GEMINI_API_KEY';

  /// Same paragraph the callable returns. An adult reviews this before use.
  static const educationalSafetyInstructions =
      "SmartNest ideas are for nursery play and learning. An adult should read the idea and adapt it before children try it. Keep the activity gentle and supervised, with no small parts, heat, or harsh materials. This assistant cannot diagnose, treat, or assess a child's health or development. Do not send a child's name, contact details, or health information.";

  static const allowedFields = ['feature', 'prompt', 'ageBand'];

  static const ageBands = [
    '2–3 years',
    '3–4 years',
    '3–5 years',
    '4–5 years',
    '4–6 years',
    '5–6 years',
  ];

  /// Team chain. The retired client default `gemini-1.5-flash` is not approved.
  static const approvedModels = [
    'gemini-3.8-flash',
    'gemini-3.6-flash',
    'gemini-3.7-flash',
    'gemini-3.5-flash',
    'gemini-3.5-flash-lite',
    'gemini-2.5-flash-lite',
    'gemini-3-flash',
    'gemini-3.1-flash-lite',
    'gemini-3-flash-preview',
    'gemini-2.5-flash',
    'gemini-3.1-flash-lite-preview',
  ];

  static const featuresByRole = {
    UserRole.parent: [
      AIFeatureType.assistantChat,
      AIFeatureType.activityGeneration,
      AIFeatureType.storyGeneration,
      AIFeatureType.parentCoaching,
    ],
    UserRole.teacher: [
      AIFeatureType.assistantChat,
      AIFeatureType.teacherCopilot,
      AIFeatureType.activityGeneration,
      AIFeatureType.storyGeneration,
    ],
    UserRole.admin: <AIFeatureType>[
      AIFeatureType.adminInsights,
      AIFeatureType.assistantChat,
    ],
  };

  static const _healthTerms = [
    'diagnos',
    'disorder',
    'adhd',
    'autism',
    'syndrome',
    'medication',
    'medicine',
    'therapy',
    'allergy',
    'allergies',
    'fever',
    'symptom',
    'vaccine',
    'prescription',
    'dosage',
    'hospital',
    'asthma',
    'seizure',
    'epilepsy',
    'medical',
    'illness',
  ];

  static final _personalPatterns = <RegExp>[
    RegExp(r'\bmy name is\b', caseSensitive: false),
    RegExp("child(?:'s|\u2019s|s)?\\s+name", caseSensitive: false),
    RegExp(r'\bstudent name\b', caseSensitive: false),
    RegExp(r'\bfull name\b', caseSensitive: false),
    RegExp(r'\bdate of birth\b', caseSensitive: false),
    RegExp(r'\bdob\b', caseSensitive: false),
    RegExp(r'\b(nurseryId|studentId|guardianUid|ownerUid|authorUid)\b'),
    RegExp('gemini_api_key', caseSensitive: false),
    RegExp(r'\bapi[_ ]?key\b', caseSensitive: false),
    RegExp(r'[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}', caseSensitive: false),
    RegExp(r'\b\d{3}[-.\s]?\d{3}[-.\s]?\d{4}\b'),
    RegExp(r'\+\d{8,15}'),
  ];

  static String normalizeAgeBand(String value) {
    return value.trim().replaceAll('-', '–').replaceAll('—', '–');
  }

  /// Live payload. Account ids and extra form fields stay on the device.
  static Map<String, Object?> payloadFor(AIRequest request) {
    return {
      'feature': request.type.name,
      'prompt': composeLivePrompt(
        type: request.type,
        prompt: request.prompt,
        parameters: request.parameters,
      ),
      'ageBand': normalizeAgeBand(request.parameters['ageBand'] ?? ''),
    };
  }

  static AiContractDecision validatePayload(Object? data) {
    if (data is! Map) {
      return AiContractDecision._invalid(
        'invalid_payload',
        'The request could not be read.',
      );
    }
    final payload = <String, Object?>{};
    for (final entry in data.entries) {
      final key = entry.key;
      if (key is! String) {
        return AiContractDecision._invalid(
          'invalid_payload',
          'The request could not be read.',
        );
      }
      payload[key] = entry.value;
    }

    final unexpected = payload.keys.where(
      (key) => !allowedFields.contains(key),
    );
    if (unexpected.isNotEmpty) {
      return AiContractDecision._reject(
        'invalid-argument',
        'unexpected_field',
        'The request includes a field the assistant does not accept.',
      );
    }

    final featureName = payload['feature'];
    final feature = featureName is String
        ? _featureFromName(featureName)
        : null;
    if (feature == null) {
      return AiContractDecision._reject(
        'invalid-argument',
        'invalid_feature',
        'The assistant feature is not recognized.',
      );
    }

    final ageRaw = payload['ageBand'];
    if (ageRaw is! String) {
      return AiContractDecision._reject(
        'invalid-argument',
        'invalid_age_band',
        'Choose an age band from the nursery list.',
      );
    }
    final ageBand = normalizeAgeBand(ageRaw);
    if (!ageBands.contains(ageBand)) {
      return AiContractDecision._reject(
        'invalid-argument',
        'invalid_age_band',
        'Choose an age band from the nursery list.',
      );
    }

    final promptRaw = payload['prompt'];
    if (promptRaw is! String) {
      return AiContractDecision._invalid(
        'invalid_payload',
        'The request could not be read.',
      );
    }
    if (promptRaw.length > maxPromptLength) {
      return AiContractDecision._reject(
        'invalid-argument',
        'oversized_prompt',
        'The prompt is too long.',
      );
    }
    final prompt = promptRaw.trim();
    if (prompt.length > maxPromptLength) {
      return AiContractDecision._reject(
        'invalid-argument',
        'oversized_prompt',
        'The prompt is too long.',
      );
    }
    final meaningful = RegExp('[A-Za-z0-9]').allMatches(prompt).length;
    if (meaningful < minMeaningfulCharacters) {
      return AiContractDecision._reject(
        'invalid-argument',
        'prompt_too_short',
        'Add a few words so the assistant knows what to suggest.',
      );
    }
    final lowered = prompt.toLowerCase();
    final medical =
        _healthTerms.any(lowered.contains) ||
        ParentGuidance.containsSensitiveClaim(prompt);
    if (feature != AIFeatureType.parentCoaching && medical) {
      return AiContractDecision._reject(
        'invalid-argument',
        'health_data',
        'Health details cannot be sent to the assistant.',
      );
    }
    if (_personalPatterns.any((pattern) => pattern.hasMatch(prompt))) {
      return AiContractDecision._reject(
        'invalid-argument',
        'personal_data',
        'Names and contact details cannot be sent to the assistant.',
      );
    }

    return AiContractDecision._accepted(
      feature: feature,
      prompt: prompt,
      ageBand: ageBand,
    );
  }

  /// Full server decision. [caller] must already be verified claims.
  static AiContractDecision evaluate(Object? data, VerifiedAiCaller? caller) {
    final payload = validatePayload(data);
    if (!payload.ok) return payload;
    if (caller == null || caller.uid.trim().isEmpty) {
      return AiContractDecision._reject(
        'unauthenticated',
        'unauthenticated',
        'Sign in is required.',
      );
    }
    final nurseryId = caller.nurseryId?.trim() ?? '';
    if (nurseryId.isEmpty) {
      return AiContractDecision._reject(
        'permission-denied',
        'missing_tenant',
        'The signed-in account is missing a nursery assignment.',
      );
    }
    final allowed = featuresByRole[caller.role] ?? const <AIFeatureType>[];
    if (!allowed.contains(payload.feature)) {
      return AiContractDecision._reject(
        'permission-denied',
        'unauthorized_feature',
        'This assistant tool is not available for the signed-in role.',
      );
    }
    return payload;
  }

  static bool allows(UserRole? role, AIFeatureType feature) {
    return (featuresByRole[role] ?? const <AIFeatureType>[]).contains(feature);
  }

  static UserRole? roleFromClaim(Object? value) {
    switch (value) {
      case 'parent':
        return UserRole.parent;
      case 'teacher':
        return UserRole.teacher;
      case 'admin':
        return UserRole.admin;
      default:
        return null;
    }
  }

  static AIFeatureType? _featureFromName(String name) {
    for (final feature in AIFeatureType.values) {
      if (feature.name == name) return feature;
    }
    return null;
  }
}

/// Auth token facts. This is not parsed from the callable body.
class VerifiedAiCaller {
  final String uid;
  final UserRole? role;
  final String? nurseryId;

  const VerifiedAiCaller({
    required this.uid,
    required this.role,
    required this.nurseryId,
  });

  factory VerifiedAiCaller.fromClaims({
    required String? uid,
    required Object? role,
    required Object? nurseryId,
  }) {
    return VerifiedAiCaller(
      uid: uid?.trim() ?? '',
      role: AiCallableContract.roleFromClaim(role),
      nurseryId: nurseryId is String && nurseryId.trim().isNotEmpty
          ? nurseryId.trim()
          : null,
    );
  }
}

class AiContractDecision {
  final bool ok;
  final String code;
  final String reason;
  final String message;
  final AIFeatureType? feature;
  final String? prompt;
  final String? ageBand;

  const AiContractDecision._({
    required this.ok,
    required this.code,
    required this.reason,
    required this.message,
    required this.feature,
    required this.prompt,
    required this.ageBand,
  });

  const AiContractDecision._accepted({
    required AIFeatureType feature,
    required String prompt,
    required String ageBand,
  }) : this._(
         ok: true,
         code: 'ok',
         reason: 'accepted',
         message: '',
         feature: feature,
         prompt: prompt,
         ageBand: ageBand,
       );

  factory AiContractDecision._invalid(String reason, String message) {
    return AiContractDecision._reject('invalid-argument', reason, message);
  }

  const AiContractDecision._reject(String code, String reason, String message)
    : this._(
        ok: false,
        code: code,
        reason: reason,
        message: message,
        feature: null,
        prompt: null,
        ageBand: null,
      );
}

/// Confirms the callable matrix still matches the screens' access helper.
bool aiCallableAccessMatchesFeatureAccess() {
  for (final role in UserRole.values) {
    final contract = AiCallableContract.featuresByRole[role];
    final screens = AIFeatureAccess.forRole(role);
    if (contract == null || contract.length != screens.length) return false;
    for (final feature in screens) {
      if (!contract.contains(feature)) return false;
    }
  }
  return true;
}
