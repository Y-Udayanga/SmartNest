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

  const AIResult({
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
  });

  String get saveStatus => isSaved ? 'saved' : 'unsaved';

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
    buffer
      ..writeln()
      ..writeln('Source: $sourceLabel')
      ..writeln(demoDisclaimer);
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

  AIResult copyWith({
    String? title,
    String? content,
    bool? isSaved,
    AIFeedbackChoice? feedback,
    AIMockStatus? mockStatus,
  }) {
    return AIResult(
      id: id,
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
    );
  }
}
