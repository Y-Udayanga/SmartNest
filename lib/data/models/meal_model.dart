import 'package:flutter/material.dart';

enum MealType { breakfast, morningSnack, lunch, afternoonSnack }

enum MealConsumptionStatus {
  all,
  most,
  some,
  none,
  notRecorded,
}

// Backward-compatibility alias
typedef IntakeAmount = MealConsumptionStatus;

class MealRecord {
  final String id;
  final String childId;
  final DateTime date;
  final MealType mealType;
  final String time;
  final List<String> foodItems;
  final String foodDescription;
  final String? imageReference;
  final String illustrationEmoji;
  final MealConsumptionStatus consumptionStatus;
  final String? teacherNote;
  final int waterIntakeMl;
  final List<String> foodGroups; // Grains, Vegetables, Fruits, Protein, Dairy

  const MealRecord({
    required this.id,
    required this.childId,
    required this.date,
    required this.mealType,
    required this.time,
    required this.foodItems,
    this.foodDescription = '',
    this.imageReference,
    this.illustrationEmoji = '🥗',
    required this.consumptionStatus,
    this.teacherNote,
    this.waterIntakeMl = 0,
    this.foodGroups = const ['Grains', 'Vegetables', 'Fruits', 'Protein'],
  });

  // Backward-compatibility getters
  List<String> get menuItems => foodItems;
  MealConsumptionStatus get intake => consumptionStatus;
  String get notes => teacherNote ?? '';
  String get servingTime => time;
  String get intakeDescription => consumptionDescription;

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

  String get consumptionLabel {
    switch (consumptionStatus) {
      case MealConsumptionStatus.all:
        return 'Ate All';
      case MealConsumptionStatus.most:
        return 'Ate Most';
      case MealConsumptionStatus.some:
        return 'Ate Some';
      case MealConsumptionStatus.none:
        return 'None / Untouched';
      case MealConsumptionStatus.notRecorded:
        return 'Not Recorded';
    }
  }

  String get consumptionDescription {
    switch (consumptionStatus) {
      case MealConsumptionStatus.all:
        return 'Finished entire portion (100%)';
      case MealConsumptionStatus.most:
        return 'Ate most of portion (~75%)';
      case MealConsumptionStatus.some:
        return 'Ate about half portion (~50%)';
      case MealConsumptionStatus.none:
        return 'Did not eat or barely tasted';
      case MealConsumptionStatus.notRecorded:
        return 'Menu scheduled / awaiting teacher log';
    }
  }

  IconData get consumptionIcon {
    switch (consumptionStatus) {
      case MealConsumptionStatus.all:
        return Icons.check_circle_rounded;
      case MealConsumptionStatus.most:
        return Icons.thumb_up_alt_rounded;
      case MealConsumptionStatus.some:
        return Icons.pie_chart_rounded;
      case MealConsumptionStatus.none:
        return Icons.remove_circle_outline_rounded;
      case MealConsumptionStatus.notRecorded:
        return Icons.schedule_rounded;
    }
  }

  Color get consumptionColor {
    switch (consumptionStatus) {
      case MealConsumptionStatus.all:
        return const Color(0xFF2E7D32); // Green
      case MealConsumptionStatus.most:
        return const Color(0xFF0288D1); // Blue
      case MealConsumptionStatus.some:
        return const Color(0xFFE65100); // Orange
      case MealConsumptionStatus.none:
        return const Color(0xFFD32F2F); // Red
      case MealConsumptionStatus.notRecorded:
        return const Color(0xFF757575); // Neutral Gray
    }
  }

  Color get consumptionBgColor {
    switch (consumptionStatus) {
      case MealConsumptionStatus.all:
        return const Color(0xFFE8F5E9);
      case MealConsumptionStatus.most:
        return const Color(0xFFE1F5FE);
      case MealConsumptionStatus.some:
        return const Color(0xFFFFF3E0);
      case MealConsumptionStatus.none:
        return const Color(0xFFFFEBEE);
      case MealConsumptionStatus.notRecorded:
        return const Color(0xFFF5F5F5);
    }
  }

  Color get consumptionBorderColor {
    switch (consumptionStatus) {
      case MealConsumptionStatus.all:
        return const Color(0xFFA5D6A7);
      case MealConsumptionStatus.most:
        return const Color(0xFF81D4FA);
      case MealConsumptionStatus.some:
        return const Color(0xFFFFCC80);
      case MealConsumptionStatus.none:
        return const Color(0xFFFFCDD2);
      case MealConsumptionStatus.notRecorded:
        return const Color(0xFFE0E0E0);
    }
  }
}

class DailyNutritionSummary {
  final DateTime date;
  final String childId;
  final int totalWaterMl;
  final List<String> fruitsAndVegetables;
  final List<String> foodGroupsOffered;
  final String eatingObservations;
  final int mealsCount;
  final String overallAppetite;

  const DailyNutritionSummary({
    required this.date,
    required this.childId,
    required this.totalWaterMl,
    required this.fruitsAndVegetables,
    required this.foodGroupsOffered,
    required this.eatingObservations,
    required this.mealsCount,
    required this.overallAppetite,
  });
}

class DietaryProfile {
  final List<String> allergies;
  final List<String> dietaryRestrictions;
  final List<String> foodPreferences;

  const DietaryProfile({
    required this.allergies,
    required this.dietaryRestrictions,
    required this.foodPreferences,
  });
}

class TeacherMealObservation {
  final String teacherName;
  final String teacherRole;
  final String teacherAvatarEmoji;
  final DateTime date;
  final String comment;

  const TeacherMealObservation({
    required this.teacherName,
    this.teacherRole = 'Lead Preschool Educator',
    required this.teacherAvatarEmoji,
    required this.date,
    required this.comment,
  });
}

class HomeNutritionTip {
  final String id;
  final String title;
  final String description;
  final String emoji;
  final String category;

  const HomeNutritionTip({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.category,
  });
}
