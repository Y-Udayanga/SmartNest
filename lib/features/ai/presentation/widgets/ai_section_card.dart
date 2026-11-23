import 'package:flutter/material.dart';

import '../../../../core/theme/smart_nest_palette.dart';

/// Groups related AI controls without imposing a fixed content height.
class AISectionCard extends StatelessWidget {
  const AISectionCard({super.key, required this.child, this.accent});

  final Widget child;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: accent == null
            ? palette.card
            : Color.alphaBlend(accent!.withValues(alpha: 0.08), palette.card),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.border),
      ),
      child: child,
    );
  }
}
