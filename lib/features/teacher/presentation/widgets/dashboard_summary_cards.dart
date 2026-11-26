import 'package:flutter/material.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class DashboardSummaryCards extends StatelessWidget {
  final int totalStudents;
  final double? attendancePercentage;
  final int? presentCount;
  final int? plannedActivities;
  final int? pendingObservations;
  final String observationSubtitle;
  final VoidCallback onStudentsTap;
  final VoidCallback onAttendanceTap;
  final VoidCallback onActivitiesTap;
  final VoidCallback onObservationsTap;

  const DashboardSummaryCards({
    super.key,
    required this.totalStudents,
    required this.attendancePercentage,
    required this.presentCount,
    required this.plannedActivities,
    required this.pendingObservations,
    required this.onStudentsTap,
    required this.onAttendanceTap,
    required this.onActivitiesTap,
    required this.onObservationsTap,
    this.observationSubtitle = 'Scheduled today',
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            // Card 1: Total Students
            _SummaryCard(
              width: cardWidth,
              title: 'Total Students',
              value: '$totalStudents',
              subtitle: 'Enrolled in class',
              icon: Icons.groups_rounded,
              accentColor: AppColors.skyBlueDark,
              pastelBg: context.palette.skyTint,
              borderColor: AppColors.primarySkyBlue.withValues(alpha: 0.5),
              onTap: onStudentsTap,
            ),

            // Card 2: Today's Attendance
            _SummaryCard(
              width: cardWidth,
              title: 'Attendance',
              value: attendancePercentage == null ? '—' : '${attendancePercentage!.toStringAsFixed(1)}%',
              subtitle: presentCount == null ? 'Register unavailable' : '$presentCount of $totalStudents present',
              icon: Icons.how_to_reg_rounded,
              accentColor: AppColors.mintGreenDark,
              pastelBg: context.palette.mintTint,
              borderColor: AppColors.secondaryMintGreen,
              onTap: onAttendanceTap,
            ),

            // Card 3: Planned Activities
            _SummaryCard(
              width: cardWidth,
              title: 'Planned Activities',
              value: plannedActivities?.toString() ?? '—',
              subtitle: 'Classroom sessions',
              icon: Icons.palette_rounded,
              accentColor: AppColors.peachDark,
              pastelBg: context.palette.peachTint,
              borderColor: AppColors.accentPeach.withValues(alpha: 0.6),
              onTap: onActivitiesTap,
            ),

            // Card 4: Pending Observations
            _SummaryCard(
              width: cardWidth,
              title: 'Observations',
              value: pendingObservations?.toString() ?? '—',
              subtitle: observationSubtitle,
              icon: Icons.visibility_rounded,
              accentColor: AppColors.lavenderDark,
              pastelBg: context.palette.lavenderTint,
              borderColor: AppColors.lavender.withValues(alpha: 0.6),
              onTap: onObservationsTap,
            ),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatefulWidget {
  final double width;
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final Color pastelBg;
  final Color borderColor;
  final VoidCallback onTap;

  const _SummaryCard({
    required this.width,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.pastelBg,
    required this.borderColor,
    required this.onTap,
  });

  @override
  State<_SummaryCard> createState() => _SummaryCardState();
}

class _SummaryCardState extends State<_SummaryCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _isHovered ? 1.02 : 1.0,
      duration: const Duration(milliseconds: 150),
      child: Container(
        width: widget.width,
        decoration: BoxDecoration(
          color: context.palette.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: widget.borderColor,
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: widget.accentColor.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: widget.onTap,
            onHighlightChanged: (val) => setState(() => _isHovered = val),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Icon badge with pastel circle and navigation arrow
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: widget.pastelBg,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          widget.icon,
                          color: widget.accentColor,
                          size: 20,
                        ),
                      ),
                      Icon(
                        Icons.arrow_outward_rounded,
                        size: 16,
                        color: widget.accentColor.withValues(alpha: 0.6),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Large Value
                  Text(
                    widget.value,
                    style: TeacherTextStyles.statistics(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: context.palette.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 2),

                  // Title
                  Text(
                    widget.title.tr(context),
                    style: TeacherTextStyles.cardTitle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: context.palette.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 1),

                  // Subtitle
                  Text(
                    widget.subtitle.tr(context),
                    style: TeacherTextStyles.caption(
                      fontSize: 11.5,
                      color: context.palette.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
