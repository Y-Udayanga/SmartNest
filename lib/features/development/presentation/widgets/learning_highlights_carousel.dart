import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/development_models.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Friendly highlights carousel showing creative work, participation,
/// new activities, and teacher-recorded milestones.
class LearningHighlightsCarousel extends StatefulWidget {
  final List<LearningHighlightItem> highlights;
  final ValueChanged<LearningHighlightItem>? onHighlightTap;

  const LearningHighlightsCarousel({
    super.key,
    required this.highlights,
    this.onHighlightTap,
  });

  @override
  State<LearningHighlightsCarousel> createState() =>
      _LearningHighlightsCarouselState();
}

class _LearningHighlightsCarouselState
    extends State<LearningHighlightsCarousel> {
  late final PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.92);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.highlights.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Row(
              children: [
                Icon(
                  Icons.stars_rounded,
                  size: 18,
                  color: SmartNestPalette.active.accentFor(AppColors.peachDark),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Learning Highlights',
                    style: AppTextStyles.sectionHeading(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            // Page Indicator Dots
            Row(
              children: List.generate(
                widget.highlights.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  width: _currentPage == index ? 16 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: _currentPage == index
                        ? AppColors.peachDark
                        : context.palette.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Carousel PageView
        SizedBox(
          height: 210,
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.highlights.length,
            onPageChanged: (page) => setState(() => _currentPage = page),
            itemBuilder: (context, index) {
              final item = widget.highlights[index];
              return _buildHighlightCard(item);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHighlightCard(LearningHighlightItem item) {
    return InkWell(
      key: Key('highlight_item_${item.id}'),
      onTap: widget.onHighlightTap != null
          ? () => widget.onHighlightTap!(item)
          : null,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: SmartNestPalette.active.surfaceColors([
              Colors.white,
              item.accentColor.withValues(alpha: 0.08),
            ]),
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: item.accentColor.withValues(alpha: 0.35),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: item.accentColor.withValues(alpha: 0.1),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top tag & date
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: item.accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(item.emoji, style: const TextStyle(fontSize: 12)),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          item.type.label,
                          style: AppTextStyles.caption(
                            color: SmartNestPalette.active.accentFor(
                              item.accentColor,
                            ),
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  item.dateText,
                  style: AppTextStyles.caption(
                    color: context.palette.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Title & Description
            Text(
              item.title,
              style: AppTextStyles.cardTitle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              item.description,
              style: AppTextStyles.caption(
                color: context.palette.textSecondary,
                fontSize: 12,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),

            // Teacher observation note quote if present
            if (item.teacherComment != null)
              Row(
                children: [
                  Icon(
                    Icons.format_quote_rounded,
                    size: 14,
                    color: context.palette.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      item.teacherComment!,
                      style: AppTextStyles.caption(
                        color: context.palette.textSecondary,

                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
