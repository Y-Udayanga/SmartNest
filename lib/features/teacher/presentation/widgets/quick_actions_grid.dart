import 'package:flutter/material.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class QuickActionItem {
  final String title;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  const QuickActionItem({
    required this.title,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });
}

class QuickActionsGrid extends StatelessWidget {
  final VoidCallback onMarkAttendance;
  final VoidCallback onViewStudents;
  final VoidCallback onAddDailyActivity;
  final VoidCallback onAddObservation;
  final VoidCallback onManageLessonPlans;
  final VoidCallback onClassroomActivities;
  final VoidCallback onViewMonthlyReport;
  final VoidCallback? onMessages;
  final bool showMessages;

  const QuickActionsGrid({
    super.key,
    required this.onMarkAttendance,
    required this.onViewStudents,
    required this.onAddDailyActivity,
    required this.onAddObservation,
    required this.onManageLessonPlans,
    required this.onClassroomActivities,
    required this.onViewMonthlyReport,
    this.onMessages,
    this.showMessages = true,
  });

  @override
  Widget build(BuildContext context) {
    final actions = [
      QuickActionItem(
        title: 'Mark\nAttendance',
        icon: Icons.how_to_reg_rounded,
        color: AppColors.mintGreenDark,
        bgColor: context.palette.mintTint,
        onTap: onMarkAttendance,
      ),
      QuickActionItem(
        title: 'View\nStudents',
        icon: Icons.people_alt_rounded,
        color: AppColors.skyBlueDark,
        bgColor: context.palette.skyTint,
        onTap: onViewStudents,
      ),
      QuickActionItem(
        title: 'Add Daily\nActivity',
        icon: Icons.add_task_rounded,
        color: AppColors.peachDark,
        bgColor: context.palette.peachTint,
        onTap: onAddDailyActivity,
      ),
      QuickActionItem(
        title: 'Child\nObservation',
        icon: Icons.rate_review_rounded,
        color: AppColors.lavenderDark,
        bgColor: context.palette.lavenderTint,
        onTap: onAddObservation,
      ),
      QuickActionItem(
        title: 'Lesson\nPlans',
        icon: Icons.menu_book_rounded,
        color: AppColors.yellowDark,
        bgColor: context.palette.yellowTint,
        onTap: onManageLessonPlans,
      ),
      QuickActionItem(
        title: 'Classroom\nActivities',
        icon: Icons.local_activity_rounded,
        color: const Color(0xFF00897B),
        bgColor: const Color(0xFFE0F2F1),
        onTap: onClassroomActivities,
      ),
      QuickActionItem(
        title: 'Monthly\nReport',
        icon: Icons.analytics_rounded,
        color: const Color(0xFF3949AB),
        bgColor: const Color(0xFFE8EAF6),
        onTap: onViewMonthlyReport,
      ),
      if (showMessages) QuickActionItem(
        title: 'Parent\nMessages',
        icon: Icons.forum_rounded,
        color: AppColors.skyBlueDark,
        bgColor: context.palette.skyTint,
        onTap: onMessages ?? () {},
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        // Calculate item width based on 4 columns
        final isWide = constraints.maxWidth > 420;
        final columns = isWide ? 4 : 3;
        final spacing = 10.0;
        final totalSpacing = spacing * (columns - 1);
        final itemWidth = (constraints.maxWidth - totalSpacing) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: actions.map((act) {
            return SizedBox(
              width: itemWidth,
              child: _QuickActionTile(action: act),
            );
          }).toList(),
        );
      },
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final QuickActionItem action;

  const _QuickActionTile({required this.action});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: context.palette.border,
          width: 1.1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08273449),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: action.onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: action.bgColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    action.icon,
                    color: action.color,
                    size: 22,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  action.title.tr(context),
                  style: TeacherTextStyles.caption(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: context.palette.textPrimary,
                    height: 1.2,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
