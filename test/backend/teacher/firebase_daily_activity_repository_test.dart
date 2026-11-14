import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/child_model.dart';
import 'package:smartnest/data/models/classroom_activity_model.dart';
import 'package:smartnest/features/teacher/data/firebase_daily_activity_repository.dart';
import 'package:smartnest/features/teacher/data/firebase_teacher_repository.dart';
import 'package:smartnest/features/teacher/data/firestore_parent_daily_activity_timeline.dart';
import 'package:smartnest/features/teacher/presentation/screens/firebase_teacher_roster_screen.dart';

void main() {
  final date = DateTime(2026, 1, 15);
  final start = dailyActivityInstant(date, 9, 30);
  final end = dailyActivityInstant(date, 10, 0);

  test('maps a safe child projection to the existing timeline model', () {
    final activity = parentDailyActivityModel('activity', {
      'studentId': 'child-a',
      'title': 'Watercolours',
      'description': 'The class painted shapes.',
      'category': 'Creative Arts',
      'startsAt': Timestamp.fromDate(start),
      'endsAt': Timestamp.fromDate(end),
      'participationStatus': 'partiallyParticipated',
      'learningObjectives': ['Creativity'],
      'teacherNotes': 'Ignored',
      'photoUrl': 'Ignored',
    });
    expect(start, DateTime.utc(2026, 1, 15, 4));
    expect(activity.date, date);
    expect(activity.startTime, '9:30 AM');
    expect(activity.durationMinutes, 30);
    expect(activity.category, 'Creative');
    expect(activity.childId, 'child-a');
    expect(activity.participationStatus, 'Partially Participated');
    expect(activity.teacherNotes, isEmpty);
    expect(activity.photoUrl, isNull);
  });

  test(
    'sends only activity inputs and reconstructs the versioned editor model',
    () async {
      final gateway = _ActivityGateway();
      final repository = FirebaseDailyActivityRepository(gateway);
      final record = ClassroomActivityRecord(
        id: repository.newId(),
        classroomId: 'class-a',
        classroomName: 'Display name',
        title: 'Shapes',
        date: date,
        startTime: '09:30 AM',
        endTime: '10:00 AM',
        category: 'Creative Arts',
        description: 'Painting session',
        photos: [PresetActivityPhotos.availablePhotos.first],
        studentParticipations: const {
          'child-a': StudentParticipationEntry(
            studentId: 'child-a',
            studentName: 'Child display name',
            status: StudentParticipationStatus.participated,
          ),
        },
        createdAt: start,
        updatedAt: start,
      );
      await repository.save(
        record,
        startsAt: start,
        endsAt: end,
        revision: 0,
        publish: false,
      );
      final command = gateway.commands.single;
      expect(
        command.keys,
        unorderedEquals(['action', 'id', 'classId', 'revision', 'record']),
      );
      final payload = command['record'] as Map<String, Object>;
      expect(payload, isNot(contains('photos')));
      expect(payload['participations'], [
        {'studentId': 'child-a', 'status': 'participated', 'notes': ''},
      ]);
      final loaded = await repository.loadClassroom(
        'class-a',
        classroomName: 'Server roster class',
        studentNames: {'child-a': 'Roster child'},
      );
      expect(loaded.single.revision, 1);
      expect(loaded.single.publication, DailyActivityPublication.draft);
      expect(
        loaded.single.record.studentParticipations['child-a']!.studentName,
        'Roster child',
      );
      expect(loaded.single.record.photos, isEmpty);
    },
  );

  testWidgets('live classroom flow saves a draft, publishes and retracts', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final gateway = _ActivityGateway();
    await tester.pumpWidget(
      MaterialApp(
        home: FirebaseTeacherRosterScreen(
          repository: FirebaseTeacherRepository(_RosterSource()),
          dailyActivityRepository: FirebaseDailyActivityRepository(gateway),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Daily Activities'));
    await tester.pumpAndSettle();
    expect(find.text('Publish (Demo)'), findsNothing);
    expect(find.text('Activity Photos'), findsNothing);

    await tester.tap(find.text('Morning Circle'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Draft'));
    await tester.pumpAndSettle();
    expect(gateway.commands.single['action'], 'saveDraft');
    expect(find.text('Draft'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit Activity'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All Participated'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publish Now'));
    await tester.pumpAndSettle();
    expect(gateway.commands.last['action'], 'publish');
    expect(gateway.commands.last['id'], gateway.commands.first['id']);
    expect(gateway.commands.last['revision'], 1);
    expect(find.text('Published'), findsOneWidget);

    await tester.tap(find.byTooltip('Retract Activity'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retract'));
    await tester.pumpAndSettle();
    expect(gateway.commands.last['action'], 'retract');
    expect(gateway.commands.last['revision'], 2);
    expect(find.text('Retracted'), findsOneWidget);
  });
}

class _ActivityGateway implements DailyActivityGateway {
  final commands = <Map<String, Object>>[];
  final documents = <String, Map<String, dynamic>>{};

  @override
  String newId() => 'ActivityDailyTest001';

  @override
  Future<List<DailyActivityDocument>> loadClassroom(String classId) async => [
    for (final doc in documents.entries) (id: doc.key, data: doc.value),
  ];

  @override
  Future<void> mutate(Map<String, Object> command) async {
    commands.add(command);
    final id = command['id'] as String;
    final revision = (command['revision'] as int) + 1;
    if (command['action'] == 'retract') {
      documents[id]!.addAll({
        'publicationStatus': 'retracted',
        'revision': revision,
      });
      return;
    }
    final record = command['record'] as Map<String, Object>;
    documents[id] = {
      ...record,
      'startsAt': Timestamp.fromMillisecondsSinceEpoch(
        record['startsAt'] as int,
      ),
      'endsAt': Timestamp.fromMillisecondsSinceEpoch(record['endsAt'] as int),
      'createdAt': Timestamp.now(),
      'updatedAt': Timestamp.now(),
      'publicationStatus': command['action'] == 'publish'
          ? 'published'
          : 'draft',
      'revision': revision,
    };
  }
}

class _RosterSource implements TeacherRosterSource {
  @override
  Stream<Future<TeacherIdentity?>> watchSessions() => Stream.value(
    Future.value((uid: 'teacher', role: 'teacher', nurseryId: 'nursery-a')),
  );

  @override
  Stream<TeacherProfile?> watchProfile(String uid) => Stream.value((
    role: 'teacher',
    nurseryId: 'nursery-a',
    status: 'active',
    classroomIds: ['class-a'],
  ));

  @override
  Stream<List<ChildModel>> watchStudents(
    String nurseryId,
    String classroomId,
  ) => Stream.value(const [
    ChildModel(
      id: 'child-a',
      name: 'Fixture Child',
      age: 4,
      birthDate: '',
      className: 'Fixture Classroom',
      teacherName: '',
      nurseryName: '',
      avatarEmoji: '',
      bloodGroup: '',
      allergies: [],
      emergencyContact: '',
      parentName: '',
    ),
  ]);
}
