import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/classroom_schedule_model.dart';
import '../widgets/today_schedule_timeline.dart';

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

  void _showAddActivityModal() {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final locationController = TextEditingController(text: 'Activity Room');
    String selectedCategory = 'Creative Arts';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(modalCtx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.cardBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Add Classroom Activity',
                      style: TeacherTextStyles.sectionHeading(fontSize: 18),
                    ),
                    const SizedBox(height: 14),

                    // Title
                    Text('Activity Title', style: TeacherTextStyles.formLabel()),
                    const SizedBox(height: 6),
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        hintText: 'e.g. Clay Sculpting & Sensory Shapes',
                        filled: true,
                        fillColor: AppColors.backgroundCream,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.cardBorder),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Category
                    Text('Category', style: TeacherTextStyles.formLabel()),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        'Creative Arts',
                        'Phonics & Literacy',
                        'Outdoor Play',
                        'Music & Movement',
                        'Social Discovery',
                      ].map((cat) {
                        final isSel = selectedCategory == cat;
                        return ChoiceChip(
                          label: Text(cat),
                          selected: isSel,
                          onSelected: (_) => setModalState(() => selectedCategory = cat),
                          selectedColor: AppColors.peachLight,
                          labelStyle: TeacherTextStyles.caption(
                            color: isSel ? AppColors.peachDark : AppColors.primaryText,
                            fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                          ),
                          side: BorderSide(
                            color: isSel ? AppColors.peachDark : AppColors.cardBorder,
                          ),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 14),

                    // Location
                    Text('Classroom Area / Location', style: TeacherTextStyles.formLabel()),
                    const SizedBox(height: 6),
                    TextField(
                      controller: locationController,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.backgroundCream,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.cardBorder),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Description
                    Text('Learning Description & Instructions', style: TeacherTextStyles.formLabel()),
                    const SizedBox(height: 6),
                    TextField(
                      controller: descController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'Describe materials, group size, and milestones...',
                        filled: true,
                        fillColor: AppColors.backgroundCream,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.cardBorder),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Save
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          if (titleController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter an activity title.')),
                            );
                            return;
                          }

                          final newScheduleItem = ClassroomScheduleModel(
                            id: 'sch_${DateTime.now().millisecondsSinceEpoch}',
                            title: titleController.text.trim(),
                            timeRange: '1:30 PM – 2:15 PM',
                            category: selectedCategory,
                            status: ScheduleStatus.upcoming,
                            location: locationController.text.trim(),
                            description: descController.text.trim().isNotEmpty
                                ? descController.text.trim()
                                : 'Collaborative classroom session focused on discovery and motor play.',
                            icon: Icons.auto_awesome_rounded,
                            illustrationEmoji: '🎨',
                            categoryColor: AppColors.peachDark,
                          );

                          setState(() {
                            repo.todaySchedule.add(newScheduleItem);
                          });

                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Added "${titleController.text.trim()}" to class schedule.'),
                              backgroundColor: AppColors.mintGreenDark,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.skyBlueDark,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text('Add to Schedule', style: TeacherTextStyles.button()),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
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
            onPressed: _showAddActivityModal,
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
        onPressed: _showAddActivityModal,
        backgroundColor: AppColors.peachDark,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text('Add Activity', style: TeacherTextStyles.button(fontSize: 14)),
      ),
    );
  }
}
