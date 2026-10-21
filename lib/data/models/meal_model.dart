enum MealType { breakfast, morningSnack, lunch, afternoonSnack }

enum IntakeAmount { allEaten, mostlyEaten, halfEaten, lightlyEaten }

class MealRecord {
  final String id;
  final String childId;
  final MealType mealType;
  final String time;
  final List<String> menuItems;
  final IntakeAmount intake;
  final String notes;
  final int waterIntakeMl;

  const MealRecord({
    required this.id,
    required this.childId,
    required this.mealType,
    required this.time,
    required this.menuItems,
    required this.intake,
    required this.notes,
    required this.waterIntakeMl,
  });

  String get mealName {
    switch (mealType) {
      case MealType.breakfast:
        return 'Breakfast';
      case MealType.morningSnack:
        return 'Morning Fruit Snack';
      case MealType.lunch:
        return 'Nutritious Lunch';
      case MealType.afternoonSnack:
        return 'Afternoon Snack';
    }
  }

  String get intakeDescription {
    switch (intake) {
      case IntakeAmount.allEaten:
        return 'Finished entire portion (100%)';
      case IntakeAmount.mostlyEaten:
        return 'Ate most of it (~75%)';
      case IntakeAmount.halfEaten:
        return 'Ate about half (~50%)';
      case IntakeAmount.lightlyEaten:
        return 'Ate lightly (~25%)';
    }
  }
}
