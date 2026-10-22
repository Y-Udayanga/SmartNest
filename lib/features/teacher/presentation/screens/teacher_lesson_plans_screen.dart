import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/lesson_plan_model.dart';

class TeacherLessonPlansScreen extends StatefulWidget {
  final bool showAppBarBackButton;

  const TeacherLessonPlansScreen({
    super.key,
    this.showAppBarBackButton = false,
  });

  @override
  State<TeacherLessonPlansScreen> createState() =>
      _TeacherLessonPlansScreenState();
}

class _TeacherLessonPlansScreenState extends State<TeacherLessonPlansScreen> {
  final repo = MockTeacherRepository.instance;

  void _showNewPlanSheet() {
    final titleController = TextEditingController();
    final themeController = TextEditingController();
    final objectivesController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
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
                Text('Draft Lesson Plan', style: TeacherTextStyles.sectionHeading(fontSize: 18)),
                const SizedBox(height: 14),
                Text('Lesson Plan Title', style: TeacherTextStyles.formLabel()),
                const SizedBox(height: 6),
                TextField(
                  controller: titleController,
                  decoration: InputDecoration(
                    hintText: 'e.g. Space Exploration & Starlight Patterns',
                    filled: true,
                    fillColor: AppColors.backgroundCream,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text('Curriculum Theme', style: TeacherTextStyles.formLabel()),
                const SizedBox(height: 6),
                TextField(
                  controller: themeController,
                  decoration: InputDecoration(
                    hintText: 'e.g. Science, Constellations & Glow In The Dark Arts',
                    filled: true,
                    fillColor: AppColors.backgroundCream,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text('Key Learning Objectives (one per line)', style: TeacherTextStyles.formLabel()),
                const SizedBox(height: 6),
                TextField(
                  controller: objectivesController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: '1. Recognize spherical celestial bodies\n2. Fine motor scissor skills',
                    filled: true,
                    fillColor: AppColors.backgroundCream,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      if (titleController.text.trim().isEmpty) return;

                      final newPlan = LessonPlanModel(
                        id: 'lp_${DateTime.now().millisecondsSinceEpoch}',
                        title: titleController.text.trim(),
                        classroomName: repo.currentClassroom.name,
                        date: DateTime.now().add(const Duration(days: 3)),
                        theme: themeController.text.trim().isNotEmpty
                            ? themeController.text.trim()
                            : 'Curiosity & Playful Science',
                        objectives: objectivesController.text.trim().isNotEmpty
                            ? objectivesController.text.trim().split('\n')
                            : const ['Fostering curiosity and motor confidence'],
                        materials: const ['Sensory foam', 'Star cutout cards', 'Safety scissors'],
                        activitiesCount: 4,
                        status: 'Draft',
                        iconEmoji: '🚀',
                      );

                      setState(() {
                        repo.lessonPlans.add(newPlan);
                      });

                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Lesson plan "${newPlan.title}" drafted successfully.'),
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
                    child: Text('Save Draft Plan', style: TeacherTextStyles.button()),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final plans = repo.lessonPlans;

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: AppBar(
        title: Text(
          'Lesson Plan Management',
          style: TeacherTextStyles.cardTitle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        automaticallyImplyLeading: widget.showAppBarBackButton,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.skyBlueDark),
            tooltip: 'Draft Plan',
            onPressed: _showNewPlanSheet,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: plans.length,
          itemBuilder: (ctx, index) {
            final plan = plans[index];

            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.cardBorder, width: 1.2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A273449),
                    blurRadius: 14,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title & Status Badge
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.yellowLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(plan.iconEmoji, style: const TextStyle(fontSize: 24)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              plan.title,
                              style: TeacherTextStyles.cardTitle(fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'Theme: ${plan.theme}',
                              style: TeacherTextStyles.caption(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: plan.status == 'Active Today'
                              ? AppColors.mintGreenLight
                              : AppColors.skyBlueLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          plan.status,
                          style: TeacherTextStyles.caption(
                            color: plan.status == 'Active Today'
                                ? AppColors.mintGreenDark
                                : AppColors.skyBlueDark,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Objectives
                  Text('Core Objectives:', style: TeacherTextStyles.cardTitle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  ...plan.objectives.map((obj) => Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('• ', style: TextStyle(color: AppColors.skyBlueDark, fontWeight: FontWeight.bold)),
                            Expanded(child: Text(obj, style: TeacherTextStyles.caption(fontSize: 12))),
                          ],
                        ),
                      )),

                  const SizedBox(height: 12),

                  // Materials
                  Text('Required Materials:', style: TeacherTextStyles.cardTitle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: plan.materials.map((m) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(m, style: TeacherTextStyles.caption(fontSize: 11)),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 14),

                  // AI Hint Card
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.auto_awesome, size: 14, color: Color(0xFF8B5CF6)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            plan.aiRecommendationHint,
                            style: TeacherTextStyles.caption(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showNewPlanSheet,
        backgroundColor: AppColors.yellowDark,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text('Draft Lesson Plan', style: TeacherTextStyles.button(fontSize: 14)),
      ),
    );
  }
}
