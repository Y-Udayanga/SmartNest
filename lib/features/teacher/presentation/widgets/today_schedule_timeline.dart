import 'package:flutter/material.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/models/classroom_schedule_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class TodayScheduleTimeline extends StatelessWidget {
  final List<ClassroomScheduleModel> scheduleItems;
  final Function(ClassroomScheduleModel)? onItemTap;

  const TodayScheduleTimeline({
    super.key,
    required this.scheduleItems,
    this.onItemTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(scheduleItems.length, (index) {
        final item = scheduleItems[index];
        final isLast = index == scheduleItems.length - 1;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Timeline Column (Dot + Connecting line)
              SizedBox(
                width: 36,
                child: Column(
                  children: [
                    _buildStatusDot(item.status),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: _getLineColor(item.status),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Content Card
              Expanded(
                child: Container(
                  margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
                  decoration: BoxDecoration(
                    color: SmartNestPalette.active.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: item.status == ScheduleStatus.inProgress
                          ? AppColors.skyBlueDark.withValues(alpha: 0.5)
                          : SmartNestPalette.active.border,
                      width: item.status == ScheduleStatus.inProgress ? 1.5 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: item.status == ScheduleStatus.inProgress
                            ? AppColors.skyBlueDark.withValues(alpha: 0.08)
                            : const Color(0x06273449),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => onItemTap?.call(item),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header: Time & Status Pill
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                     Icon(
                                      Icons.schedule_rounded,
                                      size: 14,
                                      color: SmartNestPalette.active.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      item.timeRange,
                                      style: TeacherTextStyles.statistics(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: SmartNestPalette.active.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                _buildStatusBadge(item.status),
                              ],
                            ),

                            const SizedBox(height: 8),

                            // Title & Emoji
                            Row(
                              children: [
                                Text(
                                  item.illustrationEmoji,
                                  style: const TextStyle(fontSize: 18),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    item.title.tr(context),
                                    style: TeacherTextStyles.cardTitle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 4),

                            // Description
                            Text(
                              item.description.tr(context),
                              style: TeacherTextStyles.caption(
                                fontSize: 12,
                                color: SmartNestPalette.active.textSecondary,
                                height: 1.35,
                              ),
                            ),

                            const SizedBox(height: 8),

                            // Footer: Category & Location
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: item.categoryColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    item.category.tr(context),
                                    style: TeacherTextStyles.caption(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: item.categoryColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.place_outlined,
                                  size: 12,
                                  color: SmartNestPalette.active.textMuted,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  item.location,
                                  style: TeacherTextStyles.caption(
                                    fontSize: 11,
                                    color: SmartNestPalette.active.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildStatusDot(ScheduleStatus status) {
    switch (status) {
      case ScheduleStatus.completed:
        return Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: Color(0xFFE8F5E9),
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: Icon(
              Icons.check_rounded,
              size: 14,
              color: AppColors.success,
            ),
          ),
        );
      case ScheduleStatus.inProgress:
        return Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: SmartNestPalette.active.skyTint,
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.skyBlueDark,
              width: 2,
            ),
          ),
          child: Center(
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.skyBlueDark,
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
      case ScheduleStatus.upcoming:
        return Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: SmartNestPalette.active.card,
            shape: BoxShape.circle,
            border: Border.all(
              color: SmartNestPalette.active.border,
              width: 2,
            ),
          ),
          child: Center(
            child: Container(
              width: 6,
              height: 6,
              decoration:  BoxDecoration(
                color: SmartNestPalette.active.textMuted,
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
    }
  }

  Color _getLineColor(ScheduleStatus status) {
    switch (status) {
      case ScheduleStatus.completed:
        return AppColors.success.withValues(alpha: 0.35);
      case ScheduleStatus.inProgress:
        return AppColors.skyBlueDark.withValues(alpha: 0.35);
      case ScheduleStatus.upcoming:
        return SmartNestPalette.active.border;
    }
  }

  Widget _buildStatusBadge(ScheduleStatus status) {
    Color bg;
    Color text;
    String label;
    IconData? icon;

    switch (status) {
      case ScheduleStatus.completed:
        bg = const Color(0xFFE8F5E9);
        text = const Color(0xFF2E7D32);
        label = 'Completed';
        icon = Icons.check_circle_rounded;
        break;
      case ScheduleStatus.inProgress:
        bg = SmartNestPalette.active.skyTint;
        text = AppColors.skyBlueDark;
        label = 'In Progress';
        icon = Icons.radio_button_checked_rounded;
        break;
      case ScheduleStatus.upcoming:
        bg = const Color(0xFFF1F5F9);
        text = const Color(0xFF64748B);
        label = 'Upcoming';
        icon = Icons.schedule_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: text),
          const SizedBox(width: 4),
          Text(
            label.tr(),
            style: TeacherTextStyles.caption(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: text,
            ),
          ),
        ],
      ),
    );
  }
}
