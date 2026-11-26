import 'package:flutter/material.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/classroom_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';

typedef ClassroomOverviewCounts = ({
  int students, int? present, int? absent, int? late, int? unmarked,
});

class ClassroomOverviewCard extends StatelessWidget {
  final ClassroomModel classroom;
  final List<ClassroomModel> availableClassrooms;
  final ValueChanged<String> onClassroomSelected;
  final VoidCallback onAttendanceTap;
  final ClassroomOverviewCounts? liveCounts;

  const ClassroomOverviewCard({
    super.key,
    required this.classroom,
    required this.availableClassrooms,
    required this.onClassroomSelected,
    required this.onAttendanceTap,
    this.liveCounts,
  });

  void _showClassroomPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration:  BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.palette.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Select Classroom'.tr(context),
                    style: TeacherTextStyles.sectionHeading(fontSize: 18),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: context.palette.skyTint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'SmartNest Preschool',
                      style: TeacherTextStyles.caption(
                        color: AppColors.skyBlueDark,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ...availableClassrooms.map((c) {
                final isSelected = c.id == classroom.id;
                return InkWell(
                  onTap: () {
                    Navigator.pop(ctx);
                    onClassroomSelected(c.id);
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isSelected ? context.palette.skyTint : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected ? AppColors.skyBlueDark : context.palette.border,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: context.palette.card,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: context.palette.border),
                          ),
                          child: Center(
                            child: Text(c.emoji, style: const TextStyle(fontSize: 22)),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.name,
                                style: TeacherTextStyles.cardTitle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (liveCounts == null) const SizedBox(height: 2),
                              if (liveCounts == null) Text(
                                '${c.ageGroup} • ${c.roomNumber} • Lead: ${c.leadTeacherName}',
                                style: TeacherTextStyles.caption(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        if (isSelected)
                          const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.skyBlueDark,
                            size: 22,
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final counts = liveCounts ?? _demoCounts();
    final totalStudents = counts.students;
    final present = counts.present;
    final absent = counts.absent;
    final late = counts.late;
    final unmarked = counts.unmarked;

    return Container(
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: context.palette.border,
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C273449),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Classroom Header & Selector
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: context.palette.mintTint,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.secondaryMintGreen,
                    width: 1,
                  ),
                ),
                child: Center(
                  child: Text(
                    classroom.emoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            classroom.name,
                            style: TeacherTextStyles.sectionHeading(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () => _showClassroomPicker(context),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: context.palette.skyTint,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Switch'.tr(context),
                                  style: TeacherTextStyles.caption(
                                    color: context.palette.sky,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11,
                                  ),
                                ),
                                Icon(
                                  Icons.arrow_drop_down_rounded,
                                  size: 16,
                                  color: context.palette.sky,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      liveCounts == null ? 'SmartNest Preschool • ${classroom.roomNumber}'.tr(context) : 'Assigned classroom'.tr(context),
                      style: TeacherTextStyles.caption(
                        color: context.palette.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Teacher Assignment & Room Info
          if (liveCounts == null) Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: context.palette.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.palette.border.withValues(alpha: 0.6)),
            ),
            child: Row(
              children: [
                 Icon(
                  Icons.badge_outlined,
                  size: 15,
                  color: context.palette.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Lead: ${classroom.leadTeacherName} • Assist: ${classroom.assistantTeacherName}',
                    style: TeacherTextStyles.caption(
                      fontSize: 11.5,
                      color: context.palette.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  classroom.ageGroup,
                  style: TeacherTextStyles.caption(
                    fontSize: 11.5,
                    color: AppColors.skyBlueDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
           Divider(height: 1, color: context.palette.border),
          const SizedBox(height: 14),

          // Attendance Counts Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Today\'s Roll Call'.tr(context),
                style: TeacherTextStyles.cardTitle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              InkWell(
                onTap: onAttendanceTap,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    children: [
                      Text(
                        'Mark Attendance'.tr(context),
                        style: TeacherTextStyles.caption(
                          color: context.palette.sky,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 11,
                        color: context.palette.sky,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Attendance Stat Chips (Total, Present, Absent, Late, Unmarked)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildStatPill(
                label: 'Total Students',
                value: '$totalStudents',
                color: context.palette.textPrimary,
                bgColor: context.palette.surfaceFor(const Color(0xFFF1F5F9)),
                borderColor: context.palette.border,
                icon: Icons.groups_rounded,
              ),
              _buildStatPill(
                label: 'Present',
                value: present?.toString() ?? '—',
                color: context.palette.accentFor(AppColors.mintGreenDark),
                bgColor: context.palette.mintTint,
                borderColor: context.palette.mint.withValues(alpha: 0.45),
                icon: Icons.check_circle_rounded,
              ),
              _buildStatPill(
                label: 'Absent',
                value: absent?.toString() ?? '—',
                color: context.palette.accentFor(AppColors.error),
                bgColor: context.palette.surfaceFor(const Color(0xFFFFEBEE)),
                borderColor: context.palette.accentFor(AppColors.error)
                    .withValues(alpha: 0.4),
                icon: Icons.cancel_rounded,
              ),
              _buildStatPill(
                label: 'Late',
                value: late?.toString() ?? '—',
                color: context.palette.accentFor(const Color(0xFFE65100)),
                bgColor: context.palette.surfaceFor(const Color(0xFFFFF3E0)),
                borderColor: context.palette
                    .accentFor(const Color(0xFFE65100))
                    .withValues(alpha: 0.4),
                icon: Icons.schedule_rounded,
              ),
              if ((unmarked ?? 0) > 0)
                _buildStatPill(
                  label: 'Unmarked',
                  value: '$unmarked',
                  color: context.palette.textSecondary,
                  bgColor: context.palette.surfaceFor(const Color(0xFFF8FAFC)),
                  borderColor: context.palette.border,
                  icon: Icons.help_outline_rounded,
                ),
            ],
          ),
        ],
      ),
    );
  }

  ClassroomOverviewCounts _demoCounts() {
    final repo = MockTeacherRepository.instance;
    return (
      students: repo.totalStudentsCount,
      present: repo.presentCount,
      absent: repo.absentCount,
      late: repo.lateCount,
      unmarked: repo.unmarkedCount,
    );
  }

  Widget _buildStatPill({
    required String label,
    required String value,
    required Color color,
    required Color bgColor,
    required Color borderColor,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            '${label.tr()}: ',
            style: TeacherTextStyles.caption(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TeacherTextStyles.statistics(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
