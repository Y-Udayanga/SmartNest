import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/child_model.dart';
import 'package:smartnest/data/models/classroom_activity_model.dart';
import 'package:smartnest/data/models/meal_model.dart';
import 'package:smartnest/features/teacher/data/firebase_classroom_operations.dart';
import 'package:smartnest/features/teacher/presentation/screens/firebase_classroom_operations_screen.dart';

const student = ChildModel(
  id: 'child-fixture',
  name: 'Fixture Student',
  age: 4,
  birthDate: '',
  className: 'Fixture Room',
  teacherName: '',
  nurseryName: '',
  avatarEmoji: '',
  bloodGroup: '',
  allergies: [],
  emergencyContact: '',
  parentName: '',
);

void main() {
  test('parent meal mapping uses the shared note and observed consumption', () {
    final meal = decodeClassroomMeal('meal-fixture', {
      'studentId': student.id,
      'date': '2025-03-04',
      'mealType': 'lunch',
      'time': '12:15',
      'foodItems': ['Rice'],
      'consumptionStatus': 'some',
      'parentNote': 'Tried the rice.',
      'dietNotes': 'Private',
    });
    expect(meal.date, DateTime(2025, 3, 4));
    expect(meal.consumptionStatus, MealConsumptionStatus.some);
    expect(meal.teacherNote, 'Tried the rice.');
    expect(meal.foodItems, ['Rice']);
  });

  testWidgets(
    'live planner opens the same ID after recording a classroom plan',
    (tester) async {
      final repository = _ClassroomRepository();
      final opened = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: FirebaseClassroomOperationsScreen(
            repository: repository,
            classId: 'class-a',
            classroomName: 'Fixture Room',
            students: [student],
            onBack: () {},
            openDailyActivity: (_, id) async {
              opened.add(id);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create Daily Draft'));
      await tester.pumpAndSettle();
      expect(repository.handoffs, [('plan-fixture', 4)]);
      expect(opened, ['plan-fixture']);
    },
  );
}

class _ClassroomRepository implements ClassroomOperations {
  final handoffs = <(String, int)>[];

  @override
  Stream<List<ClassroomPlan>> watchPlans() => Stream.value([
    (
      plan: PlannedClassroomActivity(
        id: 'plan-fixture',
        classroomId: 'class-a',
        classroomName: 'Fixture Room',
        title: 'Paper shapes',
        description: 'Sort cutout shapes',
        category: 'Learning',
        scheduledDate: DateTime(2025, 3, 4),
        startTime: '09:00 AM',
        endTime: '09:30 AM',
        durationMinutes: 30,
        createdAt: DateTime(2025),
        updatedAt: DateTime(2025),
      ),
      revision: 4,
      dailyActivityId: null,
    ),
  ]);

  @override
  Future<void> recordActivity(ClassroomPlan plan) async {
    handoffs.add((plan.plan.id, plan.revision));
  }

  @override
  Future<List<ClassroomMeal>> loadMeals(
    String studentId,
    DateTime date,
  ) async => [];

  @override
  Future<void> cancelPlan(ClassroomPlan plan) => throw UnimplementedError();

  @override
  Future<void> checkItem(
    ClassroomPlan plan,
    ActivityChecklistItem item,
    bool checked,
  ) => throw UnimplementedError();

  @override
  Future<Map<String, String>> loadLessons() => throw UnimplementedError();

  @override
  String newId() => throw UnimplementedError();

  @override
  Future<void> saveMeal(
    MealRecord meal,
    String dietNotes,
    bool published,
    int revision,
  ) => throw UnimplementedError();

  @override
  Future<void> savePlan(PlannedClassroomActivity plan, int revision) =>
      throw UnimplementedError();
}
