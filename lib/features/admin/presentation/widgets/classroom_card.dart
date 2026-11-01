import 'package:flutter/material.dart';
import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/admin_models.dart';
import 'status_chip.dart';

class ClassroomCard extends StatelessWidget {
  final AdminClassroomModel classroom;
  final int enrolledCount;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onViewRoster;

  const ClassroomCard({
    super.key,
    required this.classroom,
    required this.enrolledCount,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onViewRoster,
  });

  @override
  Widget build(BuildContext context) {
    final occupancyRatio = classroom.capacity > 0
        ? (enrolledCount / classroom.capacity).clamp(0.0, 1.0)
        : 0.0;
    final occupancyPercent = (occupancyRatio * 100).toInt();

    Color progressColor;
    if (occupancyRatio >= 0.95) {
      progressColor = AppColors.error;
    } else if (occupancyRatio >= 0.80) {
      progressColor = AppColors.yellowDark;
    } else {
      progressColor = AppColors.mintGreenDark;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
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
                        color: AppColors.mintGreenLight,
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
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.skyBlueLight,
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
                              const Spacer(),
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
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: AppColors.textSecondary, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      onSelected: (val) {
                        if (val == 'roster') onViewRoster?.call();
                        if (val == 'edit') onEdit?.call();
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
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 18, color: AppColors.primaryText),
                              SizedBox(width: 8),
                              Text('Edit Classroom'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                              SizedBox(width: 8),
                              Text('Delete Classroom', style: TextStyle(color: AppColors.error)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Capacity Progress Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Capacity: $enrolledCount / ${classroom.capacity} enrolled',
                      style: AdminTextStyles.bodyMedium(fontSize: 12.5),
                    ),
                    Text(
                      '$occupancyPercent% occupied',
                      style: AdminTextStyles.dataLabel(
                        color: progressColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: occupancyRatio,
                    backgroundColor: const Color(0xFFF0F3F7),
                    valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                    minHeight: 7,
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.cardBorder),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.person_pin_circle_outlined, size: 15, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          'Lead: ${classroom.leadTeacherName}',
                          style: AdminTextStyles.caption(
                            fontSize: 12.5,
                            color: AppColors.primaryText,
                          ),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: onViewRoster,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        foregroundColor: AppColors.skyBlueDark,
                      ),
                      child: Text(
                        'Roster ($enrolledCount) →',
                        style: AdminTextStyles.badge(color: AppColors.skyBlueDark, fontSize: 12),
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
