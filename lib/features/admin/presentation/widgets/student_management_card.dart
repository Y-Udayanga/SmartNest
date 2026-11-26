import 'package:flutter/material.dart';
import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/admin_models.dart';
import 'status_chip.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class StudentManagementCard extends StatelessWidget {
  final AdminStudentModel student;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onToggleStatus;
  final VoidCallback? onManageFees;
  final bool archiveOnly;

  const StudentManagementCard({
    super.key,
    required this.student,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onToggleStatus,
    this.onManageFees,
    this.archiveOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    StatusChipType chipType;
    switch (student.status) {
      case StudentEnrollmentStatus.active:
        chipType = StatusChipType.active;
        break;
      case StudentEnrollmentStatus.pending:
        chipType = StatusChipType.pending;
        break;
      case StudentEnrollmentStatus.inactive:
        chipType = StatusChipType.inactive;
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.palette.border),
        boxShadow:  [
          BoxShadow(
            color: context.palette.shadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: context.palette.peachTint,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.accentPeach.withValues(alpha: 0.5),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        student.avatarEmoji,
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: context.palette.skyTint,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  student.studentDisplayId,
                                  style: AdminTextStyles.badge(
                                    color: AppColors.skyBlueDark,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              StatusChip(
                                label: student.status.label,
                                type: chipType,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            student.fullName,
                            style: AdminTextStyles.cardTitle(fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${student.age} yrs • ${student.gender} • Born ${student.formattedDOB}',
                            style: AdminTextStyles.caption(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon:  Icon(Icons.more_vert, color: context.palette.textSecondary, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      onSelected: (val) {
                        if (val == 'view') onTap?.call();
                        if (val == 'edit') onEdit?.call();
                        if (val == 'fees') onManageFees?.call();
                        if (val == 'toggle') onToggleStatus?.call();
                        if (val == 'delete') onDelete?.call();
                      },
                      itemBuilder: (ctx) => [
                        const PopupMenuItem(
                          value: 'view',
                          child: Row(
                            children: [
                              Icon(Icons.visibility_outlined, size: 18, color: AppColors.skyBlueDark),
                              SizedBox(width: 8),
                              Text('View Full Record'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'edit',
                          enabled: onEdit != null,
                          child:  Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 18, color: context.palette.textPrimary),
                              SizedBox(width: 8),
                              Text('Edit Information'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'fees',
                          child: Row(
                            children: [
                              Icon(Icons.receipt_long_outlined, size: 18, color: AppColors.mintGreenDark),
                              SizedBox(width: 8),
                              Text('View Invoices & Fees'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'toggle',
                          enabled: onToggleStatus != null,
                          child: Row(
                            children: [
                              Icon(
                                student.status == StudentEnrollmentStatus.active
                                    ? Icons.archive_outlined
                                    : Icons.unarchive_outlined,
                                size: 18,
                                color: AppColors.yellowDark,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                student.status == StudentEnrollmentStatus.active
                                    ? (archiveOnly
                                          ? 'Deactivate Student'
                                          : 'Archive Student')
                                    : 'Activate Student',
                              ),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          enabled: onDelete != null,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.delete_outline,
                                size: 18,
                                color: AppColors.error,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                archiveOnly
                                    ? 'Archive Record'
                                    : 'Delete Student',
                                style: const TextStyle(color: AppColors.error),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                 Divider(height: 1, color: context.palette.border),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                           Icon(Icons.meeting_room_outlined, size: 14, color: context.palette.textSecondary),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              student.classroomName,
                              style: AdminTextStyles.bodyMedium(
                                fontSize: 12.5,
                                color: context.palette.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                           Icon(Icons.family_restroom_rounded, size: 14, color: context.palette.textSecondary),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              student.relationship.isNotEmpty
                                  ? '${student.parentName} (${student.relationship})'
                                  : student.parentName,
                              style: AdminTextStyles.caption(
                                fontSize: 12,
                                color: context.palette.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
