import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:smartnest/data/mock/mock_parent_data.dart';
import 'package:smartnest/data/models/meal_model.dart';
import 'package:smartnest/features/parent/presentation/screens/meals_nutrition_overview_screen.dart';

void main() {
  group('Meals & Nutrition Logic Tests', () {
    test('MockParentRepository returns 4 balanced daily meals for Amaya today', () {
      final repo = MockParentRepository.instance;
      final now = DateTime.now();
      final meals = repo.getMealsForDate(now, 'child_1');

      expect(meals.length, 4);
      expect(meals[0].mealType, MealType.breakfast);
      expect(meals[1].mealType, MealType.morningSnack);
      expect(meals[2].mealType, MealType.lunch);
      expect(meals[3].mealType, MealType.afternoonSnack);

      // Verify lunch items and consumption
      final lunch = meals[2];
      expect(lunch.foodItems, contains('Steamed Jasmine Rice'));
      expect(lunch.foodItems, contains('Diced Grilled Chicken'));
      expect(lunch.consumptionStatus, MealConsumptionStatus.most);
      expect(lunch.consumptionLabel, 'Ate Most');
    });

    test('DailyNutritionSummary accurately tallies water and produce diversity', () {
      final repo = MockParentRepository.instance;
      final now = DateTime.now();
      final summary = repo.getDailyNutritionSummary(now, 'child_1');

      expect(summary.totalWaterMl, 710);
      expect(summary.mealsCount, 4);
      expect(summary.fruitsAndVegetables.length, greaterThanOrEqualTo(4));
      expect(summary.foodGroupsOffered, contains('Grains'));
      expect(summary.foodGroupsOffered, contains('Protein'));
      expect(summary.foodGroupsOffered, contains('Vegetables'));
    });

    test('DietaryProfile includes parent-reported allergies and preferences', () {
      final repo = MockParentRepository.instance;
      final profile = repo.getDietaryProfile('child_1');

      expect(profile.allergies, contains('Peanut sensitivity (mild)'));
      expect(profile.dietaryRestrictions, contains('Halal / No Pork'));
      expect(profile.foodPreferences, isNotEmpty);
    });

    test('TeacherMealObservation provides educator notes and HomeTips provides suggestions', () {
      final repo = MockParentRepository.instance;
      final now = DateTime.now();
      final observation = repo.getTeacherMealObservation(now, 'child_1');

      expect(observation.teacherName, contains('Nethmi'));
      expect(observation.comment, contains('fruit salad'));

      final tips = repo.getHomeNutritionTips();
      expect(tips.length, greaterThanOrEqualTo(3));
      expect(tips.first.title, contains('Rainbow'));
    });
  });

  group('Meals & Nutrition Overview Screen Widget Tests', () {
    testWidgets('Renders all meals screen sections and components', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: MealsNutritionOverviewScreen(showAppBarBackButton: true),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // 1. Header elements
      expect(find.descendant(of: find.byType(SingleChildScrollView), matching: find.text('Meals & Nutrition')), findsOneWidget);
      expect(find.text('Little bites, big growth! 🍎'), findsOneWidget);
      expect(find.textContaining('Amaya'), findsWidgets);

      // 2. Nutrition Overview cards
      expect(find.text('Nutrition & Variety'), findsOneWidget);
      expect(find.text('Recorded Fluid'), findsOneWidget);
      expect(find.text('710 ml'), findsOneWidget);
      expect(find.text('Daily Produce'), findsOneWidget);
      expect(find.text('Meal-Group Diversity Offered'), findsOneWidget);

      // 3. Daily Meal Log (4 cards)
      expect(find.text('Daily Meal Log'), findsOneWidget);
      expect(find.text('Breakfast'), findsOneWidget);
      expect(find.text('Morning Fruit Snack'), findsOneWidget);
      expect(find.text('Nutritious Lunch'), findsOneWidget);
      expect(find.text('Afternoon Snack'), findsOneWidget);

      // 4. Consumption indicators
      expect(find.text('Ate All'), findsWidgets);
      expect(find.text('Ate Most'), findsWidgets);

      // 5. Dietary information card
      expect(find.text('Dietary Information & Safety'), findsOneWidget);
      expect(find.textContaining('Peanut sensitivity'), findsOneWidget);

      // 6. Teacher Meal Notes
      expect(find.textContaining('Nethmi'), findsWidgets);
      expect(find.textContaining('fruit salad'), findsWidgets);

      // 7. Home Tips
      expect(find.text('SmartNest Home Tips'), findsOneWidget);
      expect(find.text('Rainbow on the Plate'), findsOneWidget);
    });

    testWidgets('Weekday selector changes active date smoothly', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: MealsNutritionOverviewScreen(showAppBarBackButton: true),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Select yesterday
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final yesterdaySelector = find.byKey(ValueKey('day_selector_${yesterday.day}'));
      await tester.tap(yesterdaySelector);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final expectedDateStr = DateFormat('MMMM d').format(yesterday);
      expect(find.text(expectedDateStr), findsOneWidget);
    });
  });
}
