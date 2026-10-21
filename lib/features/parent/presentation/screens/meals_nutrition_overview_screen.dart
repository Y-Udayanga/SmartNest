import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../data/mock/mock_parent_data.dart';

class MealsNutritionOverviewScreen extends StatelessWidget {
  final bool showAppBarBackButton;

  const MealsNutritionOverviewScreen({
    super.key,
    this.showAppBarBackButton = true,
  });

  @override
  Widget build(BuildContext context) {
    final repo = MockParentRepository.instance;
    final meals = repo.todayMeals;
    final totalWater = meals.fold<int>(0, (sum, m) => sum + m.waterIntakeMl);

    return Scaffold(
      appBar: AppBar(
        title: Text('Meals & Nutrition', style: AppTextStyles.cardTitle().copyWith(fontSize: 20)),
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
              // Nutrition Summary Card
              CustomCard(
                padding: const EdgeInsets.all(20),
                gradient: const LinearGradient(
                  colors: [AppColors.peachLight, AppColors.yellowLight],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Text('🥗', style: TextStyle(fontSize: 26)),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Balanced Daily Menu', style: AppTextStyles.cardTitle()),
                          const SizedBox(height: 2),
                          Text(
                            'Total Fluid Intake: $totalWater ml • All organic preschool meals',
                            style: AppTextStyles.caption(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              Text('Today’s Meal Log', style: AppTextStyles.sectionHeading()),
              const SizedBox(height: 12),

              ...meals.map((meal) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: CustomCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(meal.mealName, style: AppTextStyles.cardTitle()),
                            const Spacer(),
                            StatusPill(
                              label: meal.time,
                              backgroundColor: AppColors.backgroundCream,
                              textColor: AppColors.textSecondary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: meal.menuItems.map((item) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.mintGreenLight,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.secondaryMintGreen),
                              ),
                              child: Text(
                                item,
                                style: AppTextStyles.caption(color: AppColors.mintGreenDark)
                                    .copyWith(fontWeight: FontWeight.w600),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.check_circle_outline_rounded,
                                size: 16, color: AppColors.success),
                            const SizedBox(width: 6),
                            Text(
                              meal.intakeDescription,
                              style: AppTextStyles.dashboardLabel(
                                color: AppColors.success,
                                fontSize: 12.5,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              'Water: ${meal.waterIntakeMl}ml',
                              style: AppTextStyles.caption(),
                            ),
                          ],
                        ),
                        if (meal.notes.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Teacher note: ${meal.notes}',
                            style: AppTextStyles.caption(color: AppColors.textSecondary),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
