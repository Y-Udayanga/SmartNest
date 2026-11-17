import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/models/ai_insight_model.dart';
import '../../data/models/ai_result.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class AIParentAnswerCard extends StatelessWidget {
  final AIResult result;
  final List<HomeActivitySuggestion> activities;
  final VoidCallback onTellMore;
  final VoidCallback onSuggestActivity;
  final VoidCallback onSimpler;
  final VoidCallback onAnother;
  final VoidCallback onSave;
  final VoidCallback onViewSaved;
  final VoidCallback onCopy;
  final ValueChanged<HomeActivitySuggestion> onViewActivity;
  final bool busy;

  const AIParentAnswerCard({
    super.key,
    required this.result,
    required this.activities,
    required this.onTellMore,
    required this.onSuggestActivity,
    required this.onSimpler,
    required this.onAnother,
    required this.onSave,
    required this.onViewSaved,
    required this.onCopy,
    required this.onViewActivity,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final suggestions = _section('Suggestions');
    final tryAtHome = _section('Try at Home');
    final withTeacher = _section('With the teacher');
    final note = _section('Please note');

    return Card(
      color: context.palette.background,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.lavender),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(result.title, style: AppTextStyles.cardTitle(fontSize: 18)),
            const SizedBox(height: 8),
            Text(
              result.attribution,
              style: AppTextStyles.caption(color: context.palette.textMuted),
            ),
            if (suggestions != null && suggestions.bullets.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text('Suggestions', style: AppTextStyles.cardTitle(fontSize: 15)),
              const SizedBox(height: 6),
              for (final item in suggestions.bullets)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '• $item',
                    style: AppTextStyles.body(fontSize: 14),
                  ),
                ),
            ],
            if (tryAtHome != null && tryAtHome.body.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Try at Home', style: AppTextStyles.cardTitle(fontSize: 15)),
              const SizedBox(height: 6),
              Text(
                '“${tryAtHome.body}”',
                style: AppTextStyles.body(fontSize: 14, height: 1.4),
              ),
            ],
            if (withTeacher != null && withTeacher.bullets.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'With the teacher',
                style: AppTextStyles.cardTitle(fontSize: 15),
              ),
              const SizedBox(height: 6),
              for (final item in withTeacher.bullets)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '• $item',
                    style: AppTextStyles.body(fontSize: 14),
                  ),
                ),
            ],
            if (note != null && note.body.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(note.body, style: AppTextStyles.caption()),
            ],
            if (!result.isSafetyRedirect && activities.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Recommended home activities',
                style: AppTextStyles.cardTitle(fontSize: 15),
              ),
              const SizedBox(height: 8),
              for (final activity in activities) ...[
                _ActivityTile(
                  activity: activity,
                  onView: () => onViewActivity(activity),
                ),
                const SizedBox(height: 8),
              ],
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FollowUp(
                  key: Key('coach-more-${result.id}'),
                  label: 'Tell me more',
                  onPressed: busy ? null : onTellMore,
                ),
                _FollowUp(
                  key: Key('coach-activity-${result.id}'),
                  label: 'Suggest an activity',
                  onPressed: busy ? null : onSuggestActivity,
                ),
                _FollowUp(
                  key: Key('coach-simpler-${result.id}'),
                  label: 'Make it simpler',
                  onPressed: busy ? null : onSimpler,
                ),
                _FollowUp(
                  key: Key('coach-another-${result.id}'),
                  label: 'Give another example',
                  onPressed: busy ? null : onAnother,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  key: Key('coach-save-${result.id}'),
                  onPressed: onSave,
                  child: Text(result.isSaved ? 'Remove saved advice' : 'Save'),
                ),
                OutlinedButton(
                  key: Key('coach-saved-${result.id}'),
                  onPressed: onViewSaved,
                  child: const Text('View saved advice'),
                ),
                OutlinedButton(
                  key: Key('coach-copy-${result.id}'),
                  onPressed: onCopy,
                  child: const Text('Copy'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  AIResultSection? _section(String heading) {
    for (final section in result.sections) {
      if (section.heading == heading) return section;
    }
    return null;
  }
}

class _FollowUp extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const _FollowUp({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ActionChip(label: Text(label), onPressed: onPressed);
  }
}

class _ActivityTile extends StatelessWidget {
  final HomeActivitySuggestion activity;
  final VoidCallback onView;

  const _ActivityTile({required this.activity, required this.onView});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(activity.title, style: AppTextStyles.cardTitle(fontSize: 15)),
          const SizedBox(height: 4),
          Text(
            '${activity.ageRange} · ${activity.duration}',
            style: AppTextStyles.caption(),
          ),
          const SizedBox(height: 4),
          Text(
            'Materials: ${activity.materials.join(', ')}',
            style: AppTextStyles.body(fontSize: 13, height: 1.35),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: Key('coach-view-${activity.id}'),
              onPressed: onView,
              child: const Text('View Activity'),
            ),
          ),
        ],
      ),
    );
  }
}
