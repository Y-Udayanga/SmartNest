import 'package:flutter/material.dart';
import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/admin_models.dart';
import 'status_chip.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class ClassroomCard extends StatelessWidget {
  final AdminClassroomModel classroom;
  final int enrolledCount;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onViewRoster;
  final VoidCallback? onManageTeacher;
  final VoidCallback? onToggleStatus;
  final bool archiveOnly;

  const ClassroomCard({
    super.key,
    required this.classroom,
    required this.enrolledCount,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onViewRoster,
    this.onManageTeacher,
    this.onToggleStatus,
    this.archiveOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final availableSpots = classroom.capacity - enrolledCount;
    final occupancyRatio = classroom.capacity > 0
        ? (enrolledCount / classroom.capacity).clamp(0.0, 1.0)
        : 0.0;
    final occupancyPercent = (occupancyRatio * 100).toInt();

    Color progressColor;
    String? capacityBadgeText;
    Color capacityBadgeBg;
    Color capacityBadgeFg;

    if (occupancyRatio >= 1.0) {
      progressColor = AppColors.error;
      capacityBadgeText = 'Full';
      capacityBadgeBg = const Color(0xFFFFECEC);
      capacityBadgeFg = AppColors.error;
    } else if (occupancyRatio >= 0.85) {
      progressColor = AppColors.yellowDark;
      capacityBadgeText = 'Near Capacity';
      capacityBadgeBg = context.palette.yellowTint;
      capacityBadgeFg = AppColors.yellowDark;
    } else {
      progressColor = AppColors.mintGreenDark;
      capacityBadgeBg = context.palette.mintTint;
      capacityBadgeFg = AppColors.mintGreenDark;
    }

    final isUnassigned = classroom.leadTeacherId.isEmpty ||
        classroom.leadTeacherName.trim().isEmpty ||
        classroom.leadTeacherName.toLowerCase() == 'unassigned';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: classroom.status != ClassroomStatus.active
              ? context.palette.border.withValues(alpha: 0.6)
              : context.palette.border,
        ),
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
                // Top Header Row: Emoji icon + Name / Age / Status + Menu
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: classroom.status != ClassroomStatus.active
                            ? const Color(0xFFF0F2F5)
                            : context.palette.mintTint,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.secondaryMintGreen.withValues(alpha: 0.5),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        classroom.emoji,
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: context.palette.skyTint,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  classroom.roomNumber,
                                  style: AdminTextStyles.badge(
                                    color: AppColors.skyBlueDark,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              if (capacityBadgeText != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: capacityBadgeBg,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    capacityBadgeText,
                                    style: AdminTextStyles.badge(
                                      color: capacityBadgeFg,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              StatusChip(
                                label: classroom.status.label,
                                type: classroom.status == ClassroomStatus.active
                                    ? StatusChipType.active
                                    : StatusChipType.inactive,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            classroom.name,
                            style: AdminTextStyles.cardTitle(fontSize: 16.5),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Age: ${classroom.ageGroup} • ${classroom.schedule}',
                            style: AdminTextStyles.caption(fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                        if (val == 'roster') onViewRoster?.call();
                        if (val == 'edit') onEdit?.call();
                        if (val == 'teacher') onManageTeacher?.call();
                        if (val == 'status') onToggleStatus?.call();
                        if (val == 'delete') onDelete?.call();
                      },
                      itemBuilder: (ctx) => [
                        const PopupMenuItem(
                          value: 'roster',
                          child: Row(
                            children: [
                              Icon(Icons.groups_outlined, size: 18, color: AppColors.skyBlueDark),
                              SizedBox(width: 8),
                              Text('View Enrolled Students'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'teacher',
                          child: Row(
                            children: [
                              Icon(Icons.person_pin_circle_outlined, size: 18, color: AppColors.lavenderDark),
                              SizedBox(width: 8),
                              Text('Assign Teacher'),
                            ],
                          ),
                        ),
                         PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 18, color: context.palette.textPrimary),
                              SizedBox(width: 8),
                              Text('Edit Classroom'.tr()),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'status',
                          child: Row(
                            children: [
                              Icon(
                                classroom.status == ClassroomStatus.active
                                    ? Icons.archive_outlined
                                    : Icons.unarchive_outlined,
                                size: 18,
                                color: AppColors.yellowDark,
                              ),
                              const SizedBox(width: 8),
                              Text(classroom.status == ClassroomStatus.active
                                  ? 'Archive Classroom'
                                  : 'Activate Classroom'),
                            ],
                          ),
                        ),
                        if (onDelete != null &&
                            (!archiveOnly ||
                                classroom.status ==
                                    ClassroomStatus.maintenance))
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  archiveOnly
                                      ? Icons.archive_outlined
                                      : Icons.delete_outline,
                                  size: 18,
                                  color: AppColors.error,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  archiveOnly
                                      ? 'Archive Classroom'
                                      : 'Delete Classroom',
                                  style: const TextStyle(
                                    color: AppColors.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Capacity & Available Places
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        '$enrolledCount / ${classroom.capacity} enrolled',
                        style: AdminTextStyles.bodyMedium(fontSize: 12.5),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        availableSpots > 0
                            ? '$availableSpots places ($occupancyPercent%)'
                            : 'Full ($occupancyPercent%)',
                        style: AdminTextStyles.dataLabel(
                          color: progressColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: occupancyRatio,
                    backgroundColor: context.palette.progressTrack,
                    valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                    minHeight: 7,
                  ),
                ),
                const SizedBox(height: 12),
                 Divider(height: 1, color: context.palette.border),
                const SizedBox(height: 10),

                // Footer Row: Lead Teacher assignment indicator + View Roster button
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: onManageTeacher,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2.0),
                          child: Row(
                            children: [
                              Icon(
                                isUnassigned
                                    ? Icons.warning_amber_rounded
                                    : Icons.person_pin_circle_outlined,
                                size: 16,
                                color: isUnassigned ? AppColors.yellowDark : context.palette.textSecondary,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  isUnassigned
                                      ? 'No Lead Teacher'
                                      : 'Lead: ${classroom.leadTeacherName}',
                                  style: AdminTextStyles.caption(
                                    fontSize: 12.5,
                                    color: isUnassigned ? AppColors.yellowDark : context.palette.textPrimary,
                                    fontWeight: isUnassigned ? FontWeight.w600 : FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: onViewRoster,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        backgroundColor: context.palette.skyTint,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text(
                        'Roster ($enrolledCount) →',
                        style: AdminTextStyles.badge(color: AppColors.skyBlueDark, fontSize: 11.5),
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
