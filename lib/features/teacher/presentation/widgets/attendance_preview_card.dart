import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class AttendancePreviewCard extends StatelessWidget {
  final VoidCallback onOpenAttendance;

  const AttendancePreviewCard({
    super.key,
    required this.onOpenAttendance,
  });

  @override
  Widget build(BuildContext context) {
    final repo = MockTeacherRepository.instance;
    final total = repo.totalStudentsCount;
    final present = repo.presentCount;
    final absent = repo.absentCount;
    final late = repo.lateCount;
    final unmarked = repo.unmarkedCount;
    final attended = present + late;
    final percentage = total > 0 ? (attended / total) : 0.0;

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
          // Header with icon and action button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: context.palette.mintTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.fact_check_rounded,
                      color: AppColors.mintGreenDark,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Class Attendance Today',
                        style: TeacherTextStyles.cardTitle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '$attended of $total children attended',
                        style: TeacherTextStyles.caption(fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: onOpenAttendance,
                icon: const Icon(Icons.edit_note_rounded, size: 16),
                label: Text('Register'.tr(), style: TeacherTextStyles.button(fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.skyBlueDark,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Progress Bar with label
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Attendance Rate'.tr(),
                style: TeacherTextStyles.caption(
                  fontWeight: FontWeight.w500,
                  color: context.palette.textSecondary,
                ),
              ),
              Text(
                '${(percentage * 100).toStringAsFixed(1)}%',
                style: TeacherTextStyles.statistics(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.mintGreenDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Multi-color segmented or animated progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 10,
              child: Stack(
                children: [
                  Container(color: const Color(0xFFF1F5F9)),
                  FractionallySizedBox(
                    widthFactor: percentage.clamp(0.0, 1.0),
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.secondaryMintGreen, AppColors.mintGreenDark],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Status Breakdown Cards
          Row(
            children: [
              _buildMiniStatus(
                label: 'Present',
                count: present,
                color: AppColors.mintGreenDark,
                bgColor: context.palette.mintTint,
              ),
              const SizedBox(width: 8),
              _buildMiniStatus(
                label: 'Late',
                count: late,
                color: const Color(0xFFE65100),
                bgColor: const Color(0xFFFFF3E0),
              ),
              const SizedBox(width: 8),
              _buildMiniStatus(
                label: 'Absent',
                count: absent,
                color: AppColors.error,
                bgColor: const Color(0xFFFFEBEE),
              ),
              const SizedBox(width: 8),
              _buildMiniStatus(
                label: 'Unmarked',
                count: unmarked,
                color: unmarked > 0 ? const Color(0xFF7C3AED) : const Color(0xFF64748B),
                bgColor: unmarked > 0 ? const Color(0xFFEDE9FE) : const Color(0xFFF1F5F9),
              ),
            ],
          ),

          // Unmarked notice (if any student is not yet marked)
          if (unmarked > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFEDD5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFFC2410C)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$unmarked student(s) awaiting roll call verification.',
                      style: TeacherTextStyles.caption(
                        color: const Color(0xFFC2410C),
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onOpenAttendance,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Mark Now',
                      style: TeacherTextStyles.caption(
                        color: AppColors.skyBlueDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMiniStatus({
    required String label,
    required int count,
    required Color color,
    required Color bgColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TeacherTextStyles.statistics(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              style: TeacherTextStyles.caption(
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
