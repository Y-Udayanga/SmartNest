import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/smart_nest_palette.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_result.dart';
import 'live_ai_panel.dart';

class AIResultPresentation extends StatelessWidget {
  final AIResult result;

  const AIResultPresentation({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final blocks = _blocks(result);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _IllustratedHeader(result: result),
        const SizedBox(height: 14),
        for (final block in blocks) ...[
          _SectionCard(block: block),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  List<_Block> _blocks(AIResult result) {
    switch (result.type) {
      case AIFeatureType.assistantChat:
      case AIFeatureType.adminInsights:
        return _named(result, const [], includeOverview: true);
      case AIFeatureType.teacherCopilot:
        return _named(result, const [
          _Wanted('Lesson idea', ['Lesson idea']),
          _Wanted('Materials', ['Materials']),
          _Wanted('Teaching instructions', ['Steps', 'How to play']),
          _Wanted('Learning objectives', [
            'Learning objectives',
            'Learning objective',
          ]),
          _Wanted('Classroom tips', ['Teacher tips', 'Classroom tips']),
          _Wanted('Age group', ['Age group']),
          _Wanted('Duration', ['Duration']),
        ], includeOverview: true);
      case AIFeatureType.activityGeneration:
        return _named(result, const [
          _Wanted('Age group', ['Age group']),
          _Wanted('Duration', ['Duration']),
          _Wanted('Materials', ['Materials', 'What you need']),
          _Wanted('Instructions', ['Steps', 'How to play']),
          _Wanted('Safety guidance', ['Safety guidance', 'Supervision']),
          _Wanted('Learning objective', [
            'Learning objective',
            'Learning objectives',
          ]),
        ], includeOverview: true);
      case AIFeatureType.storyGeneration:
        return _named(result, const [
          _Wanted('Story', ['Story']),
          _Wanted('Theme', ['Theme']),
          _Wanted('Character', ['Character']),
          _Wanted('Reading time', ['Reading time']),
          _Wanted('Moral or learning message', ['Moral', 'Learning theme']),
          _Wanted('Setting', ['Setting']),
        ], includeOverview: false);
      case AIFeatureType.parentCoaching:
        return _named(result, const [
          _Wanted('Guidance topic', ['Shaped for', 'Age group']),
          _Wanted('Practical suggestions', ['Suggestions', 'Try this']),
          _Wanted('Home-learning idea', [
            'Try at Home',
            'Related home-learning idea',
          ]),
          _Wanted('Follow-up with the teacher', ['With the teacher']),
          _Wanted('Limitations', ['Please note']),
        ], includeOverview: true);
    }
  }

  static (String, List<String>) _extractBullets(String text) {
    final lines = text.split('\n');
    final bodyLines = <String>[];
    final bulletLines = <String>[];
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.startsWith('* ') || trimmed.startsWith('- ') || trimmed.startsWith('• ')) {
        bulletLines.add(trimmed.substring(2).trim());
      } else if (trimmed.startsWith(RegExp(r'^\d+\.\s+'))) {
        bulletLines.add(trimmed.replaceFirst(RegExp(r'^\d+\.\s+'), '').trim());
      } else {
        bodyLines.add(line);
      }
    }
    return (bodyLines.join('\n').trim(), bulletLines);
  }

  List<_Block> _named(
    AIResult result,
    List<_Wanted> wanted, {
    required bool includeOverview,
  }) {
    final used = <AIResultSection>{};
    final blocks = <_Block>[];
    final rawContent = result.content.trim();

    if (result.sections.isEmpty && rawContent.isNotEmpty) {
      // Result has no pre-parsed sections, split markdown headers into blocks
      if (rawContent.contains(RegExp(r'(^|\n)#{1,6}\s+'))) {
        final chunks = rawContent.split(RegExp(r'\n(?=#{1,6}\s)'));
        for (final chunk in chunks) {
          final trimmed = chunk.trim();
          if (trimmed.isEmpty) continue;
          final lines = trimmed.split('\n');
          final firstLine = lines.first.trim();
          if (firstLine.startsWith('#')) {
            final heading = firstLine.replaceFirst(RegExp(r'^#+\s*'), '').trim();
            final rest = lines.skip(1).join('\n').trim();
            final (bodyText, bulletList) = _extractBullets(rest);
            blocks.add(_Block(LiveAiResponse.stripAiMarks(heading), bodyText, bulletList));
          } else {
            final (bodyText, bulletList) = _extractBullets(trimmed);
            blocks.add(_Block('Overview', bodyText, bulletList));
          }
        }
      } else {
        final (bodyText, bulletList) = _extractBullets(rawContent);
        blocks.add(_Block('Overview', bodyText, bulletList));
      }
      return blocks;
    }

    if (includeOverview &&
        rawContent.isNotEmpty &&
        !rawContent.contains(RegExp(r'(^|\n)#{1,6}\s+'))) {
      final record = _jsonRecord(rawContent);
      if (record != null) {
        blocks.add(_Block('Overview', rawContent, const []));
        return blocks;
      }
      final (bodyText, bulletList) = _extractBullets(rawContent);
      blocks.add(_Block('Overview', bodyText, bulletList));
    }

    for (final item in wanted) {
      final section = _find(result, item.headings);
      if (section == null) continue;
      used.add(section);
      final (bodyText, bulletList) = _extractBullets(section.body);
      final combinedBullets = [...section.bullets, ...bulletList];
      blocks.add(_Block(item.label, bodyText, combinedBullets));
    }
    for (final section in result.sections) {
      if (used.contains(section)) continue;
      if (section.body.isEmpty && section.bullets.isEmpty) continue;
      final (bodyText, bulletList) = _extractBullets(section.body);
      final combinedBullets = [...section.bullets, ...bulletList];
      blocks.add(_Block(section.heading, bodyText, combinedBullets));
    }
    if (blocks.isEmpty && rawContent.isNotEmpty) {
      final (bodyText, bulletList) = _extractBullets(rawContent);
      blocks.add(_Block('Overview', bodyText, bulletList));
    }
    return blocks;
  }

  static Map<String, dynamic>? _jsonRecord(String raw) {
    final trimmed = raw.trim();
    if (!trimmed.startsWith('{') || !trimmed.endsWith('}')) return null;
    try {
      final value = jsonDecode(trimmed);
      if (value is! Map) return null;
      return value.map((key, item) => MapEntry(key.toString(), item));
    } catch (_) {
      return null;
    }
  }

  AIResultSection? _find(AIResult result, List<String> headings) {
    for (final heading in headings) {
      for (final section in result.sections) {
        if (section.heading == heading) return section;
      }
    }
    return null;
  }
}

class _Wanted {
  final String label;
  final List<String> headings;

  const _Wanted(this.label, this.headings);
}

class _Block {
  final String title;
  final String body;
  final List<String> bullets;

  const _Block(this.title, this.body, this.bullets);
}

class _IllustratedHeader extends StatelessWidget {
  final AIResult result;

  const _IllustratedHeader({required this.result});

  @override
  Widget build(BuildContext context) {
    final emoji = switch (result.type) {
      AIFeatureType.assistantChat => '💬',
      AIFeatureType.adminInsights => '✨',
      AIFeatureType.teacherCopilot => '🍎',
      AIFeatureType.activityGeneration => '🎨',
      AIFeatureType.storyGeneration => '📖',
      AIFeatureType.parentCoaching => '💛',
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.isDark ? context.palette.card : result.type.tint,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: context.palette.isDark
              ? context.palette.border
              : result.type.accent.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.palette.isDark
                  ? context.palette.card
                  : result.type.pastel,
              shape: BoxShape.circle,
              border: context.palette.isDark
                  ? Border.all(color: context.palette.border)
                  : null,
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 30)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.type.title,
                  style: AppTextStyles.caption(
                    color: context.palette.isDark
                        ? AppColors.skyBlueLight
                        : result.type.accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  LiveAiResponse.stripAiMarks(result.title),
                  style: AppTextStyles.cardTitle(
                    fontSize: 18,
                    color: context.palette.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final _Block block;

  const _SectionCard({required this.block});

  @override
  Widget build(BuildContext context) {
    final cleanTitle = LiveAiResponse.stripAiMarks(block.title);
    final cleanBody = LiveAiResponse.stripAiMarks(block.body);
    final bullets = block.bullets
        .map(LiveAiResponse.stripAiMarks)
        .where((b) => b.isNotEmpty)
        .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (cleanTitle.isNotEmpty)
            Text(
              cleanTitle,
              style: AppTextStyles.cardTitle(
                fontSize: 15.5,
                color: context.palette.textPrimary,
              ),
            ),
          if (cleanBody.isNotEmpty) ...[
            if (cleanTitle.isNotEmpty) const SizedBox(height: 8),
            _OverviewBody(text: cleanBody),
          ],
          if (bullets.isNotEmpty) ...[
            if (cleanBody.isNotEmpty || cleanTitle.isNotEmpty)
              const SizedBox(height: 10),
            for (final bullet in bullets)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 6, right: 10),
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.skyBlueDark,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: SelectableText(
                        bullet,
                        style: AppTextStyles.body(
                          fontSize: 14,
                          height: 1.45,
                          color: context.palette.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _OverviewBody extends StatelessWidget {
  final String text;

  const _OverviewBody({required this.text});

  @override
  Widget build(BuildContext context) {
    final record = AIResultPresentation._jsonRecord(text);
    if (record == null) {
      return SelectableText(
        text,
        style: AppTextStyles.body(
          fontSize: 14,
          height: 1.5,
          color: context.palette.textPrimary,
        ),
      );
    }
    return _StructuredRecord(record: record);
  }
}

class _StructuredRecord extends StatelessWidget {
  final Map<String, dynamic> record;

  const _StructuredRecord({required this.record});

  static const _order = [
    'ageRange',
    'durationMinutes',
    'location',
    'readingMinutes',
    'length',
    'theme',
    'character',
    'setting',
    'objectives',
    'materials',
    'steps',
    'objective',
    'text',
    'learning',
    'adaptation',
    'supervision',
    'safety',
  ];

  static const _chips = {
    'ageRange',
    'durationMinutes',
    'location',
    'readingMinutes',
    'length',
    'theme',
    'character',
    'setting',
  };

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[];
    final groups = <Widget>[];
    final seen = <String>{'title'};
    for (final key in _order) {
      if (!record.containsKey(key)) continue;
      seen.add(key);
      _place(context, key, record[key], chips, groups);
    }
    for (final entry in record.entries) {
      if (seen.contains(entry.key)) continue;
      _place(context, entry.key, entry.value, chips, groups);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (chips.isNotEmpty)
          Wrap(spacing: 8, runSpacing: 8, children: chips),
        for (var i = 0; i < groups.length; i++) ...[
          if (i > 0 || chips.isNotEmpty) const SizedBox(height: 14),
          groups[i],
        ],
      ],
    );
  }

  void _place(
    BuildContext context,
    String key,
    Object? value,
    List<Widget> chips,
    List<Widget> groups,
  ) {
    final text = _plain(key, value);
    final items = _items(value);
    if (text == null && items.isEmpty) return;
    if (_chips.contains(key) && text != null) {
      chips.add(_FactChip(label: _label(key), value: text));
      return;
    }
    final note = key == 'safety' || key == 'supervision';
    groups.add(
      _RecordGroup(
        label: _label(key),
        body: text,
        items: items,
        numbered: key == 'steps',
        emphasized: note,
      ),
    );
  }

  static String? _plain(String key, Object? value) {
    if (value is List || value is Map) return null;
    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) return null;
    if (key == 'durationMinutes' || key == 'readingMinutes') {
      return '$raw minutes';
    }
    return raw;
  }

  static List<String> _items(Object? value) {
    if (value is! List) return const [];
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  static String _label(String key) {
    return switch (key) {
      'ageRange' => 'Age group',
      'durationMinutes' => 'Duration',
      'objectives' => 'Learning objectives',
      'materials' => 'Materials',
      'steps' => 'Steps',
      'adaptation' => 'Adaptation',
      'safety' => 'Safety',
      'supervision' => 'Supervision',
      'objective' => 'Learning objective',
      'location' => 'Where',
      'readingMinutes' => 'Reading time',
      'learning' => 'Learning message',
      'text' => 'Story',
      _ => _words(key),
    };
  }

  static String _words(String key) {
    final spaced = key.replaceAllMapped(
      RegExp(r'([A-Z])'),
      (match) => ' ${match.group(1)}',
    );
    if (spaced.isEmpty) return key;
    return '${spaced[0].toUpperCase()}${spaced.substring(1)}';
  }
}

class _FactChip extends StatelessWidget {
  final String label;
  final String value;

  const _FactChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: context.palette.skyTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$label · $value',
        style: AppTextStyles.caption(
          color: context.palette.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _RecordGroup extends StatelessWidget {
  final String label;
  final String? body;
  final List<String> items;
  final bool numbered;
  final bool emphasized;

  const _RecordGroup({
    required this.label,
    required this.body,
    required this.items,
    required this.numbered,
    required this.emphasized,
  });

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.cardTitle(
            fontSize: 13.5,
            color: context.palette.textPrimary,
          ),
        ),
        if (body != null) ...[
          const SizedBox(height: 4),
          SelectableText(
            body!,
            style: AppTextStyles.body(
              fontSize: 14,
              height: 1.45,
              color: context.palette.textPrimary,
            ),
          ),
        ],
        if (items.isNotEmpty) const SizedBox(height: 6),
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: numbered ? 22 : 16,
                  child: numbered
                      ? Text(
                          '${i + 1}.',
                          style: AppTextStyles.body(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.skyBlueDark,
                          ),
                        )
                      : Container(
                          margin: const EdgeInsets.only(top: 7),
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: AppColors.skyBlueDark,
                            shape: BoxShape.circle,
                          ),
                        ),
                ),
                Expanded(
                  child: SelectableText(
                    items[i],
                    style: AppTextStyles.body(
                      fontSize: 14,
                      height: 1.4,
                      color: context.palette.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
    if (!emphasized) return content;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.palette.peachTint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: content,
    );
  }
}
