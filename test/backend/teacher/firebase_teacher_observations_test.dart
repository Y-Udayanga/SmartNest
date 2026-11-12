import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/child_model.dart';
import 'package:smartnest/data/models/child_observation_model.dart';
import 'package:smartnest/features/teacher/data/firebase_teacher_observations.dart';
import 'package:smartnest/features/teacher/presentation/screens/firebase_teacher_observations_screen.dart';

const fixtureStudent = ChildModel(
  id: 'student-1',
  name: 'Fixture Student',
  age: 4,
  birthDate: '',
  className: 'Fixture Class',
  teacherName: '',
  nurseryName: '',
  avatarEmoji: '',
  bloodGroup: '',
  allergies: [],
  emergencyContact: '',
  parentName: '',
);

void main() {
  final date = DateTime(2025, 3, 5);
  TeacherObservation decode(String status) =>
      decodeTeacherObservation('observation-1', {
        'studentId': 'student-1',
        'title': 'Shared blocks',
        'categories': ['Social Interaction', 'Creative Expression'],
        'parentSummary': 'Took turns with blocks.',
        'notes': 'Private legacy note',
        'indicator': 'practicing',
        'date': Timestamp.fromDate(date),
        'reviewStatus': status,
        'revision': 2,
      }, null);

  test('maps canonical observations without copying staff notes', () {
    final draft = decode('draft');
    expect(draft.model.id, 'observation-1');
    expect(draft.model.studentId, 'student-1');
    expect(draft.model.date, date);
    expect(draft.model.domain, 'Social Interaction');
    expect(draft.model.indicator, LearningObservationIndicator.practicing);
    expect(draft.model.observationNotes, isEmpty);
    expect(draft.model.isDraft, isTrue);
    expect(draft.model.isParentVisible, isFalse);
    expect(decode('published').model.isParentVisible, isTrue);
    expect(draft.revision, 2);
  });

  testWidgets('review previews the parent summary and requires confirmation', (
    tester,
  ) async {
    final record = decode('draft');
    final repository = _ReviewRepository(record);
    await tester.pumpWidget(
      MaterialApp(
        home: FirebaseTeacherObservationsScreen(
          repository: repository,
          students: [fixtureStudent],
          onBack: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review for parents'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.textContaining('Took turns with blocks.'),
      ),
      findsOneWidget,
    );
    expect(repository.published, isEmpty);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repository.published, isEmpty);
    await tester.tap(find.text('Review for parents'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publish'));
    await tester.pumpAndSettle();
    expect(repository.published, [record]);
  });
}

class _ReviewRepository implements TeacherObservations {
  _ReviewRepository(this.record);

  final TeacherObservation record;
  final published = <TeacherObservation>[];

  @override
  Stream<List<TeacherObservation>> watch() => Stream.value([record]);

  @override
  Future<void> publish(TeacherObservation observation) async {
    published.add(observation);
  }

  @override
  String newId() => throw UnimplementedError();

  @override
  Future<String> readNotes(String id, int revision) =>
      throw UnimplementedError();

  @override
  Future<void> saveDraft(ChildObservationModel observation, int revision) =>
      throw UnimplementedError();
}
