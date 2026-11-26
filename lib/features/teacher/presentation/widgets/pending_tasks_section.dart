import 'package:flutter/material.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/models/teacher_task_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class PendingTasksSection extends StatelessWidget {
  final List<TeacherTaskModel> tasks;
  final Function(String taskId) onToggleTask;
  final Function(String targetRoute) onNavigateTask;

  const PendingTasksSection({
    super.key,
    required this.tasks,
    required this.onToggleTask,
    required this.onNavigateTask,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: tasks.map((task) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: task.isCompleted ? const Color(0xFFFBFBFB) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: task.isCompleted
                  ? context.palette.border.withValues(alpha: 0.6)
                  : context.palette.border,
              width: 1.1,
            ),
            boxShadow: [
              if (!task.isCompleted)
                const BoxShadow(
                  color: Color(0x06273449),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Circular Checkbox Toggle
                  InkWell(
                    onTap: () => onToggleTask(task.id),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: task.isCompleted ? AppColors.success : Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: task.isCompleted ? AppColors.success : context.palette.textMuted,
                          width: 2,
                        ),
                      ),
                      child: task.isCompleted
                          ? const Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),

                  const SizedBox(width: 14),

                  // Task Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                task.title.tr(context),
                                style: TeacherTextStyles.cardTitle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: task.isCompleted
                                      ? context.palette.textMuted
                                      : context.palette.textPrimary,
                                ).copyWith(
                                  decoration: task.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          task.subtitle.tr(context),
                          style: TeacherTextStyles.caption(
                            fontSize: 12,
                            color: task.isCompleted
                                ? context.palette.textMuted
                                : context.palette.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                task.category.tr(context),
                                style: TeacherTextStyles.caption(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                  color: context.palette.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.alarm_rounded,
                              size: 12,
                              color: task.priority == TaskPriority.high
                                  ? AppColors.error
                                  : context.palette.textMuted,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              'Due ${task.dueTime}',
                              style: TeacherTextStyles.caption(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: task.priority == TaskPriority.high
                                    ? AppColors.error
                                    : context.palette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 10),

                  // Action Button
                  OutlinedButton(
                    onPressed: () => onNavigateTask(task.targetRoute),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: task.isCompleted ? context.palette.border : AppColors.skyBlueDark,
                        width: 1.1,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      task.actionLabel,
                      style: TeacherTextStyles.caption(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: task.isCompleted ? context.palette.textMuted : AppColors.skyBlueDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
