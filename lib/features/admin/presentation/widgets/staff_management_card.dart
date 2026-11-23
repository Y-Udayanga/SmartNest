import 'package:flutter/material.dart';
import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/admin_models.dart';
import 'status_chip.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class StaffManagementCard extends StatelessWidget {
  final AdminStaffModel staff;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onManageAssignment;
  final VoidCallback? onDelete;
  final VoidCallback? onToggleStatus;

  const StaffManagementCard({
    super.key,
    required this.staff,
    this.onTap,
    this.onEdit,
    this.onManageAssignment,
    this.onDelete,
    this.onToggleStatus,
  });

  @override
  Widget build(BuildContext context) {
    StatusChipType chipType;
    switch (staff.employmentStatus) {
      case StaffEmploymentStatus.active:
        chipType = StatusChipType.active;
        break;
      case StaffEmploymentStatus.onLeave:
        chipType = StatusChipType.pending;
        break;
      case StaffEmploymentStatus.inactive:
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
                        color: context.palette.lavenderTint,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.lavender.withValues(alpha: 0.5),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        staff.avatarEmoji,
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
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: context.palette.skyTint,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  staff.staffDisplayId,
                                  style: AdminTextStyles.badge(
                                    color: AppColors.skyBlueDark,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              StatusChip(
                                label: staff.employmentStatus.label,
                                type: chipType,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${staff.title} ${staff.fullName}',
                            style: AdminTextStyles.cardTitle(fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 2,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: context.palette.mintTint,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  staff.jobRole.label,
                                  style: AdminTextStyles.badge(
                                    color: AppColors.mintGreenDark,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              Text(
                                '${staff.yearsOfExperience} yrs exp',
                                style: AdminTextStyles.caption(fontSize: 12),
                              ),
                            ],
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
                        if (val == 'assignment') onManageAssignment?.call();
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
                              Text('View Details'),
                            ],
                          ),
                        ),
                         PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 18, color: context.palette.textPrimary),
                              SizedBox(width: 8),
                              Text('Edit Details'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'assignment',
                          child: Row(
                            children: [
                              Icon(Icons.meeting_room_outlined, size: 18, color: AppColors.mintGreenDark),
                              SizedBox(width: 8),
                              Text('Manage Assignment'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'toggle',
                          child: Row(
                            children: [
                              Icon(
                                staff.employmentStatus == StaffEmploymentStatus.active
                                    ? Icons.pause_circle_outline
                                    : Icons.play_circle_outline,
                                size: 18,
                                color: AppColors.yellowDark,
                              ),
                              const SizedBox(width: 8),
                              Text(staff.employmentStatus == StaffEmploymentStatus.active
                                  ? 'Mark as On Leave'
                                  : 'Mark as Active'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                              SizedBox(width: 8),
                              Text('Deactivate / Remove', style: TextStyle(color: AppColors.error)),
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                           Icon(Icons.school_outlined, size: 15, color: context.palette.textSecondary),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              staff.assignedClassroomNames.isNotEmpty
                                  ? staff.assignedClassroomNames.join(', ')
                                  : 'Floating / Unassigned',
                              style: AdminTextStyles.bodyMedium(
                                fontSize: 12.5,
                                color: staff.assignedClassroomNames.isNotEmpty
                                    ? context.palette.textPrimary
                                    : context.palette.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      children: [
                         Icon(Icons.call_outlined, size: 13, color: context.palette.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          staff.phone,
                          style: AdminTextStyles.caption(fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
                if (staff.email.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                       Icon(Icons.email_outlined, size: 13, color: context.palette.textMuted),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          staff.email,
                          style: AdminTextStyles.caption(
                            fontSize: 11.5,
                            color: context.palette.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
