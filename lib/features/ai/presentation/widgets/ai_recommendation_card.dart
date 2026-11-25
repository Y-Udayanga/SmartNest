import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_result.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class AIRecommendationCard extends StatelessWidget {
  final AIResult result;
  final VoidCallback onOpen;
  final VoidCallback onSaveToggle;
  final VoidCallback? onFavorite;

  const AIRecommendationCard({
    super.key,
    required this.result,
    required this.onOpen,
    required this.onSaveToggle,
    this.onFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final feature = result.type;
    final when = DateFormat('MMM d').format(result.createdAt);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.palette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: context.palette.surfaceFor(feature.tint),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              feature.icon,
              color: context.palette.accentFor(feature.accent),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.title,
                  style: AppTextStyles.cardTitle(fontSize: 15.5),
                ),
                const SizedBox(height: 2),
                Text(
                  '${feature.shortLabel} • $when',
                  style: AppTextStyles.caption(fontSize: 12),
                ),
                const SizedBox(height: 4),
                if (result.isSaved)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      'Saved',
                      style: AppTextStyles.caption(
                        color: context.palette.lavender,
                      ),
                    ),
                  ),
                Text(
                  result.preview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body(
                    fontSize: 13.5,
                    color: context.palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    key: Key('results-open-${result.id}'),
                    onPressed: onOpen,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: Text('Open'.tr()),
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                key: Key('ai-save-${result.id}'),
                tooltip: result.isSaved ? 'Remove from Saved' : 'Save',
                onPressed: onSaveToggle,
                icon: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  child: Icon(
                    result.isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    key: ValueKey(result.isSaved),
                    color: result.isSaved
                        ? context.palette.lavender
                        : context.palette.textMuted,
                  ),
                ),
              ),
              if (onFavorite != null)
                IconButton(
                  key: Key('ai-favorite-${result.id}'),
                  tooltip: result.isFavorite
                      ? 'Remove favorite'
                      : 'Mark favorite',
                  onPressed: onFavorite,
                  icon: Icon(
                    result.isFavorite
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: result.isFavorite
                        ? context.palette.yellow
                        : context.palette.textMuted,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
