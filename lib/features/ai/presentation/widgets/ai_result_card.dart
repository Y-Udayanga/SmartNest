import 'package:flutter/material.dart';

import '../../data/models/ai_result.dart';
import 'live_ai_panel.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class AIResultCard extends StatelessWidget {
  const AIResultCard({
    super.key,
    required this.result,
    this.onOpen,
    this.expanded = false,
  });
  final AIResult result;
  final VoidCallback? onOpen;
  final bool expanded;
  @override
  Widget build(BuildContext context) => Material(
    color: context.palette.card,
    borderRadius: BorderRadius.circular(24),
    child: InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE0E7EF)),
        ),
        child: LiveAiResponse(result: result, compact: !expanded),
      ),
    ),
  );
}
