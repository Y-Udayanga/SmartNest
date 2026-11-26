import '../../data/models/ai_result.dart';

/// Readable chat text for a live result.
///
/// Structured lesson and guidance payloads stay in the result card. The bubble
/// shows the title and short sections instead of raw JSON.
String aiChatReplyText(AIResult result) {
  final content = result.content.trim();
  final structured = content.startsWith('{') || content.startsWith('[');
  if (!structured && content.isNotEmpty) return content;

  final lines = <String>[result.title.trim()];
  for (final section in result.sections.take(4)) {
    final body = section.body.trim().isNotEmpty
        ? section.body.trim()
        : section.bullets.join('\n').trim();
    if (body.isEmpty) continue;
    lines.add('${section.heading}\n$body');
  }
  final text = lines.where((line) => line.isNotEmpty).join('\n\n');
  return text.isEmpty ? result.title : text;
}
