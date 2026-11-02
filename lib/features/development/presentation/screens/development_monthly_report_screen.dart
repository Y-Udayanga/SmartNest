import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../data/repositories/development_repository.dart';

/// Monthly Progress Report screen providing a holistic review of
/// developmental engagement, teacher feedback, and parent suggestions.
class DevelopmentMonthlyReportScreen extends StatefulWidget {
  const DevelopmentMonthlyReportScreen({super.key});

  @override
  State<DevelopmentMonthlyReportScreen> createState() =>
      _DevelopmentMonthlyReportScreenState();
}

class _DevelopmentMonthlyReportScreenState
    extends State<DevelopmentMonthlyReportScreen> {
  final _repo = DevelopmentRepository.instance;
  String _selectedMonth = 'November 2026';

  final List<String> _availableMonths = [
    'November 2026',
    'October 2026',
    'September 2026',
  ];

  @override
  Widget build(BuildContext context) {
    final child = _repo.currentChild;
    final stats = _repo.getSummaryStats(child.id);
    final milestones = _repo.getMilestones(child.id);

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: AppBar(
        title: Text(
          'Monthly Progress Report',
          style: AppTextStyles.sectionHeading(fontSize: 18, color: AppColors.primaryText),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.primaryText, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: AppColors.skyBlueDark),
            tooltip: 'Share Report',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Monthly report link prepared for family sharing.'),
                  backgroundColor: AppColors.skyBlueDark,
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Month Selector Dropdown Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.calendar_month_rounded, color: AppColors.skyBlueDark, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Reporting Period:',
                      style: AppTextStyles.caption(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedMonth,
                    style: AppTextStyles.caption(
                      color: AppColors.primaryText,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                    items: _availableMonths.map((m) {
                      return DropdownMenuItem(value: m, child: Text(m));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedMonth = val);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Child & Teacher Summary Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFEAF5FF), Color(0xFFF7F3FF)],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.primarySkyBlue.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                ChildAvatar(emoji: child.avatarEmoji, radius: 26),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        child.name,
                        style: AppTextStyles.sectionHeading(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Classroom: ${child.className}',
                        style: AppTextStyles.caption(color: AppColors.textSecondary),
                      ),
                      Text(
                        'Lead Teacher: ${child.teacherName}',
                        style: AppTextStyles.caption(
                          color: AppColors.skyBlueDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Monthly Statistics Grid
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Month at a Glance',
                  style: AppTextStyles.cardTitle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final itemWidth = (constraints.maxWidth - 8) / 2;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        SizedBox(
                          width: itemWidth,
                          child: _buildStatPill('Observations', '${stats.observationsThisMonth}', AppColors.skyBlueLight, AppColors.skyBlueDark),
                        ),
                        SizedBox(
                          width: itemWidth,
                          child: _buildStatPill('Activities', '${stats.learningActivitiesRecorded}', AppColors.peachLight, AppColors.peachDark),
                        ),
                        SizedBox(
                          width: itemWidth,
                          child: _buildStatPill('Milestones', '${stats.recentMilestones}', AppColors.mintGreenLight, AppColors.mintGreenDark),
                        ),
                        SizedBox(
                          width: itemWidth,
                          child: _buildStatPill('Domains', '${stats.categoriesExplored}/8', AppColors.lavenderLight, AppColors.lavenderDark),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Qualitative Milestones Achieved
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Observed Milestones',
                      style: AppTextStyles.cardTitle(fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    const Icon(Icons.star_outline_rounded, color: AppColors.yellowDark, size: 20),
                  ],
                ),
                const SizedBox(height: 12),
                ...milestones.map((m) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: m.themeColor.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(m.icon, size: 14, color: m.themeColor),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.domain,
                              style: AppTextStyles.caption(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryText,
                              ),
                            ),
                            Text(
                              m.description,
                              style: AppTextStyles.caption(
                                color: AppColors.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: m.themeColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          m.levelLabel,
                          style: AppTextStyles.caption(
                            color: m.themeColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Teacher Monthly Remarks
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.rate_review_outlined, color: AppColors.skyBlueDark, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Teacher Reflections & Parent Tips',
                      style: AppTextStyles.cardTitle(fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '${child.name} has demonstrated remarkable growth in expressive communication and collaborative building tasks this month. At home, continuing positive rhyming games and open-ended drawing creates meaningful continuity.',
                  style: AppTextStyles.body(color: AppColors.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '— ${child.teacherName}, Lead Educator',
                    style: AppTextStyles.caption(
                      color: AppColors.primaryText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatPill(String label, String value, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: AppTextStyles.sectionHeading(
              fontSize: 16,
              color: textColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTextStyles.caption(
              color: textColor,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
