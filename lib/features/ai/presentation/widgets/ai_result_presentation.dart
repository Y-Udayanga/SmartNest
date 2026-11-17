import 'package:flutter/material.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_result.dart';
import '../../../../core/theme/smart_nest_palette.dart';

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

  List<_Block> _named(
    AIResult result,
    List<_Wanted> wanted, {
    required bool includeOverview,
  }) {
    final used = <AIResultSection>{};
    final blocks = <_Block>[];
    if (includeOverview && result.content.trim().isNotEmpty) {
      blocks.add(_Block('Overview', result.content, const []));
    }
    for (final item in wanted) {
      final section = _find(result, item.headings);
      if (section == null) continue;
      used.add(section);
      blocks.add(_Block(item.label, section.body, section.bullets));
    }
    for (final section in result.sections) {
      if (used.contains(section)) continue;
      if (section.body.isEmpty && section.bullets.isEmpty) continue;
      blocks.add(_Block(section.heading, section.body, section.bullets));
    }
    if (blocks.isEmpty && result.content.trim().isNotEmpty) {
      blocks.add(_Block('Overview', result.content, const []));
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
        color: result.type.tint,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: result.type.pastel,
              shape: BoxShape.circle,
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
                  style: AppTextStyles.caption(color: result.type.accent),
                ),
                const SizedBox(height: 4),
                Text(
                  result.title,
                  style: AppTextStyles.cardTitle(fontSize: 18),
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(block.title, style: AppTextStyles.cardTitle(fontSize: 15)),
          if (block.body.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              block.body,
              style: AppTextStyles.body(fontSize: 14.5, height: 1.4),
            ),
          ],
          for (final bullet in block.bullets)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '• $bullet',
                style: AppTextStyles.body(fontSize: 14.5),
              ),
            ),
        ],
      ),
    );
  }
}
