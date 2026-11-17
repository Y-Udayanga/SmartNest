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

    if (includeOverview && rawContent.isNotEmpty && !rawContent.contains(RegExp(r'(^|\n)#{1,6}\s+'))) {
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
            SelectableText(
              cleanBody,
              style: AppTextStyles.body(
                fontSize: 14,
                height: 1.5,
                color: context.palette.textPrimary,
              ),
            ),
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
