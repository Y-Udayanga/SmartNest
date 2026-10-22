import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../../../data/mock/mock_teacher_data.dart';

class TeacherReportsScreen extends StatelessWidget {
  final bool showAppBarBackButton;

  const TeacherReportsScreen({
    super.key,
    this.showAppBarBackButton = false,
  });

  @override
  Widget build(BuildContext context) {
    final repo = MockTeacherRepository.instance;
    final report = repo.monthlyReport;

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: AppBar(
        title: Text(
          'Monthly Classroom Report',
          style: TeacherTextStyles.cardTitle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        automaticallyImplyLeading: showAppBarBackButton,
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded, color: AppColors.skyBlueDark),
            tooltip: 'Share Report',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Monthly report prepared for administrative review.',
                    style: TeacherTextStyles.caption(color: Colors.white),
                  ),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Report Header Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.skyBlueLight, Color(0xFFF0FDF4)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.primarySkyBlue.withValues(alpha: 0.5)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A273449),
                      blurRadius: 14,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Text('📊', style: TextStyle(fontSize: 26)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            report.monthName,
                            style: TeacherTextStyles.sectionHeading(fontSize: 18, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Classroom: ${report.classroomName} • ${report.totalScheduledDays} School Days',
                            style: TeacherTextStyles.caption(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // 4 Key Metrics Cards
              Row(
                children: [
                  _buildMetricTile(
                    title: 'Attendance Rate',
                    value: '${report.averageAttendanceRate}%',
                    icon: Icons.how_to_reg_rounded,
                    color: AppColors.mintGreenDark,
                    bgColor: AppColors.mintGreenLight,
                  ),
                  const SizedBox(width: 12),
                  _buildMetricTile(
                    title: 'Activities Logged',
                    value: '${report.totalActivitiesLogged}',
                    icon: Icons.palette_rounded,
                    color: AppColors.skyBlueDark,
                    bgColor: AppColors.skyBlueLight,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildMetricTile(
                    title: 'Observations',
                    value: '${report.totalObservationsCompleted}',
                    icon: Icons.visibility_rounded,
                    color: AppColors.lavenderDark,
                    bgColor: AppColors.lavenderLight,
                  ),
                  const SizedBox(width: 12),
                  _buildMetricTile(
                    title: 'Milestones Met',
                    value: '${report.curriculumMilestonesMet}',
                    icon: Icons.verified_rounded,
                    color: AppColors.peachDark,
                    bgColor: AppColors.peachLight,
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // AI Trend Summary Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.lavender.withValues(alpha: 0.6), width: 1.2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x066B48B8),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AiBadge(label: 'Simulated AI Classroom Trend', showSparkle: true),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      report.aiClassroomTrendSummary,
                      style: TeacherTextStyles.bodyText(fontSize: 13.5, height: 1.45),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Teacher Notes
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.cardBorder, width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Teacher Reflections & Summary',
                      style: TeacherTextStyles.cardTitle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      report.teacherSummaryNotes,
                      style: TeacherTextStyles.bodyText(fontSize: 13.5, height: 1.45),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.bookmark_outline_rounded, size: 14, color: AppColors.skyBlueDark),
                        const SizedBox(width: 6),
                        Text(
                          'Primary Focus: ${report.topDomainFocus}',
                          style: TeacherTextStyles.caption(
                            fontWeight: FontWeight.w600,
                            color: AppColors.skyBlueDark,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricTile({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: TeacherTextStyles.statistics(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryText,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TeacherTextStyles.caption(fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
