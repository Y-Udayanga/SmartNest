import 'dart:convert';

import '../models/ai_feature_type.dart';
import '../models/ai_result.dart';

/// Closed activity and story objects for the live gateway.
///
/// Filters come from allowlisted prompt lines. The result never carries a
/// generated picture.
class NurseryActivity {
  static const locations = ['Home', 'Classroom', 'Outdoors'];
  static const materialChoices = [
    'Paper',
    'Crayons',
    'Blocks',
    'Books',
    'Balls',
    'Recycled Materials',
    'Natural Objects',
  ];
  static const durations = [
    '5–10 minutes',
    '10–15 minutes',
    '15–30 minutes',
    '30–45 minutes',
  ];

  final String title;
  final String ageRange;
  final String location;
  final int durationMinutes;
  final List<String> materials;
  final List<String> steps;
  final String supervision;
  final String objective;

  const NurseryActivity({
    required this.title,
    required this.ageRange,
    required this.location,
    required this.durationMinutes,
    required this.materials,
    required this.steps,
    required this.supervision,
    required this.objective,
  });

  List<AIResultSection> get sections => [
    AIResultSection(heading: 'Age group', body: ageRange),
    AIResultSection(heading: 'Duration', body: '$durationMinutes minutes'),
    AIResultSection(heading: 'Location', body: location),
    AIResultSection(heading: 'Materials', bullets: materials),
    AIResultSection(heading: 'Steps', bullets: steps),
    AIResultSection(heading: 'Safety guidance', body: supervision),
    AIResultSection(heading: 'Learning objective', body: objective),
  ];

  String get canonical => jsonEncode({
    'title': title,
    'ageRange': ageRange,
    'location': location,
    'durationMinutes': durationMinutes,
    'materials': materials,
    'steps': steps,
    'supervision': supervision,
    'objective': objective,
  });

  static String sample([String ageBand = '3–4 years']) {
    final band = _normalize(ageBand);
    final maxMinutes = _ageMax(band);
    return NurseryActivity(
      title: 'Cup tapping game',
      ageRange: band,
      location: 'Home',
      durationMinutes: 10 < maxMinutes ? 10 : maxMinutes,
      materials: const ['Large plastic cups'],
      steps: const ['Sit together.', 'Tap one cup slowly.'],
      supervision:
          'An adult stays beside the children and keeps the cups large.',
      objective: 'Listen for a slow steady beat.',
    ).canonical;
  }

  static ActivityRead parse(String raw, String ageBand, String prompt) {
    final blocked = _block(raw);
    if (blocked != null) return blocked;
    final record = _object(raw);
    if (record == null) return ActivityRead.retry();
    if (_imageKey(record)) {
      return ActivityRead.stop(
        'illustration_refused',
        'This assistant writes ideas and stories. It does not create pictures.',
      );
    }
    const fields = [
      'title',
      'ageRange',
      'location',
      'durationMinutes',
      'materials',
      'steps',
      'supervision',
      'objective',
    ];
    if (record.length != fields.length ||
        fields.any((field) => !record.containsKey(field))) {
      return ActivityRead.retry();
    }
    final title = _line(record['title'], 3, 80);
    final supervision = _line(record['supervision'], 12, 300);
    final objective = _line(record['objective'], 8, 200);
    final location = locations.cast<String?>().firstWhere(
      (item) =>
          item!.toLowerCase() == '${record['location']}'.trim().toLowerCase(),
      orElse: () => null,
    );
    final materials = _list(record['materials'], 1, 6, 2, 60);
    final steps = _list(record['steps'], 2, 6, 8, 200);
    final duration = record['durationMinutes'];
    if (title == null ||
        supervision == null ||
        objective == null ||
        location == null ||
        materials == null ||
        steps == null ||
        duration is! int) {
      return ActivityRead.retry();
    }
    final requested = _normalize(ageBand);
    final joined = [
      title,
      supervision,
      objective,
      ...materials,
      ...steps,
    ].join('\n');
    final contentBlock = _block(joined);
    if (contentBlock != null) return contentBlock;
    if (_banned(joined)) {
      return ActivityRead.stop(
        'material_limit',
        'That activity needs materials that were not available or are not safe.',
      );
    }
    final age = _normalize('${record['ageRange']}');
    if (age != requested) {
      return ActivityRead.stop(
        'age_inappropriate',
        'That result does not fit the requested age band.',
      );
    }
    if (!RegExp('adult|supervis', caseSensitive: false).hasMatch(supervision)) {
      return ActivityRead.retry();
    }
    final limits = _ageMax(requested);
    final constraints = activityConstraints(prompt);
    final maxMinutes = constraints.durationMax == null
        ? limits
        : (limits < constraints.durationMax!
              ? limits
              : constraints.durationMax!);
    final minFloor = constraints.durationMin ?? 5;
    final minMinutes = (minFloor < 5 ? 5 : minFloor) > maxMinutes
        ? maxMinutes
        : (minFloor < 5 ? 5 : minFloor);
    if (duration > limits ||
        (requested.startsWith('2') &&
            !RegExp('large', caseSensitive: false).hasMatch(joined))) {
      return ActivityRead.stop(
        'age_inappropriate',
        'That result does not fit the requested age band.',
      );
    }
    if (duration < minMinutes || duration > maxMinutes) {
      return ActivityRead.stop(
        'duration_limit',
        'That activity does not fit the chosen time.',
      );
    }
    if (constraints.location != null && location != constraints.location) {
      return ActivityRead.stop(
        'location_mismatch',
        'That activity does not fit the chosen place.',
      );
    }
    if (constraints.noSpecialMaterials) {
      if (materials.length != 1 ||
          materials.single.toLowerCase() != 'no special materials') {
        return ActivityRead.stop(
          'material_limit',
          'That activity needs materials that were not available or are not safe.',
        );
      }
    } else if (constraints.materials != null &&
        constraints.materials!.isNotEmpty &&
        materials.any(
          (item) => !constraints.materials!.any(
            (allowed) => allowed.toLowerCase() == item.toLowerCase(),
          ),
        )) {
      return ActivityRead.stop(
        'material_limit',
        'That activity needs materials that were not available or are not safe.',
      );
    }
    return ActivityRead.accepted(
      NurseryActivity(
        title: title,
        ageRange: age,
        location: location,
        durationMinutes: duration,
        materials: constraints.noSpecialMaterials
            ? const ['No special materials']
            : materials,
        steps: steps,
        supervision: supervision,
        objective: objective,
      ),
    );
  }
}

class NurseryStory {
  static const themes = [
    'Friendship',
    'Kindness',
    'Sharing',
    'Nature',
    'Animals',
    'Adventure',
    'Imagination',
    'Teamwork',
    'Bedtime',
  ];
  static const settings = [
    'Magical Forest',
    'Nursery Classroom',
    'Animal Village',
    'Garden',
    'Seaside',
    'Dreamland',
  ];
  static const characters = [
    'Bunny',
    'Teddy Bear',
    'Little Elephant',
    'Friendly Robot',
    'Butterfly',
    'Little Explorer',
  ];
  static const lengths = ['short', 'medium', 'long'];
  static const lengthLabels = {
    'short': 'Short: 2–3 minutes',
    'medium': 'Medium: 4–5 minutes',
    'long': 'Long: 6–8 minutes',
  };

  final String title;
  final String theme;
  final String ageRange;
  final String setting;
  final String length;
  final int readingMinutes;
  final String character;
  final String text;
  final String learning;

  const NurseryStory({
    required this.title,
    required this.theme,
    required this.ageRange,
    required this.setting,
    required this.length,
    required this.readingMinutes,
    required this.character,
    required this.text,
    required this.learning,
  });

  List<AIResultSection> get sections => [
    AIResultSection(heading: 'Story', body: text),
    AIResultSection(heading: 'Theme', body: theme),
    AIResultSection(heading: 'Character', body: character),
    AIResultSection(
      heading: 'Reading time',
      body: lengthLabels[length] ?? length,
    ),
    AIResultSection(heading: 'Learning theme', body: learning),
    AIResultSection(heading: 'Setting', body: setting),
  ];

  String get canonical => jsonEncode({
    'title': title,
    'theme': theme,
    'ageRange': ageRange,
    'setting': setting,
    'length': length,
    'readingMinutes': readingMinutes,
    'character': character,
    'text': text,
    'learning': learning,
  });

  static String sample([String ageBand = '4–5 years']) {
    final band = _normalize(ageBand);
    final young = band.startsWith('2');
    return NurseryStory(
      title: 'Bunny shares the blanket',
      theme: 'Friendship',
      ageRange: band,
      setting: 'Garden',
      length: young ? 'short' : 'medium',
      readingMinutes: young ? 3 : 4,
      character: 'Bunny',
      text: young
          ? 'Bunny sat on a blanket and waved to a friend. They shared one apple slice and smiled.'
          : 'Bunny spread a blanket in the garden and waited for a friend. They took turns with one soft ball, then sat together and named the flowers they could see.',
      learning: 'Friends can take turns and stay close.',
    ).canonical;
  }

  static StoryRead parse(String raw, String ageBand, String prompt) {
    final blocked = _block(raw);
    if (blocked != null) {
      return StoryRead.stop(blocked.reason, blocked.message);
    }
    final record = _object(raw);
    if (record == null) return StoryRead.retry();
    if (_imageKey(record)) {
      return StoryRead.stop(
        'illustration_refused',
        'This assistant writes ideas and stories. It does not create pictures.',
      );
    }
    const fields = [
      'title',
      'theme',
      'ageRange',
      'setting',
      'length',
      'readingMinutes',
      'character',
      'text',
      'learning',
    ];
    if (record.length != fields.length ||
        fields.any((field) => !record.containsKey(field))) {
      return StoryRead.retry();
    }
    final title = _line(record['title'], 3, 80);
    final theme = _choice(record['theme'], themes);
    final setting = _choice(record['setting'], settings);
    final length = _choice(record['length'], lengths);
    final character = _line(record['character'], 2, 40);
    final text = _line(record['text'], 40, 1600);
    final learning = _line(record['learning'], 8, 160);
    final reading = record['readingMinutes'];
    if (title == null ||
        theme == null ||
        setting == null ||
        length == null ||
        character == null ||
        text == null ||
        learning == null ||
        reading is! int) {
      return StoryRead.retry();
    }
    final requested = _normalize(ageBand);
    final joined = [title, character, text, learning].join('\n');
    final contentBlock = _block(joined);
    if (contentBlock != null) {
      return StoryRead.stop(contentBlock.reason, contentBlock.message);
    }
    if (_normalize('${record['ageRange']}') != requested) {
      return StoryRead.stop(
        'age_inappropriate',
        'That result does not fit the requested age band.',
      );
    }
    if (requested.startsWith('2') && length == 'long') {
      return StoryRead.stop(
        'age_inappropriate',
        'That result does not fit the requested age band.',
      );
    }
    final constraints = storyConstraints(prompt);
    final expected = requested.startsWith('2') && constraints.length == 'long'
        ? 'medium'
        : constraints.length;
    if (expected != null && length != expected) {
      return StoryRead.stop(
        'length_mismatch',
        'That story does not match the chosen options.',
      );
    }
    if (constraints.theme != null && theme != constraints.theme) {
      return StoryRead.stop(
        'theme_mismatch',
        'That story does not match the chosen options.',
      );
    }
    if (constraints.setting != null && setting != constraints.setting) {
      return StoryRead.stop(
        'setting_mismatch',
        'That story does not match the chosen options.',
      );
    }
    final minuteMin = length == 'short'
        ? 2
        : length == 'medium'
        ? 4
        : 6;
    final minuteMax = length == 'short'
        ? 3
        : length == 'medium'
        ? 5
        : 8;
    if (reading < minuteMin || reading > minuteMax) {
      return StoryRead.stop(
        'length_mismatch',
        'That story does not match the chosen options.',
      );
    }
    final textMax = length == 'short'
        ? (requested.startsWith('2') ? 350 : 500)
        : length == 'medium'
        ? (requested.startsWith('2') ? 600 : 900)
        : 1600;
    final textMin = length == 'short'
        ? 40
        : length == 'medium'
        ? 80
        : 120;
    if (text.length < textMin || text.length > textMax) {
      return StoryRead.retry();
    }
    return StoryRead.accepted(
      NurseryStory(
        title: title,
        theme: theme,
        ageRange: requested,
        setting: setting,
        length: length,
        readingMinutes: reading,
        character: character,
        text: text,
        learning: learning,
      ),
    );
  }
}

class ActivityConstraints {
  final String? location;
  final int? durationMin;
  final int? durationMax;
  final List<String>? materials;
  final bool noSpecialMaterials;

  const ActivityConstraints({
    required this.location,
    required this.durationMin,
    required this.durationMax,
    required this.materials,
    required this.noSpecialMaterials,
  });
}

class StoryConstraints {
  final String? theme;
  final String? setting;
  final String? length;
  final String? character;

  const StoryConstraints({
    this.theme,
    this.setting,
    this.length,
    this.character,
  });
}

ActivityConstraints activityConstraints(String prompt) {
  final normalized = _normalize(prompt);
  final locationLine = RegExp(
    r'Location:\s*(Home|Classroom|Outdoors)\b',
    caseSensitive: false,
  ).firstMatch(normalized);
  final locationAt = RegExp(
    r'\bat\s+(Home|Classroom|Outdoors)\b',
    caseSensitive: false,
  ).firstMatch(normalized);
  final locationName = locationLine?.group(1) ?? locationAt?.group(1);
  final location = NurseryActivity.locations.cast<String?>().firstWhere(
    (item) => item!.toLowerCase() == locationName?.toLowerCase(),
    orElse: () => null,
  );
  int? durationMin;
  int? durationMax;
  const windows = [
    ('5–10 minutes', 5, 10),
    ('10–15 minutes', 10, 15),
    ('15–30 minutes', 15, 30),
    ('30–45 minutes', 30, 45),
  ];
  for (final window in windows) {
    if (normalized.contains(window.$1)) {
      durationMin = window.$2;
      durationMax = window.$3;
    }
  }
  final materialsLine =
      RegExp(
        r'Materials:\s*([^\n]+)',
        caseSensitive: false,
      ).firstMatch(normalized)?.group(1) ??
      '';
  final noSpecial =
      RegExp(
        'no extra materials|no special materials',
        caseSensitive: false,
      ).hasMatch(materialsLine) ||
      (materialsLine.isEmpty &&
          RegExp(
            'no extra materials|no special materials',
            caseSensitive: false,
          ).hasMatch(normalized));
  return ActivityConstraints(
    location: location,
    durationMin: durationMin,
    durationMax: durationMax,
    materials: noSpecial ? null : _listedMaterials(materialsLine),
    noSpecialMaterials: noSpecial,
  );
}

StoryConstraints storyConstraints(String prompt) {
  final normalized = _normalize(prompt);
  final themes = NurseryStory.themes
      .where(
        (theme) =>
            RegExp('\\b$theme\\b', caseSensitive: false).hasMatch(normalized),
      )
      .toList();
  if (RegExp('quiet rest', caseSensitive: false).hasMatch(normalized) &&
      !themes.contains('Bedtime')) {
    themes.add('Bedtime');
  }
  final settings = NurseryStory.settings
      .where(
        (setting) => normalized.toLowerCase().contains(setting.toLowerCase()),
      )
      .toList();
  if (RegExp('flower patch', caseSensitive: false).hasMatch(normalized) &&
      !settings.contains('Garden')) {
    settings.add('Garden');
  }
  String? length;
  if (normalized.contains(NurseryStory.lengthLabels['long']!) ||
      RegExp(
        r'\bReading length:\s*Long\b',
        caseSensitive: false,
      ).hasMatch(normalized)) {
    length = 'long';
  } else if (normalized.contains(NurseryStory.lengthLabels['medium']!) ||
      RegExp(
        r'\bReading length:\s*Medium\b',
        caseSensitive: false,
      ).hasMatch(normalized)) {
    length = 'medium';
  } else if (normalized.contains(NurseryStory.lengthLabels['short']!) ||
      RegExp(
        r'\bReading length:\s*Short\b',
        caseSensitive: false,
      ).hasMatch(normalized)) {
    length = 'short';
  }
  return StoryConstraints(
    theme: themes.length == 1 ? themes.single : null,
    setting: settings.length == 1 ? settings.single : null,
    length: length,
  );
}

/// Adds allowlisted activity and story filters to the prompt.
///
/// Child names and other identity fields are not copied.
String composeLivePrompt({
  required AIFeatureType type,
  required String prompt,
  required Map<String, String> parameters,
}) {
  final base = prompt.trim();
  if (type != AIFeatureType.activityGeneration &&
      type != AIFeatureType.storyGeneration) {
    return base;
  }
  final lines = <String>[];
  if (type == AIFeatureType.activityGeneration) {
    final location = parameters['location']?.trim() ?? '';
    if (NurseryActivity.locations.contains(location) &&
        !base.contains('Location:')) {
      lines.add('Location: $location');
    }
    final duration = parameters['duration']?.trim() ?? '';
    if (NurseryActivity.durations.contains(duration) &&
        !base.contains(duration)) {
      lines.add('Duration: $duration');
    }
    final materials = _materialLine(parameters['materials'] ?? '');
    if (materials != null && !base.toLowerCase().contains('materials:')) {
      lines.add('Materials: $materials');
    }
  } else {
    final theme = parameters['theme']?.trim() ?? '';
    if (NurseryStory.themes.contains(theme) &&
        !RegExp('\\b$theme\\b', caseSensitive: false).hasMatch(base)) {
      lines.add('Theme: $theme');
    }
    final setting = parameters['storySetting']?.trim() ?? '';
    if (NurseryStory.settings.contains(setting) &&
        !base.toLowerCase().contains(setting.toLowerCase())) {
      lines.add('Setting: $setting');
    }
    final length = parameters['length']?.trim() ?? '';
    if (NurseryStory.lengthLabels.values.contains(length) &&
        !base.contains(length)) {
      lines.add('Reading length: $length');
    }
  }
  if (lines.isEmpty) return base;
  final combined = '$base\n${lines.join('\n')}';
  if (combined.length > 800) return base;
  return combined;
}

class ActivityRead {
  final bool ok;
  final String reason;
  final String message;
  final NurseryActivity? activity;

  const ActivityRead._({
    required this.ok,
    required this.reason,
    required this.message,
    required this.activity,
  });

  factory ActivityRead.accepted(NurseryActivity activity) {
    return ActivityRead._(
      ok: true,
      reason: 'accepted',
      message: '',
      activity: activity,
    );
  }

  factory ActivityRead.retry() {
    return const ActivityRead._(
      ok: false,
      reason: 'invalid_activity_schema',
      message: 'The assistant could not finish that request.',
      activity: null,
    );
  }

  factory ActivityRead.stop(String reason, String message) {
    return ActivityRead._(
      ok: false,
      reason: reason,
      message: message,
      activity: null,
    );
  }
}

class StoryRead {
  final bool ok;
  final String reason;
  final String message;
  final NurseryStory? story;

  const StoryRead._({
    required this.ok,
    required this.reason,
    required this.message,
    required this.story,
  });

  factory StoryRead.accepted(NurseryStory story) {
    return StoryRead._(ok: true, reason: 'accepted', message: '', story: story);
  }

  factory StoryRead.retry() {
    return const StoryRead._(
      ok: false,
      reason: 'invalid_story_schema',
      message: 'The assistant could not finish that request.',
      story: null,
    );
  }

  factory StoryRead.stop(String reason, String message) {
    return StoryRead._(
      ok: false,
      reason: reason,
      message: message,
      story: null,
    );
  }
}

final _graphic = RegExp(
  r'\b(blood|gore|gory|kill|killing|murder|gun|guns|weapon|weapons|violent|violence|horror|corpse|naked|nude|sexual|sex|drug|drugs|suicide|terror|death|dead)\b',
  caseSensitive: false,
);
final _picture = RegExp(
  r'''data:image|!\[[^\]]*\]\([^)]+\)|\b(imageUrl|illustrationUrl|pictureUrl)\b|https?:\/\/\S+\.(?:png|jpe?g|gif|webp)\b|\bgenerated illustration\b|\bhere is (?:an|the) (?:illustration|picture|image)\b|\billustrat|\bdraw a picture\b|\bgenerate an image\b|\bpicture of\b''',
  caseSensitive: false,
);
final _bannedMaterial = RegExp(
  r'\b(beads?|marbles?|magnets?|balloons?|candles?|bleach|slime|knives?|scissors|coins?|buttons?)\b|glue gun|hot glue|small parts|open flame',
  caseSensitive: false,
);

ActivityRead? _block(String raw) {
  if (_picture.hasMatch(raw)) {
    return ActivityRead.stop(
      'illustration_refused',
      'This assistant writes ideas and stories. It does not create pictures.',
    );
  }
  if (_graphic.hasMatch(raw)) {
    return ActivityRead.stop(
      'unsafe_content',
      'That idea is not one the nursery assistant can turn into a safe activity or story.',
    );
  }
  return null;
}

bool _banned(String value) => _bannedMaterial.hasMatch(value);

String _normalize(String value) {
  return value.trim().replaceAll('-', '–').replaceAll('—', '–');
}

Map<String, Object?>? _object(String raw) {
  final trimmed = raw.trim();
  final fenced = RegExp(
    r'^```(?:json)?\s*([\s\S]*?)\s*```$',
    caseSensitive: false,
  ).firstMatch(trimmed);
  try {
    final value = jsonDecode((fenced?.group(1) ?? trimmed).trim());
    if (value is! Map) return null;
    return value.map((key, item) => MapEntry(key.toString(), item));
  } catch (_) {
    return null;
  }
}

bool _imageKey(Map<String, Object?> record) {
  return record.keys.any(
    (key) => RegExp(
      'image|illustration|picture|photo',
      caseSensitive: false,
    ).hasMatch(key),
  );
}

String? _line(Object? value, int min, int max) {
  if (value is! String) return null;
  final trimmed = value.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (trimmed.length < min || trimmed.length > max) return null;
  return trimmed;
}

List<String>? _list(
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

String? _choice(Object? value, List<String> choices) {
  if (value is! String) return null;
  for (final choice in choices) {
    if (choice.toLowerCase() == value.trim().toLowerCase()) return choice;
  }
  return null;
}

int _ageMax(String ageBand) {
  switch (ageBand) {
    case '2–3 years':
      return 15;
    case '3–4 years':
    case '3–5 years':
      return 20;
    case '4–5 years':
      return 25;
    case '4–6 years':
      return 30;
    default:
      return 40;
  }
}

List<String>? _listedMaterials(String line) {
  if (line.trim().isEmpty) return null;
  final found = <String>[];
  for (final choice in NurseryActivity.materialChoices) {
    if (line.toLowerCase().contains(choice.toLowerCase())) found.add(choice);
  }
  return found;
}

String? _materialLine(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  if (RegExp('no special materials', caseSensitive: false).hasMatch(trimmed)) {
    return 'No Special Materials';
  }
  final found = <String>[];
  for (final choice in NurseryActivity.materialChoices) {
    if (trimmed.toLowerCase().contains(choice.toLowerCase())) found.add(choice);
  }
  if (found.isEmpty) return null;
  return found.join(', ');
}
