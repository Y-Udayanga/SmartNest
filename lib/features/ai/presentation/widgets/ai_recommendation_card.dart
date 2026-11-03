import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_result.dart';

class AIRecommendationCard extends StatelessWidget {
  final AIResult result;
  final VoidCallback onOpen;
  final VoidCallback onSaveToggle;

  const AIRecommendationCard({
    super.key,
    required this.result,
    required this.onOpen,
    required this.onSaveToggle,
  });

  @override
  Widget build(BuildContext context) {
    final feature = result.type;
    final when = DateFormat('MMM d').format(result.createdAt);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: feature.tint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(feature.icon, color: feature.accent, size: 22),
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
                Text(
                  result.preview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: onOpen,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text('Open result'),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: Key('ai-save-${result.id}'),
            tooltip: result.isSaved ? 'Remove saved result' : 'Save result',
            onPressed: onSaveToggle,
            icon: Icon(
              result.isSaved
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              color: result.isSaved
                  ? AppColors.lavenderDark
                  : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
