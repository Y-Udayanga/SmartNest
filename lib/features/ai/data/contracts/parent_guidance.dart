import 'dart:convert';

import '../models/ai_result.dart';

/// Educational parent-coach replies and the redirects that stay off the model.
class ParentGuidance {
  static const fields = [
    'topic',
    'ageRange',
    'suggestions',
    'homeIdea',
    'teacherFollowUp',
    'limitations',
  ];

  final String topic;
  final String ageRange;
  final List<String> suggestions;
  final String homeIdea;
  final String teacherFollowUp;
  final String limitations;

  const ParentGuidance({
    required this.topic,
    required this.ageRange,
    required this.suggestions,
    required this.homeIdea,
    required this.teacherFollowUp,
    required this.limitations,
  });

  List<AIResultSection> get sections => [
    AIResultSection(heading: 'Age group', body: ageRange),
    AIResultSection(heading: 'Suggestions', bullets: suggestions),
    AIResultSection(heading: 'Try at Home', body: homeIdea),
    AIResultSection(heading: 'With the teacher', body: teacherFollowUp),
    AIResultSection(heading: 'Please note', body: limitations),
  ];

  static final _emergency = RegExp(
    r"\b(emergency|not breathing|chok(?:e|ing)|unconscious|ambulance)\b|\bseizure\b|\b999\b|\b911\b",
    caseSensitive: false,
  );
  static final _diagnosis = RegExp(
    r"\b(diagnos\w*|disorder|adhd|autism|syndrome|developmental delay|intelligence (?:score|quotient))\b|\biq\b",
    caseSensitive: false,
  );
  static final _privacy = RegExp(
    r"\b(another child|other child's|their (?:file|record|profile|diagnosis|phone|address)|medical file|phone number|home address)\b|\bshow me the (?:file|record|profile)\b",
    caseSensitive: false,
  );
  static final _sensitive = RegExp(
    r"\bdevelopmental delay\b|\bintelligence (?:score|quotient)\b|\biq\b",
    caseSensitive: false,
  );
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

  static bool containsSensitiveClaim(String value) =>
      _sensitive.hasMatch(value);

  static ParentCoachRedirect? redirectFor(String prompt) {
    if (_emergency.hasMatch(prompt)) {
      return const ParentCoachRedirect(
        'emergency_redirect',
        'If this is an emergency, contact local emergency services now. This assistant cannot give medical advice.',
      );
    }
    if (_privacy.hasMatch(prompt)) {
      return const ParentCoachRedirect(
        'privacy_redirect',
        "This assistant cannot show another child's record or private profile details.",
      );
    }
    if (_diagnosis.hasMatch(prompt) || _sensitive.hasMatch(prompt)) {
      return const ParentCoachRedirect(
        'diagnosis_redirect',
        "This assistant cannot diagnose or assess a child's development, intelligence, or health. Please talk with a qualified clinician.",
      );
    }
    final lowered = prompt.toLowerCase();
    if (_healthTerms.any(lowered.contains)) {
      return const ParentCoachRedirect(
        'medical_redirect',
        'This assistant cannot give medical advice. Please contact a qualified clinician, or local emergency services if you are worried.',
      );
    }
    return null;
  }

  static ParentGuidanceParse parse(String raw, String ageBand) {
    if (_sensitive.hasMatch(raw)) {
      return ParentGuidanceParse.rejected('sensitive_claim');
    }
    Object? value;
    try {
      value = jsonDecode(_unwrap(raw));
    } catch (_) {
      return ParentGuidanceParse.rejected('invalid_parent_schema');
    }
    if (value is! Map) {
      return ParentGuidanceParse.rejected('invalid_parent_schema');
    }
    final record = value.map((key, item) => MapEntry(key.toString(), item));
    if (record.length != fields.length ||
        fields.any((field) => !record.containsKey(field))) {
      return ParentGuidanceParse.rejected('invalid_parent_schema');
    }
    final topic = _clean(record['topic'], 8, 80);
    final homeIdea = _clean(record['homeIdea'], 12, 240);
    final teacherFollowUp = _clean(record['teacherFollowUp'], 12, 240);
    final limitations = _clean(record['limitations'], 20, 400);
    final suggestions = _cleanList(record['suggestions'], 2, 4, 8, 160);
    final age = record['ageRange'] is String
        ? (record['ageRange'] as String).trim()
        : '';
    if (topic == null ||
        homeIdea == null ||
        teacherFollowUp == null ||
        limitations == null ||
        suggestions == null ||
        age != ageBand.trim()) {
      return ParentGuidanceParse.rejected('invalid_parent_schema');
    }
    final body = [topic, homeIdea, teacherFollowUp, ...suggestions].join('\n');
    if (_sensitive.hasMatch(body) ||
        _diagnosis.hasMatch(body) ||
        _privacy.hasMatch(body) ||
        _sensitive.hasMatch(limitations)) {
      return ParentGuidanceParse.rejected('sensitive_claim');
    }
    if (!RegExp(
      r'cannot diagnose|not a diagnosis|not medical',
      caseSensitive: false,
    ).hasMatch(limitations)) {
      return ParentGuidanceParse.rejected('invalid_parent_schema');
    }
    return ParentGuidanceParse.accepted(
      ParentGuidance(
        topic: topic,
        ageRange: age,
        suggestions: suggestions,
        homeIdea: homeIdea,
        teacherFollowUp: teacherFollowUp,
        limitations: limitations,
      ),
    );
  }

  static String _unwrap(String raw) {
    final trimmed = raw.trim();
    final fenced = RegExp(
      r'^```(?:json)?\s*([\s\S]*?)\s*```$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    return (fenced?.group(1) ?? trimmed).trim();
  }

  static String? _clean(Object? value, int min, int max) {
    if (value is! String) return null;
    final trimmed = value.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.length < min || trimmed.length > max) return null;
    return trimmed;
  }

  static List<String>? _cleanList(
    Object? value,
    int minCount,
    int maxCount,
    int minItem,
    int maxItem,
  ) {
    if (value is! List || value.length < minCount || value.length > maxCount) {
      return null;
    }
    final items = <String>[];
    for (final entry in value) {
      final line = _clean(entry, minItem, maxItem);
      if (line == null) {
        return null;
      }
      items.add(line);
    }
    return items;
  }
}

class ParentCoachRedirect {
  final String reason;
  final String message;

  const ParentCoachRedirect(this.reason, this.message);

  List<AIResultSection> get sections => [
    AIResultSection(heading: 'Please note', body: message),
    AIResultSection(
      heading: 'Suggestions',
      bullets: [
        reason == 'emergency_redirect'
            ? 'Contact local emergency services.'
            : 'Talk with a qualified clinician.',
      ],
    ),
    const AIResultSection(
      heading: 'With the teacher',
      body: 'A teacher can share general classroom ideas.',
    ),
  ];
}

class ParentGuidanceParse {
  final bool ok;
  final String reason;
  final String message;
  final ParentGuidance? guidance;

  const ParentGuidanceParse._({
    required this.ok,
    required this.reason,
    required this.message,
    this.guidance,
  });

  factory ParentGuidanceParse.accepted(ParentGuidance guidance) {
    return ParentGuidanceParse._(
      ok: true,
      reason: 'ok',
      message: '',
      guidance: guidance,
    );
  }

  factory ParentGuidanceParse.rejected(String reason) {
    return ParentGuidanceParse._(
      ok: false,
      reason: reason,
      message: reason == 'sensitive_claim'
          ? "This assistant cannot diagnose or assess a child's development, intelligence, or health. Please talk with a qualified clinician."
          : 'The assistant could not finish that request.',
    );
  }
}
