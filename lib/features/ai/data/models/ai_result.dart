import 'ai_feature_type.dart';

enum AIMockStatus { generated, failed }

enum AIFeedbackChoice { none, helpful, notHelpful }

class AIResultSection {
  final String heading;
  final String body;
  final List<String> bullets;

  const AIResultSection({
    required this.heading,
    this.body = '',
    this.bullets = const [],
  });
}

/// A demo result stored for the current app session.
///
/// [toIntegrationPayload] leaves out the signed-in account id so a future
/// client does not send it unless a later design explicitly asks for it.
class AIResult {
  static const String demoDisclaimer =
      'Demo AI Response – Generated from SmartNest sample content.';

  static const String sourceLabel = 'SmartNest sample library';

  final String? modelUsed;
  final String id;
  final String requestId;
  final AIFeatureType type;
  final String title;
  final String content;
  final List<AIResultSection> sections;
  final DateTime createdAt;
  final AIMockStatus mockStatus;
  final bool isSaved;
  final String ownerUserId;
  final String promptSnapshot;
  final Map<String, String> parameters;
  final AIFeedbackChoice feedback;
  final bool isSafetyRedirect;
  final bool isFavorite;
  final bool isReviewed;
  final bool fromCallable;
  final DateTime? savedAt;
  final String? refinedFromId;

  const AIResult({
    this.modelUsed,
    required this.id,
    required this.requestId,
    required this.type,
    required this.title,
    required this.content,
    required this.sections,
    required this.createdAt,
    required this.mockStatus,
    required this.isSaved,
    required this.ownerUserId,
    required this.promptSnapshot,
    this.parameters = const {},
    this.feedback = AIFeedbackChoice.none,
    this.isSafetyRedirect = false,
    this.isFavorite = false,
    this.isReviewed = false,
    this.fromCallable = false,
    this.savedAt,
    this.refinedFromId,
  });

  String get saveStatus => isSaved ? 'saved' : 'unsaved';

  String get attribution => fromCallable
      ? 'Live assistant response. An adult should review it before use.'
      : demoDisclaimer;

  String get preview {
    final flat = content.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (flat.length <= 110) return flat;
    return '${flat.substring(0, 107)}...';
  }

  String get shareText {
    final buffer = StringBuffer()
      ..writeln(title)
      ..writeln()
      ..writeln(content);
    for (final section in sections) {
      buffer
        ..writeln()
        ..writeln(section.heading);
      if (section.body.isNotEmpty) {
        buffer.writeln(section.body);
      }
      for (final bullet in section.bullets) {
        buffer.writeln('• $bullet');
      }
    }
    buffer.writeln();
    if (fromCallable) {
      buffer
        ..writeln('Source: SmartNest assistant')
        ..writeln(attribution);
    } else {
      buffer
        ..writeln('Source: $sourceLabel')
        ..writeln(demoDisclaimer);
    }
    return buffer.toString().trim();
  }

  Map<String, Object?> toIntegrationPayload() {
    return {
      'id': id,
      'requestId': requestId,
      'type': type.name,
      'title': title,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'mockStatus': mockStatus.name,
      'saveStatus': saveStatus,
    };
  }

  bool get hasDisplayContent {
    if (title.trim().isNotEmpty) return true;
    if (content.trim().isNotEmpty) return true;
    return sections.isNotEmpty;
  }

  AIResult copyWith({
    String? title,
    String? content,
    bool? isSaved,
    AIFeedbackChoice? feedback,
    AIMockStatus? mockStatus,
    bool? isFavorite,
    bool? isReviewed,
    DateTime? savedAt,
    bool clearSavedAt = false,
    String? refinedFromId,
  }) {
    return AIResult(
      id: id,
      modelUsed: modelUsed,
      requestId: requestId,
      type: type,
      title: title ?? this.title,
      content: content ?? this.content,
      sections: sections,
      createdAt: createdAt,
      mockStatus: mockStatus ?? this.mockStatus,
      isSaved: isSaved ?? this.isSaved,
      ownerUserId: ownerUserId,
      promptSnapshot: promptSnapshot,
      parameters: parameters,
      feedback: feedback ?? this.feedback,
      isSafetyRedirect: isSafetyRedirect,
      isFavorite: isFavorite ?? this.isFavorite,
      isReviewed: isReviewed ?? this.isReviewed,
      fromCallable: fromCallable,
      savedAt: clearSavedAt ? null : (savedAt ?? this.savedAt),
      refinedFromId: refinedFromId ?? this.refinedFromId,
    );
  }
}
