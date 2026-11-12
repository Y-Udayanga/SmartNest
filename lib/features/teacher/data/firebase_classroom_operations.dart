import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import '../../../data/models/classroom_activity_model.dart';
import '../../../data/models/meal_model.dart';
import 'firebase_daily_activity_repository.dart';
import 'firebase_teacher_lesson_plans.dart';
import 'firebase_teacher_repository.dart';
import 'firestore_daily_activity_gateway.dart';

typedef ClassroomPlan = ({
  PlannedClassroomActivity plan,
  int revision,
  String? dailyActivityId,
});
typedef ClassroomMeal = ({
  MealRecord meal,
  String dietNotes,
  bool published,
  int revision,
});

String classroomMealDate(DateTime date) =>
    DateFormat('yyyy-MM-dd', 'en_US').format(date);

MealRecord decodeClassroomMeal(String id, Map<String, dynamic> data) =>
    MealRecord(
      id: id,
      childId: data['studentId'] as String,
      date: DateTime.parse(data['date'] as String),
      mealType: MealType.values.byName(data['mealType'] as String),
      time: data['time'] as String,
      foodItems: List<String>.from(data['foodItems'] as List),
      consumptionStatus: MealConsumptionStatus.values.byName(
        data['consumptionStatus'] as String,
      ),
      teacherNote: data['parentNote'] as String?,
      foodGroups: const [],
    );

abstract interface class ClassroomOperations {
  Stream<List<ClassroomPlan>> watchPlans();
  Future<Map<String, String>> loadLessons();
  Future<List<ClassroomMeal>> loadMeals(String studentId, DateTime date);
  String newId();
  Future<void> savePlan(PlannedClassroomActivity plan, int revision);
  Future<void> checkItem(
    ClassroomPlan plan,
    ActivityChecklistItem item,
    bool checked,
  );
  Future<void> recordActivity(ClassroomPlan plan);
  Future<void> cancelPlan(ClassroomPlan plan);
  Future<void> saveMeal(
    MealRecord meal,
    String dietNotes,
    bool published,
    int revision,
  );
}

class FirebaseClassroomOperations implements ClassroomOperations {
  const FirebaseClassroomOperations(
    this._auth,
    this._db,
    this._callable,
    this._identity,
    this._classId,
    this._classroomName,
  );

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final Uri _callable;
  final TeacherIdentity _identity;
  final String _classId;
  final String _classroomName;

  Query<Map<String, dynamic>> _classRecords(String collection) => _db
      .collection(collection)
      .where('nurseryId', isEqualTo: _identity.nurseryId)
      .where('classId', isEqualTo: _classId);

  Query<Map<String, dynamic>> _ownRecords(String collection) =>
      _classRecords(collection).where('teacherUid', isEqualTo: _identity.uid);

  @override
  String newId() => _db.collection('classroom_activities').doc().id;

  @override
  Stream<List<ClassroomPlan>> watchPlans() =>
      _ownRecords('classroom_activities')
          .snapshots(includeMetadataChanges: true)
          .where(
            (snapshot) =>
                !snapshot.metadata.isFromCache &&
                !snapshot.metadata.hasPendingWrites,
          )
          .map((snapshot) {
            final plans = [
              for (final doc in snapshot.docs) _decodePlan(doc.id, doc.data()),
            ];
            plans.sort(
              (a, b) =>
                  lessonPlanInstant(
                    a.plan.scheduledDate,
                    a.plan.startTime,
                  ).compareTo(
                    lessonPlanInstant(b.plan.scheduledDate, b.plan.startTime),
                  ),
            );
            return plans;
          });

  ClassroomPlan _decodePlan(String id, Map<String, dynamic> data) {
    final start = dailyActivityWallTime(
      (data['startsAt'] as Timestamp).toDate(),
    );
    final end = dailyActivityWallTime((data['endsAt'] as Timestamp).toDate());
    final clock = DateFormat('hh:mm a', 'en_US');
    return (
      revision: data['revision'] as int,
      dailyActivityId: data['dailyActivityId'] as String?,
      plan: PlannedClassroomActivity(
        id: id,
        classroomId: _classId,
        classroomName: _classroomName,
        lessonPlanId: data['lessonPlanId'] as String?,
        title: data['title'] as String,
        description: data['description'] as String,
        category: data['category'] as String,
        scheduledDate: DateTime(start.year, start.month, start.day),
        startTime: clock.format(start),
        endTime: clock.format(end),
        durationMinutes: end.difference(start).inMinutes,
        assignedTeacher: _identity.uid,
        studentGroup: 'Classroom',
        status: switch (data['status']) {
          'recorded' => PlannedActivityStatus.completed,
          'cancelled' => PlannedActivityStatus.cancelled,
          _ => PlannedActivityStatus.upcoming,
        },
        learningObjectives: List<String>.from(
          data['learningObjectives'] as List,
        ),
        materialsRequired: data['materialsUsed'] as String,
        preparationChecklist: [
          for (final item
              in (data['checklist'] as List).cast<Map<String, dynamic>>())
            ActivityChecklistItem(
              id: item['id'] as String,
              label: item['label'] as String,
              isCompleted: item['checked'] as bool,
            ),
        ],
        createdAt: (data['createdAt'] as Timestamp).toDate(),
        updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      ),
    );
  }

  @override
  Future<Map<String, String>> loadLessons() async {
    final snapshot = await _ownRecords('lesson_plans')
        .get(const GetOptions(source: Source.server));
    return {
      for (final doc in snapshot.docs)
        if (doc.data()['status'] != 'cancelled')
          doc.id: doc.data()['title'] as String,
    };
  }

  @override
  Future<List<ClassroomMeal>> loadMeals(String studentId, DateTime date) async {
    final snapshot = await _classRecords('meals')
        .where('studentId', isEqualTo: studentId)
        .where('date', isEqualTo: classroomMealDate(date))
        .get(const GetOptions(source: Source.server));
    return [
      for (final doc in snapshot.docs)
        (
          meal: decodeClassroomMeal(doc.id, doc.data()),
          dietNotes: doc.data()['dietNotes'] as String,
          published: doc.data()['publicationStatus'] == 'published',
          revision: doc.data()['revision'] as int,
        ),
    ];
  }

  Future<void> _send(
    String action,
    int revision, {
    String? id,
    Map<String, Object?>? record,
  }) => callTeacherMutation(
    _auth,
    _callable,
    {
      'action': action,
      'classId': _classId,
      'revision': revision,
      'id': ?id,
      'record': ?record,
    },
    expectedUid: _identity.uid,
    plugin: 'classroom_operations',
  );

  @override
  Future<void> savePlan(PlannedClassroomActivity plan, int revision) => _send(
    'savePlan',
    revision,
    id: plan.id,
    record: {
      'title': plan.title,
      'description': plan.description,
      'category': plan.category,
      'startsAt': lessonPlanInstant(
        plan.scheduledDate,
        plan.startTime,
      ).millisecondsSinceEpoch,
      'endsAt': lessonPlanInstant(
        plan.scheduledDate,
        plan.endTime,
      ).millisecondsSinceEpoch,
      'lessonPlanId': plan.lessonPlanId,
      'learningObjectives': plan.learningObjectives,
      'materialsUsed': plan.materialsRequired,
      'checklist': [
        for (final item in plan.preparationChecklist)
          {'id': item.id, 'label': item.label},
      ],
    },
  );

  @override
  Future<void> checkItem(
    ClassroomPlan plan,
    ActivityChecklistItem item,
    bool checked,
  ) => _send(
    'checkItem',
    plan.revision,
    id: plan.plan.id,
    record: {
      'itemId': item.id,
      'expected': item.isCompleted,
      'checked': checked,
    },
  );

  @override
  Future<void> recordActivity(ClassroomPlan plan) =>
      _send('recordActivity', plan.revision, id: plan.plan.id);

  @override
  Future<void> cancelPlan(ClassroomPlan plan) =>
      _send('cancelPlan', plan.revision, id: plan.plan.id);

  @override
  Future<void> saveMeal(
    MealRecord meal,
    String dietNotes,
    bool published,
    int revision,
  ) => _send(
    'saveMeal',
    revision,
    record: {
      'studentId': meal.childId,
      'date': classroomMealDate(meal.date),
      'mealType': meal.mealType.name,
      'time': meal.time,
      'foodItems': meal.foodItems,
      'consumptionStatus': meal.consumptionStatus.name,
      'dietNotes': dietNotes,
      'parentNote': meal.teacherNote ?? '',
      'publicationStatus': published ? 'published' : 'draft',
    },
  );
}

class FirestoreParentMealTimeline {
  const FirestoreParentMealTimeline(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Future<List<MealRecord>> loadForDate(String studentId, DateTime date) async {
    final user = _auth.currentUser;
    final claims = (await user?.getIdTokenResult())?.claims;
    final nurseryId = claims?['nurseryId'];
    if (user == null ||
        claims?['role'] != 'parent' ||
        nurseryId is! String ||
        _auth.currentUser?.uid != user.uid) {
      throw FirebaseException(
        plugin: 'meal_timeline',
        code: 'permission-denied',
      );
    }
    final snapshot = await _db
        .collection('students')
        .doc(studentId)
        .collection('meal_timeline')
        .where('nurseryId', isEqualTo: nurseryId)
        .where('date', isEqualTo: classroomMealDate(date))
        .get(const GetOptions(source: Source.server));
    if (_auth.currentUser?.uid != user.uid) {
      throw FirebaseException(
        plugin: 'meal_timeline',
        code: 'permission-denied',
      );
    }
    final meals = [
      for (final doc in snapshot.docs) decodeClassroomMeal(doc.id, doc.data()),
    ];
    meals.sort((a, b) => a.time.compareTo(b.time));
    return meals;
  }
}
