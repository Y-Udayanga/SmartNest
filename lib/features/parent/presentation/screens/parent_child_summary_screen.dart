import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../data/mock/mock_parent_data.dart';

class ParentChildSummaryScreen extends StatelessWidget {
  final bool showAppBarBackButton;

  const ParentChildSummaryScreen({
    super.key,
    this.showAppBarBackButton = false,
  });

  @override
  Widget build(BuildContext context) {
    final repo = MockParentRepository.instance;
    final child = repo.currentChild;
    final attendanceRate = repo.attendanceRatePercentage.toStringAsFixed(0);

    return Scaffold(
      appBar: AppBar(
        title: Text('Child Summary', style: AppTextStyles.cardTitle().copyWith(fontSize: 20)),
        centerTitle: true,
        leading: showAppBarBackButton
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () => Navigator.pop(context),
              )
            : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Profile Card
              CustomCard(
                padding: const EdgeInsets.all(20),
                gradient: const LinearGradient(
                  colors: [AppColors.primarySkyBlue, AppColors.lavender],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                child: Row(
                  children: [
                    ChildAvatar(
                      emoji: child.avatarEmoji,
                      radius: 36,
                      isPresent: true,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            child.name,
                            style: AppTextStyles.screenTitle(color: AppColors.primaryText).copyWith(fontSize: 22),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${child.className} • ${child.age} Years Old',
                            style: AppTextStyles.caption(color: AppColors.primaryText),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Teacher: ${child.teacherName}',
                              style: AppTextStyles.badge(color: AppColors.skyBlueDark),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              Text('Health & Emergency Info', style: AppTextStyles.sectionHeading()),
              const SizedBox(height: 12),

              CustomCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    _infoTile('Blood Group', child.bloodGroup, Icons.bloodtype_outlined, AppColors.peachDark),
                    const Divider(height: 20, color: AppColors.cardBorder),
                    _infoTile('Allergies', child.allergies.join(', '), Icons.medical_services_outlined, AppColors.yellowDark),
                    const Divider(height: 20, color: AppColors.cardBorder),
                    _infoTile('Emergency Contact', child.emergencyContact, Icons.phone_in_talk_outlined, AppColors.mintGreenDark),
                    const Divider(height: 20, color: AppColors.cardBorder),
                    _infoTile('Preschool Nursery', child.nurseryName, Icons.school_outlined, AppColors.skyBlueDark),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              Text('Developmental Milestones', style: AppTextStyles.sectionHeading()),
              const SizedBox(height: 12),

              CustomCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    _progressTile('Language & Storytelling', 0.92, 'Advanced', AppColors.skyBlueDark),
                    const SizedBox(height: 14),
                    _progressTile('Social & Emotional Sharing', 0.88, 'Strong', AppColors.mintGreenDark),
                    const SizedBox(height: 14),
                    _progressTile('Fine Motor Brush & Grip', 0.85, 'On Track', AppColors.peachDark),
                    const SizedBox(height: 14),
                    _progressTile('Gross Motor & Balance', 0.90, 'Active', AppColors.lavenderDark),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              Text('Attendance Statistics', style: AppTextStyles.sectionHeading()),
              const SizedBox(height: 12),

              CustomCard(
                padding: const EdgeInsets.all(18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _statColumn('Monthly Rate', '$attendanceRate%', AppColors.mintGreenDark),
                    _statColumn('Days Present', '19', AppColors.skyBlueDark),
                    _statColumn('Late Arrivals', '1', AppColors.peachDark),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoTile(String label, String value, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 12),
        Text(label, style: AppTextStyles.caption(color: AppColors.textSecondary)),
        const Spacer(),
        Text(value, style: AppTextStyles.dashboardLabel(fontSize: 13)),
      ],
    );
  }

  Widget _progressTile(String title, double progress, String tag, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: AppTextStyles.dashboardLabel(fontSize: 13)),
            StatusPill(label: tag, backgroundColor: color.withValues(alpha: 0.15), textColor: color),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: AppColors.backgroundCream,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  Widget _statColumn(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: AppTextStyles.cardTitle(color: color).copyWith(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(label, style: AppTextStyles.caption()),
      ],
    );
  }
}
