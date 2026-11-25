import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/meal_model.dart';
import 'package:smartnest/features/parent/data/dashboard/parent_dashboard_codec.dart';
import 'package:smartnest/features/parent/data/meals/parent_meal_codec.dart';
import 'package:smartnest/features/parent/data/meals/parent_meal_controller.dart';
import 'package:smartnest/features/parent/data/meals/parent_meal_gateway.dart';
import 'package:smartnest/features/parent/data/models/parent_dashboard_subject.dart';
import 'package:smartnest/features/parent/data/models/parent_directory_record.dart';
import 'package:smartnest/features/parent/data/repositories/firebase_parent_repository.dart';
import 'package:smartnest/features/parent/data/sources/directory_read.dart';
import 'package:smartnest/features/parent/presentation/screens/meals_nutrition_overview_screen.dart';
import 'package:smartnest/features/parent/presentation/session/parent_child_scope.dart';

import 'support/memory_parent_directory.dart';

const _amayaId = 'stu_amaya';
const _kaelId = 'stu_kael';
const _noahId = 'stu_noah';
const _parentA = 'parent_a';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryParentMealGateway gateway;
  late ParentMealController controller;

  setUp(() {
    ParentChildSessionBinding.debugReset();
    gateway = MemoryParentMealGateway();
    controller = ParentMealController(
      gateway: gateway,
      authSession: FakeParentAuthSession(uid: _parentA),
    );
  });

  tearDown(() {
    controller.dispose();
    ParentChildSessionBinding.debugReset();
  });

  test('published meals stay on the selected child and day', () {
    final today = DateTime(2026, 11, 12);
    controller.watchMeals(_subject(_amayaId), today, mealType: MealType.lunch);
    gateway.emit([
      _log(_amayaId, today, MealType.lunch, items: const ['Rice']),
      _log(_amayaId, today, MealType.breakfast, items: const ['Oats']),
      _log(_noahId, today, MealType.lunch, items: const ['Noah pasta']),
      _log(
        _amayaId,
        DateTime(2026, 11, 11),
        MealType.lunch,
        items: const ['Yesterday soup'],
      ),
    ]);

    expect(controller.snapshot.isReady, isTrue);
    expect(controller.snapshot.meals, hasLength(1));
    expect(controller.snapshot.meals.single.record.foodItems, ['Rice']);
    expect(gateway.days.single, '2026-11-12');
    expect(gateway.mealTypes.single, MealType.lunch);
    expect(gateway.subjects.single.studentId, _amayaId);
  });

  test('switching child and date clears the previous meals', () {
    final today = DateTime(2026, 11, 12);
    controller.watchMeals(_subject(_amayaId), today);
    gateway.emit([
      _log(_amayaId, today, MealType.breakfast, items: const ['Oats']),
    ]);
    expect(controller.snapshot.meals.single.record.foodItems, ['Oats']);

    controller.watchMeals(_subject(_kaelId), DateTime(2026, 11, 11));
    expect(controller.snapshot.isLoading, isTrue);
    expect(controller.snapshot.meals, isEmpty);
    expect(gateway.subjects.last.studentId, _kaelId);
    expect(gateway.days.last, '2026-11-11');
    expect(gateway.mealTypes.last, isNull);
  });

  test('decoder keeps published fields and does not infer intake', () {
    const day = '2026-11-12';
    final published = decodeParentMeal(
      document: const ParentDashboardDocument(
        id: 'meal_1',
        data: {
          'publicationStatus': 'published',
          'studentId': _amayaId,
          'nurseryId': 'nursery_a',
          'date': day,
          'mealType': 'lunch',
          'foodItems': ['Banana slices'],
          'imageReference': null,
          'teacherNote': 'Finished the whole bowl and drank 900ml',
          'consumptionStatus': 'finished everything',
          'waterIntakeMl': '900',
        },
      ),
      studentId: _amayaId,
      nurseryId: 'nursery_a',
      day: day,
    );
    expect(published, isNotNull);
    expect(published!.record.imageReference, isNull);
    expect(
      published.record.consumptionStatus,
      MealConsumptionStatus.notRecorded,
    );
    expect(published.record.waterIntakeMl, 0);
    expect(published.produce, isEmpty);
    expect(published.record.foodGroups, isEmpty);

    final summary = parentPublishedMealSummary(
      date: DateTime(2026, 11, 12),
      childId: _amayaId,
      meals: [published],
    );
    expect(summary.totalWaterMl, 0);
    expect(summary.fruitsAndVegetables, isEmpty);
    expect(summary.overallAppetite, 'Not calculated');
    expect(summary.eatingObservations, isNot(contains('High Appetite')));

    expect(
      decodeParentMeal(
        document: const ParentDashboardDocument(
          id: 'draft',
          data: {
            'publicationStatus': 'draft',
            'studentId': _amayaId,
            'nurseryId': 'nursery_a',
            'date': day,
            'mealType': 'lunch',
            'foodItems': ['Staff draft'],
          },
        ),
        studentId: _amayaId,
        nurseryId: 'nursery_a',
        day: day,
      ),
      isNull,
    );
    expect(
      decodeParentMeal(
        document: const ParentDashboardDocument(
          id: 'other',
          data: {
            'publicationStatus': 'published',
            'studentId': _noahId,
            'nurseryId': 'nursery_a',
            'date': day,
            'mealType': 'lunch',
            'allergies': ['Shellfish'],
          },
        ),
        studentId: _amayaId,
        nurseryId: 'nursery_a',
        day: day,
      ),
      isNull,
    );
    expect(parentMealImageReference('https://cdn.example/meal.jpg'), isNotNull);
    expect(parentMealImageReference('file://private.jpg'), isNull);

    final diet = parentDietFromProfile(const {
      'allergies': ['Peanut sensitivity (mild)'],
      'dietaryRestrictions': ['Halal / No Pork'],
    });
    expect(diet.allergies, ['Peanut sensitivity (mild)']);
    expect(diet.dietaryRestrictions, ['Halal / No Pork']);
    expect(diet.foodPreferences, ['Not recorded']);
    expect(parentDietFromProfile(const {'allergies': <String>[]}).allergies, [
      'Not recorded',
    ]);
  });

  test('meal queries are read-only, dated, and published', () {
    final source = File(
      'lib/features/parent/data/meals/firestore_parent_meal_gateway.dart',
    ).readAsStringSync();
    final rules = File('docs/backend/parent/firestore.rules.parent.proposal')
        .readAsStringSync();

    expect(source.contains("collection('meals')"), isTrue);
    expect(source.contains(".where('studentId'"), isTrue);
    expect(source.contains(".where('date', isEqualTo: day)"), isTrue);
    expect(source.contains("isEqualTo: 'published'"), isTrue);
    expect(source.contains("'mealType'"), isTrue);
    expect(source.contains('parentMealTypeName(mealType)'), isTrue);
    expect(source.contains('.limit(parentMealReadLimit)'), isTrue);
    expect(source.contains('.set('), isFalse);
    expect(source.contains('.update('), isFalse);
    expect(source.contains('.delete('), isFalse);
    expect(rules.contains('match /meals/{mealId}'), isTrue);
    expect(rules.contains("publicationStatus == 'published'"), isTrue);
    expect(rules.contains('guardianUids'), isTrue);
    final mealsRule = rules.split('match /meals/{mealId}').last;
    expect(mealsRule.contains('allow write: if false'), isTrue);
  });

  testWidgets(
    'meal day shows null photos, diet restrictions, and hides another family',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final repository = await _repository();
      addTearDown(repository.dispose);
      final today = DateTime.now();
      final yesterday = DateTime(today.year, today.month, today.day - 1);

      await tester.pumpWidget(
        MaterialApp(
          home: ParentChildScope(
            repository: repository,
            child: MealsNutritionOverviewScreen(meals: controller),
          ),
        ),
      );
      expect(find.byKey(const Key('parent_meals_loading')), findsOneWidget);

      gateway.emit([
        _log(
          _amayaId,
          today,
          MealType.lunch,
          items: const ['Steamed rice'],
          note: 'Tried the rice',
        ),
        _log(
          _amayaId,
          today,
          MealType.breakfast,
          items: const ['Oats'],
          image: 'https://cdn.example/oats.jpg',
          status: MealConsumptionStatus.most,
        ),
        _log(_noahId, today, MealType.lunch, items: const ['Noah pasta']),
      ]);
      await tester.pump();

      expect(find.text('Steamed rice'), findsOneWidget);
      expect(find.text('Noah pasta'), findsNothing);
      expect(find.text('No meal photo'), findsOneWidget);
      expect(find.byKey(const Key('parent_meal_image')), findsOneWidget);
      expect(find.text('Peanut sensitivity (mild)'), findsOneWidget);
      expect(find.text('Halal / No Pork'), findsOneWidget);
      expect(find.textContaining('Shellfish'), findsNothing);
      expect(find.textContaining('Lactose'), findsNothing);
      expect(find.text('Not Recorded'), findsWidgets);
      expect(find.textContaining('fruit salad'), findsNothing);
      expect(find.text('710 ml'), findsNothing);
      expect(find.textContaining('Tried the rice'), findsWidgets);

      await tester.ensureVisible(
        find.byKey(ValueKey('day_selector_${yesterday.day}')),
      );
      await tester.tap(find.byKey(ValueKey('day_selector_${yesterday.day}')));
      await tester.pump();
      expect(find.byKey(const Key('parent_meals_loading')), findsOneWidget);
      expect(find.text('Steamed rice'), findsNothing);

      gateway.emit([
        _log(
          _amayaId,
          yesterday,
          MealType.lunch,
          items: const ['Yesterday soup'],
        ),
      ]);
      await tester.pump();
      expect(find.text('Yesterday soup'), findsOneWidget);
      expect(find.text('Steamed rice'), findsNothing);

      gateway.deny();
      await tester.pump();
      expect(find.byKey(const Key('parent_meals_denied')), findsOneWidget);
      expect(find.text('Peanut sensitivity (mild)'), findsNothing);
      expect(find.text('Yesterday soup'), findsNothing);
    },
  );
}

Future<FirebaseParentRepository> _repository() async {
  final repository = FirebaseParentRepository(
    gateway: MemoryParentDirectory(
      users: {
        _parentA: const ParentUserRecord(
          uid: _parentA,
          nurseryId: 'nursery_a',
          fullName: 'Mrs. Perera',
          linkedStudentIds: [_amayaId, _kaelId],
        ),
      },
      students: {
        _amayaId: studentRecord(
          id: _amayaId,
          guardianUids: const [_parentA],
          fullName: 'Amaya Perera',
          profile: const {
            'allergies': ['Peanut sensitivity (mild)'],
            'dietaryRestrictions': ['Halal / No Pork'],
            'foodPreferences': ['Pumpkin dhal'],
          },
        ),
        _kaelId: studentRecord(
          id: _kaelId,
          guardianUids: const [_parentA],
          fullName: 'Kael Perera',
          classroomId: 'class_sprouts',
          profile: const {
            'allergies': ['Shellfish'],
            'dietaryRestrictions': ['Lactose sensitive'],
          },
        ),
      },
    ),
    authSession: FakeParentAuthSession(uid: _parentA),
  );
  await repository.loadAuthorizedChildren();
  return repository;
}

ParentDashboardSubject _subject(String studentId) {
  return ParentDashboardSubject(
    studentId: studentId,
    nurseryId: 'nursery_a',
    classroomId: 'class_explorers',
  );
}

ParentMealLog _log(
  String childId,
  DateTime date,
  MealType type, {
  required List<String> items,
  String? note,
  String? image,
  MealConsumptionStatus status = MealConsumptionStatus.notRecorded,
}) {
  return ParentMealLog(
    record: MealRecord(
      id: '$childId-${parentDashboardDayKey(date)}-${type.name}',
      childId: childId,
      date: DateTime(date.year, date.month, date.day),
      mealType: type,
      time: '12:15 PM',
      foodItems: items,
      imageReference: image,
      consumptionStatus: status,
      teacherNote: note,
      foodGroups: const [],
    ),
  );
}

class MemoryParentMealGateway implements ParentMealGateway {
  final _lane = _Lane<List<ParentMealLog>>();
  final List<ParentDashboardSubject> subjects = [];
  final List<String> days = [];
  final List<MealType?> mealTypes = [];

  void emit(List<ParentMealLog> meals) {
    _lane.emit(DirectoryHit(meals));
  }

  void deny() {
    _lane.emit(const DirectoryDenied());
  }

  @override
  Stream<DirectoryRead<List<ParentMealLog>>> watchMeals({
    required ParentDashboardSubject subject,
    required String day,
    MealType? mealType,
  }) {
    subjects.add(subject);
    days.add(day);
    mealTypes.add(mealType);
    return _lane.open();
  }
}

class _Lane<T> {
  StreamController<DirectoryRead<T>>? active;

  Stream<DirectoryRead<T>> open() {
    late StreamController<DirectoryRead<T>> controller;
    controller = StreamController<DirectoryRead<T>>(
      sync: true,
      onListen: () {
        active?.close();
        active = controller;
      },
      onCancel: () {
        if (identical(active, controller)) active = null;
      },
    );
    return controller.stream;
  }

  void emit(DirectoryRead<T> value) {
    final current = active;
    if (current == null || current.isClosed) {
      throw StateError('No meal listener');
    }
    current.add(value);
  }
}
