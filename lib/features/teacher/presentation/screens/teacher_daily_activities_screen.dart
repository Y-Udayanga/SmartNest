import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../widgets/today_schedule_timeline.dart';
import 'teacher_add_daily_activity_screen.dart';

class TeacherDailyActivitiesScreen extends StatefulWidget {
  final bool showAppBarBackButton;

  const TeacherDailyActivitiesScreen({
    super.key,
    this.showAppBarBackButton = false,
  });

  @override
  State<TeacherDailyActivitiesScreen> createState() =>
      _TeacherDailyActivitiesScreenState();
}

class _TeacherDailyActivitiesScreenState
    extends State<TeacherDailyActivitiesScreen> {
  final repo = MockTeacherRepository.instance;
  String _activeCategory = 'All';

  void _openAddDailyActivityScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const TeacherAddDailyActivityScreen(showAppBarBackButton: true),
      ),
    ).then((_) => setState(() {}));
  }



  @override
  Widget build(BuildContext context) {
    final schedule = repo.todaySchedule;
    final filteredSchedule = _activeCategory == 'All'
        ? schedule
        : schedule.where((s) => s.category.toLowerCase().contains(_activeCategory.toLowerCase())).toList();

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: AppBar(
        title: Text(
          'Classroom Activities & Schedule',
          style: TeacherTextStyles.cardTitle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        automaticallyImplyLeading: widget.showAppBarBackButton,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.skyBlueDark),
            tooltip: 'Add Activity',
            onPressed: _openAddDailyActivityScreen,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Classroom Context Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.peachLight, Color(0xFFFFF9F2)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.accentPeach.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Text('🎨', style: TextStyle(fontSize: 24)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Today\'s Curriculum Flow',
                            style: TeacherTextStyles.cardTitle(fontSize: 15.5, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '6 activities planned for ${repo.currentClassroom.name} • 1 currently in progress',
                            style: TeacherTextStyles.caption(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['All', 'Social', 'Literacy', 'Nutrition', 'Motor', 'Arts'].map((cat) {
                    final isSel = _activeCategory == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(cat),
                        selected: isSel,
                        onSelected: (_) => setState(() => _activeCategory = cat),
                        selectedColor: AppColors.peachLight,
                        labelStyle: TeacherTextStyles.caption(
                          color: isSel ? AppColors.peachDark : AppColors.textSecondary,
                          fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                        ),
                        side: BorderSide(
                          color: isSel ? AppColors.peachDark : AppColors.cardBorder,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 18),

              // Schedule Timeline
              TodayScheduleTimeline(
                scheduleItems: filteredSchedule,
                onItemTap: (item) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${item.title} (${item.statusLabel}) - ${item.location}'),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddDailyActivityScreen,
        backgroundColor: AppColors.peachDark,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text('Record Activity', style: TeacherTextStyles.button(fontSize: 14)),
      ),
    );
  }
}
