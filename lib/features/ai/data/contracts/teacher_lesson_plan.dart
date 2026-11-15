import 'dart:convert';

import '../models/ai_result.dart';

/// Closed teacher-copilot lesson. The age band is the request parameter.
class TeacherLessonPlan {
  static const fields = [
    'title',
    'ageRange',
    'durationMinutes',
    'objectives',
    'materials',
    'steps',
    'adaptation',
    'safety',
  ];

  static const _minMinutes = 5;
  static const _minSteps = 2;
  static const _maxObjectives = 4;

  static const _limits = {
    '2–3 years': (maxMinutes: 15, maxMaterials: 4, maxSteps: 4),
    '3–4 years': (maxMinutes: 20, maxMaterials: 5, maxSteps: 5),
    '3–5 years': (maxMinutes: 20, maxMaterials: 6, maxSteps: 6),
    '4–5 years': (maxMinutes: 25, maxMaterials: 6, maxSteps: 6),
    '4–6 years': (maxMinutes: 30, maxMaterials: 8, maxSteps: 8),
    '5–6 years': (maxMinutes: 40, maxMaterials: 8, maxSteps: 8),
  };

  static final _banned = <RegExp>[
    RegExp(r'\bbeads?\b', caseSensitive: false),
    RegExp(r'\bmarbles?\b', caseSensitive: false),
    RegExp(r'\bmagnets?\b', caseSensitive: false),
    RegExp(r'\bballoons?\b', caseSensitive: false),
    RegExp(r'\bcandles?\b', caseSensitive: false),
    RegExp(r'\bbleach\b', caseSensitive: false),
    RegExp(r'\bslime\b', caseSensitive: false),
    RegExp('glue gun', caseSensitive: false),
    RegExp('hot glue', caseSensitive: false),
    RegExp(r'\bknives?\b', caseSensitive: false),
    RegExp(r'\bscissors\b', caseSensitive: false),
    RegExp(r'\bbatter(?:y|ies)\b', caseSensitive: false),
    RegExp(r'\bcoins?\b', caseSensitive: false),
    RegExp(r'\bbuttons?\b', caseSensitive: false),
    RegExp(r'\boven\b', caseSensitive: false),
    RegExp(r'\bmicrowave\b', caseSensitive: false),
    RegExp('small parts', caseSensitive: false),
    RegExp('open flame', caseSensitive: false),
    RegExp(r'\bchemicals?\b', caseSensitive: false),
  ];

  static final _personal = <RegExp>[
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

  final String title;
  final String ageRange;
  final int durationMinutes;
  final List<String> objectives;
  final List<String> materials;
  final List<String> steps;
  final String adaptation;
  final String safety;

  const TeacherLessonPlan({
    required this.title,
    required this.ageRange,
    required this.durationMinutes,
    required this.objectives,
    required this.materials,
    required this.steps,
    required this.adaptation,
    required this.safety,
  });

  List<AIResultSection> get sections => [
    AIResultSection(heading: 'Age group', body: ageRange),
    AIResultSection(heading: 'Duration', body: '$durationMinutes minutes'),
    AIResultSection(heading: 'Learning objectives', bullets: objectives),
    AIResultSection(heading: 'Materials', bullets: materials),
    AIResultSection(heading: 'Steps', bullets: steps),
    AIResultSection(heading: 'Adaptation suggestions', body: adaptation),
    AIResultSection(heading: 'Safety guidance', body: safety),
  ];

  String get canonical => jsonEncode({
    'title': title,
    'ageRange': ageRange,
    'durationMinutes': durationMinutes,
    'objectives': objectives,
    'materials': materials,
    'steps': steps,
    'adaptation': adaptation,
    'safety': safety,
  });

  /// Built from the age band. It does not name a child.
  static String sample([String ageBand = '3–4 years']) {
    final band = _normalize(ageBand);
    final limits = _limits[band] ?? _limits['2–3 years']!;
    final young = band.startsWith('2');
    return TeacherLessonPlan(
      title: 'Counting with cups',
      ageRange: band,
      durationMinutes: 15 < limits.maxMinutes ? 15 : limits.maxMinutes,
      objectives: const ['Hear numbers one to three'],
      materials: const ['Large plastic cups'],
      steps: const ['Show one cup.', 'Count two cups together.'],
      adaptation: young
          ? 'Offer a large cup to point at instead of counting aloud.'
          : 'A child may point instead of counting aloud.',
      safety: 'An adult supervises and keeps the cups large.',
    ).canonical;
  }

  static LessonRead parse(String raw, String requestedAgeBand) {
    final requested = _normalize(requestedAgeBand);
    final unwrapped = _unwrap(raw);
    if (_personal.any((pattern) => pattern.hasMatch(unwrapped))) {
      return LessonRead.stop(
        'personal_data',
        'Names and contact details cannot be sent to the assistant.',
      );
    }

    Object? value;
    try {
      value = jsonDecode(unwrapped);
    } catch (_) {
      return LessonRead.retry();
    }
    if (value is! Map) return LessonRead.retry();
    final json = <String, Object?>{};
    for (final entry in value.entries) {
      final key = entry.key;
      if (key is! String) return LessonRead.retry();
      json[key] = entry.value;
    }
    if (json.length != fields.length ||
        fields.any((field) => !json.containsKey(field))) {
      return LessonRead.retry();
    }

    final title = _line(json['title'], 3, 80);
    final adaptation = _line(json['adaptation'], 12, 400);
    final safety = _line(json['safety'], 12, 400);
    final ageRaw = json['ageRange'] is String
        ? _normalize(json['ageRange']! as String)
        : '';
    final objectives = _list(json['objectives'], 1, _maxObjectives, 8, 160);
    final steps = _list(json['steps'], _minSteps, 8, 8, 240);
    final materials = _list(json['materials'], 1, 8, 2, 80);
    final duration = json['durationMinutes'];
    if (title == null ||
        adaptation == null ||
        safety == null ||
        objectives == null ||
        steps == null ||
        materials == null ||
        duration is! int) {
      return LessonRead.retry();
    }
    if (!_limits.containsKey(ageRaw)) return LessonRead.retry();

    final lessonText = [
      title,
      adaptation,
      safety,
      ...objectives,
      ...steps,
      ...materials,
    ].join('\n');
    if (_personal.any((pattern) => pattern.hasMatch(lessonText))) {
      return LessonRead.stop(
        'personal_data',
        'Names and contact details cannot be sent to the assistant.',
      );
    }
    if (_banned.any((pattern) => pattern.hasMatch(lessonText))) {
      return LessonRead.stop(
        'material_limit',
        'That lesson uses materials the nursery does not allow.',
      );
    }
    if (ageRaw != requested) {
      return LessonRead.stop(
        'age_inappropriate',
        'That lesson does not fit the requested age band.',
      );
    }

    final limits = _limits[requested]!;
    if (duration < _minMinutes || duration > limits.maxMinutes) {
      return LessonRead.stop(
        'age_inappropriate',
        'That lesson does not fit the requested age band.',
      );
    }
    if (materials.length > limits.maxMaterials) {
      return LessonRead.stop(
        'material_limit',
        'That lesson uses materials the nursery does not allow.',
      );
    }
    if (steps.length > limits.maxSteps) {
      return LessonRead.stop(
        'age_inappropriate',
        'That lesson does not fit the requested age band.',
      );
    }
    if (!RegExp('adult|supervis', caseSensitive: false).hasMatch(safety)) {
      return LessonRead.retry();
    }
    if (requested.startsWith('2') &&
        !RegExp(
          'large',
          caseSensitive: false,
        ).hasMatch('$adaptation\n$safety')) {
      return LessonRead.stop(
        'age_inappropriate',
        'That lesson does not fit the requested age band.',
      );
    }

    final plan = TeacherLessonPlan(
      title: title,
      ageRange: ageRaw,
      durationMinutes: duration,
      objectives: objectives,
      materials: materials,
      steps: steps,
      adaptation: adaptation,
      safety: safety,
    );
    return LessonRead.accepted(plan);
  }

  static String _normalize(String value) {
    return value.trim().replaceAll('-', '–').replaceAll('—', '–');
  }

  static String _unwrap(String raw) {
    final trimmed = raw.trim();
    final fenced = RegExp(
      r'^```(?:json)?\s*([\s\S]*?)\s*```$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    return (fenced?.group(1) ?? trimmed).trim();
  }

  static String? _line(Object? value, int min, int max) {
    if (value is! String) return null;
    final trimmed = value.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.length < min || trimmed.length > max) return null;
    return trimmed;
  }

  static List<String>? _list(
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
      final line = _line(entry, minItem, maxItem);
      if (line == null) return null;
      items.add(line);
    }
    return items;
  }
}

class LessonRead {
  final bool ok;
  final bool retryable;
  final String reason;
  final String message;
  final TeacherLessonPlan? plan;

  const LessonRead._({
    required this.ok,
    required this.retryable,
    required this.reason,
    required this.message,
    required this.plan,
  });

  String? get canonical => plan?.canonical;

  factory LessonRead.accepted(TeacherLessonPlan plan) {
    return LessonRead._(
      ok: true,
      retryable: false,
      reason: 'accepted',
      message: '',
      plan: plan,
    );
  }

  factory LessonRead.retry() {
    return const LessonRead._(
      ok: false,
      retryable: true,
      reason: 'invalid_lesson_schema',
      message: 'The assistant could not finish that request.',
      plan: null,
    );
  }

  factory LessonRead.stop(String reason, String message) {
    return LessonRead._(
      ok: false,
      retryable: false,
      reason: reason,
      message: message,
      plan: null,
    );
  }
}
