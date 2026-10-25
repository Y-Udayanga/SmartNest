import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../core/widgets/ai_badge.dart';

class AiTeachingInsightCard extends StatefulWidget {
  final String insightText;
  final VoidCallback onApplyToLessonPlan;
  final ValueChanged<String> onSuggestionRotated;

  const AiTeachingInsightCard({
    super.key,
    required this.insightText,
    required this.onApplyToLessonPlan,
    required this.onSuggestionRotated,
  });

  @override
  State<AiTeachingInsightCard> createState() => _AiTeachingInsightCardState();
}

class _AiTeachingInsightCardState extends State<AiTeachingInsightCard> {
  final List<String> _demoSuggestions = [
    'Your class has enjoyed creative activities this week. Consider including a group art activity in your next lesson to encourage teamwork and color discovery.',
    'Morning phonics engagement was highest during the wooden letter trace game. Introducing 2-letter tactile blends could further support early readers.',
    'Outdoor balance beam activity showed 95% confident completion. Adding gentle hopscotch stepping will reinforce gross motor equilibrium.',
  ];

  int _currentIndex = 0;

  void _rotateSuggestion() {
    setState(() {
      _currentIndex = (_currentIndex + 1) % _demoSuggestions.length;
      widget.onSuggestionRotated(_demoSuggestions[_currentIndex]);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFF7F2FF), // Soft lavender
            Color(0xFFEFF7FF), // Soft sky blue
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.lavenderDark.withValues(alpha: 0.25),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C6B48B8),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with AI Badge & Action
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const AiBadge(
                label: 'SmartNest AI Teaching Insight',
                showSparkle: true,
              ),
              InkWell(
                onTap: _rotateSuggestion,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.refresh_rounded,
                        size: 14,
                        color: AppColors.lavenderDark,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Refresh',
                        style: TeacherTextStyles.caption(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.lavenderDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Suggestion content
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 2),
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lightbulb_outline_rounded,
                  color: Color(0xFF8B5CF6),
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.insightText,
                  style: TeacherTextStyles.bodyText(
                    fontSize: 13.5,
                    height: 1.45,
                    color: AppColors.primaryText,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Bottom Bar: Demonstration Notice & Apply Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '⚡ Demonstration suggestion based on simulated classroom trends.',
                  style: TeacherTextStyles.caption(
                    fontSize: 10.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: widget.onApplyToLessonPlan,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.lavenderDark,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add_task_rounded, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      'Apply to Plan',
                      style: TeacherTextStyles.button(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
