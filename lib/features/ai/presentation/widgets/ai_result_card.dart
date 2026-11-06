import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_result.dart';

class AIResultCard extends StatelessWidget {
  final AIResult result;
  final VoidCallback? onOpen;
  final bool expanded;

  const AIResultCard({
    super.key,
    required this.result,
    this.onOpen,
    this.expanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final feature = result.type;
    final when = DateFormat('MMM d, h:mm a').format(result.createdAt);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onOpen,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: feature.pastel),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(feature.icon, color: feature.accent, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      feature.shortLabel,
                      style: AppTextStyles.caption(color: feature.accent),
                    ),
                  ),
                  const AiBadge(label: 'Demo'),
                ],
              ),
              const SizedBox(height: 8),
              Text(result.title, style: AppTextStyles.cardTitle(fontSize: 17)),
              const SizedBox(height: 6),
              Text(
                expanded ? result.content : result.preview,
                style: AppTextStyles.body(fontSize: 14, height: 1.4),
              ),
              if (expanded)
                for (final section in result.sections) ...[
                  const SizedBox(height: 12),
                  Text(
                    section.heading,
                    style: AppTextStyles.bodyMedium(fontSize: 14.5),
                  ),
                  if (section.body.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(section.body, style: AppTextStyles.body(fontSize: 14)),
                  ],
                  for (final bullet in section.bullets)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '• $bullet',
                        style: AppTextStyles.body(fontSize: 14),
                      ),
                    ),
                ],
              const SizedBox(height: 10),
              Text(when, style: AppTextStyles.caption(fontSize: 12)),
              const SizedBox(height: 6),
              Text(
                AIResult.demoDisclaimer,
                style: AppTextStyles.caption(
                  fontSize: 12,
                  color: AppColors.lavenderDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
