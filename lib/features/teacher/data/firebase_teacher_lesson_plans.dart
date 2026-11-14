import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import '../../../data/models/lesson_plan_model.dart';
import 'firebase_daily_activity_repository.dart';
import 'firebase_teacher_repository.dart';
import 'firestore_daily_activity_gateway.dart';

typedef TeacherLesson = ({LessonPlanModel plan, int revision});

abstract interface class TeacherLessonPlans {
  Stream<List<TeacherLesson>> watch();
  String newId();
  Future<void> save(LessonPlanModel plan, int revision);
  Future<void> duplicate(String sourceId, String newId);
  Future<void> complete(TeacherLesson lesson);
  Future<void> cancel(TeacherLesson lesson);
  Future<void> importApproved({
    required String id,
    required String aiResultId,
    required DateTime startsAt,
    required DateTime endsAt,
  });
}

final _lessonClock = DateFormat('hh:mm a', 'en_US');

DateTime lessonPlanInstant(DateTime day, String time) {
  final parsed = DateFormat('h:mm a', 'en_US').parseStrict(time);
  return dailyActivityInstant(day, parsed.hour, parsed.minute);
}

TeacherLesson decodeTeacherLesson(
  String id,
  Map<String, dynamic> data,
  String classroomName,
) {
  final start = dailyActivityWallTime((data['startsAt'] as Timestamp).toDate());
  final end = dailyActivityWallTime((data['endsAt'] as Timestamp).toDate());
  final category = data['category'] as String;
  return (
    revision: data['revision'] as int,
    plan: LessonPlanModel(
      id: id,
      title: data['title'] as String,
      classroomId: data['classId'] as String,
      classroomName: classroomName,
      date: DateTime(start.year, start.month, start.day),
      startTime: _lessonClock.format(start),
      endTime: _lessonClock.format(end),
      category: category,
      theme: data['theme'] as String,
      objectives: List<String>.from(data['learningGoals'] as List),
      materials: List<String>.from(data['materials'] as List),
      teachingMethod: data['teachingMethod'] as String,
      stepActivities: List<String>.from(data['stepActivities'] as List),
      teacherNotes: data['teacherNotes'] as String,
      planStatus: LessonPlanStatus.values.byName(data['status'] as String),
      estimatedDurationMinutes: end.difference(start).inMinutes,
      iconEmoji: LessonPlanCategoryInfo.getCategoryInfo(category).emoji,
    ),
  );
}

class FirebaseTeacherLessonPlans implements TeacherLessonPlans {
  const FirebaseTeacherLessonPlans(
    this._auth,
    this._firestore,
    this._callable,
    this._teacher,
    this._classId,
    this._classroomName,
  );

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final Uri _callable;
  final TeacherIdentity _teacher;
  final String _classId;
  final String _classroomName;

  CollectionReference<Map<String, dynamic>> get _plans =>
      _firestore.collection('lesson_plans');

  @override
  String newId() => _plans.doc().id;

  @override
  Stream<List<TeacherLesson>> watch() => _plans
      .where('nurseryId', isEqualTo: _teacher.nurseryId)
      .where('classId', isEqualTo: _classId)
      .where('teacherUid', isEqualTo: _teacher.uid)
      .snapshots(includeMetadataChanges: true)
      .where(
        (snapshot) =>
            !snapshot.metadata.isFromCache &&
            !snapshot.metadata.hasPendingWrites,
      )
      .map(
        (snapshot) => [
          for (final doc in snapshot.docs)
            decodeTeacherLesson(doc.id, doc.data(), _classroomName),
        ],
      );

  Future<void> _send(
    String action,
    String id,
    int revision, [
    Map<String, Object> extra = const {},
  ]) => callTeacherMutation(
    _auth,
    _callable,
    {
      'action': action,
      'id': id,
      'revision': revision,
      'classId': _classId,
      ...extra,
    },
    expectedUid: _teacher.uid,
    plugin: 'lesson_plan',
  );

  @override
  Future<void> save(LessonPlanModel plan, int revision) async {
    final start = lessonPlanInstant(plan.date, plan.startTime);
    final end = lessonPlanInstant(plan.date, plan.endTime);
    if (!end.isAfter(start)) {
      throw const FormatException('Choose an end time after the start time.');
    }
    await _send('save', plan.id, revision, {
      'record': {
        'title': plan.title,
        'category': plan.category,
        'theme': plan.theme,
        'learningGoals': plan.objectives,
        'materials': plan.materials,
        'teachingMethod': plan.teachingMethod,
        'stepActivities': plan.stepActivities,
        'teacherNotes': plan.teacherNotes,
        'status': plan.planStatus.name,
        'startsAt': start.millisecondsSinceEpoch,
        'endsAt': end.millisecondsSinceEpoch,
      },
    });
  }

  @override
  Future<void> duplicate(String sourceId, String newId) =>
      _send('duplicate', newId, 0, {'sourceId': sourceId});

  @override
  Future<void> complete(TeacherLesson lesson) =>
      _send('complete', lesson.plan.id, lesson.revision);

  @override
  Future<void> cancel(TeacherLesson lesson) =>
      _send('cancel', lesson.plan.id, lesson.revision);

  @override
  Future<void> importApproved({
    required String id,
    required String aiResultId,
    required DateTime startsAt,
    required DateTime endsAt,
  }) => _send('importApproved', id, 0, {
    'aiResultId': aiResultId,
    'record': {
      'startsAt': startsAt.millisecondsSinceEpoch,
      'endsAt': endsAt.millisecondsSinceEpoch,
    },
  });
}
