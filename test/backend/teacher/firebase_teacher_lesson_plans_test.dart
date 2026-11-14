import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/classroom_model.dart';
import 'package:smartnest/data/models/lesson_plan_model.dart';
import 'package:smartnest/features/teacher/data/firebase_teacher_lesson_plans.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_lesson_plans_screen.dart';

const room = ClassroomModel(
  id: 'lesson-class',
  name: 'Fixture Classroom',
  ageGroup: '',
  roomNumber: '',
  totalCapacity: 0,
  leadTeacherId: 'teacher',
  leadTeacherName: '',
  assistantTeacherName: '',
);

TeacherLesson sampleLesson() => decodeTeacherLesson('lesson-id', {
  'classId': room.id,
  'title': 'Story circle',
  'category': 'Language',
  'theme': 'Stories',
  'learningGoals': ['Retell a story'],
  'materials': ['Picture book'],
  'teachingMethod': 'Read aloud',
  'stepActivities': ['Turn pages'],
  'teacherNotes': '',
  'status': 'planned',
  'revision': 3,
  'startsAt': Timestamp.fromDate(DateTime.utc(2025, 1, 1, 3, 37)),
  'endsAt': Timestamp.fromDate(DateTime.utc(2025, 1, 1, 4, 23)),
}, room.name);

void main() {
  test('maps stored times and materials into the lesson planner', () {
    final lesson = sampleLesson();
    final plan = lesson.plan;
    expect(lesson.revision, 3);
    expect(plan.id, 'lesson-id');
    expect(plan.classroomId, room.id);
    expect(plan.startTime, '09:07 AM');
    expect(plan.endTime, '09:53 AM');
    expect(plan.estimatedDurationMinutes, 46);
    expect(plan.objectives, ['Retell a story']);
    expect(plan.materials, ['Picture book']);
    expect(plan.planStatus, LessonPlanStatus.planned);
    expect(
      lessonPlanInstant(plan.date, plan.startTime),
      DateTime.utc(2025, 1, 1, 3, 37),
    );
    expect(
      () => lessonPlanInstant(plan.date, '09:88 AM'),
      throwsFormatException,
    );
  });

  testWidgets('live lesson completion uses the displayed record revision', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _LessonRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherLessonPlansScreen(
          livePlans: repository,
          liveClassroom: room,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('All Lessons'));
    await tester.pumpAndSettle();
    expect(find.text('Story circle'), findsOneWidget);
    await tester.tap(find.byTooltip('Lesson Actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark Completed'));
    await tester.pumpAndSettle();
    expect(repository.completed, isEmpty);
    await tester.tap(find.widgetWithText(FilledButton, 'Mark Completed'));
    await tester.pumpAndSettle();
    expect(repository.completed.single.plan.id, 'lesson-id');
    expect(repository.completed.single.revision, 3);
  });
}

class _LessonRepository implements TeacherLessonPlans {
  final completed = <TeacherLesson>[];

  @override
  Stream<List<TeacherLesson>> watch() => Stream.value([sampleLesson()]);

  @override
  Future<void> complete(TeacherLesson lesson) async {
    completed.add(lesson);
  }

  @override
  Future<void> cancel(TeacherLesson lesson) => throw UnimplementedError();

  @override
  Future<void> duplicate(String sourceId, String newId) =>
      throw UnimplementedError();

  @override
  Future<void> importApproved({
    required String id,
    required String aiResultId,
    required DateTime startsAt,
    required DateTime endsAt,
  }) => throw UnimplementedError();

  @override
  String newId() => throw UnimplementedError();

  @override
  Future<void> save(LessonPlanModel plan, int revision) =>
      throw UnimplementedError();
}
