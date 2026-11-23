import 'package:flutter/material.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/ai_feature_type.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class AIFeatureCard extends StatefulWidget {
  final AIFeatureType feature;
  final VoidCallback onTap;
  final int index;

  const AIFeatureCard({
    super.key,
    required this.feature,
    required this.onTap,
    this.index = 0,
  });

  @override
  State<AIFeatureCard> createState() => _AIFeatureCardState();
}

class _AIFeatureCardState extends State<AIFeatureCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final feature = widget.feature;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduce ? 1 : 0, end: 1),
      duration: reduce
          ? Duration.zero
          : Duration(milliseconds: 280 + widget.index * 60),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 12),
            child: child,
          ),
        );
      },
      child: AnimatedScale(
        scale: _pressed && !reduce ? 0.98 : 1,
        duration: reduce ? Duration.zero : const Duration(milliseconds: 120),
        child: Material(
          color: context.palette.card,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: widget.onTap,
            onHighlightChanged: (pressed) => setState(() => _pressed = pressed),
            child: Container(
              constraints: const BoxConstraints(minHeight: 108),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: context.palette.border, width: 1.2),
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: context.palette.surfaceFor(feature.tint),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          feature.icon,
                          color: context.palette.accentFor(feature.accent),
                          size: 28,
                        ),
                        Positioned(
                          right: 4,
                          top: 4,
                          child: Icon(
                            feature.secondaryIcon,
                            size: 14,
                            color: context.palette.lavender,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          feature.title,
                          style: AppTextStyles.cardTitle(fontSize: 16.5),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          feature.description,
                          style: AppTextStyles.body(
                            fontSize: 13.5,
                            color: context.palette.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, color: feature.accent),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
