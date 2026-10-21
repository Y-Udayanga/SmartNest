import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../data/mock/mock_parent_data.dart';
import '../../../../data/models/activity_model.dart';

class ChildDailyActivityScreen extends StatefulWidget {
  final bool showAppBarBackButton;

  const ChildDailyActivityScreen({
    super.key,
    this.showAppBarBackButton = false,
  });

  @override
  State<ChildDailyActivityScreen> createState() => _ChildDailyActivityScreenState();
}

class _ChildDailyActivityScreenState extends State<ChildDailyActivityScreen> {
  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'Language & Literacy',
    'Creative Arts',
    'Gross Motor',
    'Social-Emotional',
    'Rest & Wellness',
  ];

  @override
  Widget build(BuildContext context) {
    final repo = MockParentRepository.instance;
    final child = repo.currentChild;
    final allActivities = repo.dailyActivities;

    final filteredActivities = _selectedCategory == 'All'
        ? allActivities
        : allActivities.where((a) => a.category == _selectedCategory).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Daily Activities', style: AppTextStyles.cardTitle().copyWith(fontSize: 20)),
        centerTitle: true,
        leading: widget.showAppBarBackButton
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
              // Header Child Info
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.skyBlueLight, AppColors.mintGreenLight],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.primarySkyBlue.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    Text(child.avatarEmoji, style: const TextStyle(fontSize: 32)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${child.name}’s Learning Log',
                            style: AppTextStyles.cardTitle(color: AppColors.primaryText),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Today • ${filteredActivities.length} activities logged by ${child.teacherName}',
                            style: AppTextStyles.caption(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Category Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _categories.map((category) {
                    final isSelected = _selectedCategory == category;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        selected: isSelected,
                        label: Text(category),
                        labelStyle: AppTextStyles.dashboardLabel(
                          color: isSelected ? Colors.white : AppColors.primaryText,
                          fontSize: 12.5,
                        ),
                        backgroundColor: Colors.white,
                        selectedColor: AppColors.skyBlueDark,
                        checkmarkColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSelected ? AppColors.skyBlueDark : AppColors.cardBorder,
                          ),
                        ),
                        onSelected: (val) {
                          setState(() {
                            _selectedCategory = category;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 18),

              // Activity List
              if (filteredActivities.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        const Icon(Icons.inbox_rounded, size: 48, color: AppColors.textMuted),
                        const SizedBox(height: 12),
                        Text('No activities found in this category', style: AppTextStyles.body(color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                )
              else
                ...filteredActivities.map((act) => _buildActivityCard(context, act)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActivityCard(BuildContext context, ActivityModel act) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: CustomCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusPill(
                  label: act.category,
                  backgroundColor: AppColors.skyBlueLight,
                  textColor: AppColors.skyBlueDark,
                ),
                const Spacer(),
                const Icon(Icons.schedule_rounded, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(
                  act.time,
                  style: AppTextStyles.caption(color: AppColors.textSecondary).copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(act.title, style: AppTextStyles.cardTitle()),
            const SizedBox(height: 6),
            Text(act.description, style: AppTextStyles.body(color: AppColors.textSecondary)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.mintGreenLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.secondaryMintGreen),
              ),
              child: Row(
                children: [
                  const Icon(Icons.mood_rounded, color: AppColors.mintGreenDark, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Teacher Observation: ${act.teacherNotes}',
                      style: AppTextStyles.caption(color: AppColors.primaryText),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: act.tags.map((tag) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundCream,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Text(
                    '#$tag',
                    style: AppTextStyles.caption(color: AppColors.textSecondary).copyWith(fontSize: 11),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
