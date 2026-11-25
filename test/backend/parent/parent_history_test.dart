import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/activity_model.dart';
import 'package:smartnest/data/models/attendance_model.dart';
import 'package:smartnest/features/parent/data/dashboard/parent_dashboard_codec.dart';
import 'package:smartnest/features/parent/data/history/parent_history_codec.dart';
import 'package:smartnest/features/parent/data/history/parent_history_controller.dart';
import 'package:smartnest/features/parent/data/history/parent_history_gateway.dart';
import 'package:smartnest/features/parent/data/models/parent_auth_claims.dart';
import 'package:smartnest/features/parent/data/models/parent_dashboard_subject.dart';
import 'package:smartnest/features/parent/data/sources/parent_auth_session.dart';
import 'package:smartnest/features/parent/data/models/parent_directory_record.dart';
import 'package:smartnest/features/parent/data/repositories/firebase_parent_repository.dart';
import 'package:smartnest/features/parent/data/sources/directory_read.dart';
import 'package:smartnest/features/parent/presentation/screens/child_attendance_history_screen.dart';
import 'package:smartnest/features/parent/presentation/screens/child_daily_activity_screen.dart';
import 'package:smartnest/features/parent/presentation/session/parent_child_scope.dart';

import 'support/memory_parent_directory.dart';

const _amayaId = 'stu_amaya';
const _kaelId = 'stu_kael';
const _noahId = 'stu_noah';
const _parentA = 'parent_a';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryParentHistoryGateway gateway;
  late ParentHistoryController controller;

  setUp(() {
    ParentChildSessionBinding.debugReset();
    gateway = MemoryParentHistoryGateway();
    controller = ParentHistoryController(
      gateway: gateway,
      authSession: FakeParentAuthSession(uid: _parentA),
    );
  });

  tearDown(() {
    controller.dispose();
    ParentChildSessionBinding.debugReset();
  });

  test('attendance keeps the child and date window and counts unmarked apart from absent', () {
    const range = ParentHistoryRange(
      startDay: '2026-11-01',
      endDay: '2026-11-30',
    );
    controller.watchAttendance(_subject(_amayaId), range);
    gateway.emitAttendance([
      _record(_amayaId, DateTime(2026, 11, 12), AttendanceStatus.absent),
      _record(_amayaId, DateTime(2026, 11, 13), AttendanceStatus.unmarked),
      _record(_noahId, DateTime(2026, 11, 12), AttendanceStatus.absent),
      _record(_amayaId, DateTime(2026, 10, 2), AttendanceStatus.present),
    ]);

    expect(controller.snapshot.isReady, isTrue);
    expect(controller.snapshot.attendance, hasLength(2));
    expect(
      controller.snapshot.attendance.every(
        (record) => record.childId == _amayaId,
      ),
      isTrue,
    );
    final totals = parentAttendanceTotals(controller.snapshot.attendance);
    expect(totals.absent, 1);
    expect(totals.unmarked, 1);
    expect(totals.present, 0);
    final absentOnly = filterParentAttendance(
      controller.snapshot.attendance,
      'Absent',
    );
    expect(absentOnly, hasLength(1));
    expect(absentOnly.single.status, AttendanceStatus.absent);
  });

  test('switching child and date drops the previous activity records', () {
    final today = parentHistoryDay(DateTime(2026, 11, 12));
    controller.watchActivities(_subject(_amayaId), today);
    gateway.emitActivities([
      _activity(_amayaId, 'Garden play', DateTime(2026, 11, 12)),
      _activity(_noahId, 'Noah only', DateTime(2026, 11, 12)),
    ]);
    expect(controller.snapshot.activities.single.title, 'Garden play');

    controller.watchActivities(
      _subject(_kaelId, classroomId: 'class_sprouts'),
      parentHistoryDay(DateTime(2026, 11, 11)),
    );
    expect(controller.snapshot.isLoading, isTrue);
    expect(controller.snapshot.activities, isEmpty);
    expect(gateway.activitySubjects.last.studentId, _kaelId);
    expect(gateway.activityRanges.last.startDay, '2026-11-11');
  });

  test(
    'activities stay in nursery-day order and a later snapshot replaces them',
    () {
      final day = parentHistoryDay(DateTime(2026, 11, 12));
      controller.watchActivities(_subject(_amayaId), day);
      final listens = gateway.activityListens;
      controller.watchActivities(_subject(_amayaId), day);
      expect(gateway.activityListens, listens);

      gateway.emitActivities([
        _activity(
          _amayaId,
          'Afternoon art',
          DateTime(2026, 11, 12),
          startTime: '2:00 PM',
        ),
        _activity(
          _amayaId,
          'Morning circle',
          DateTime(2026, 11, 12),
          startTime: '9:00 AM',
        ),
        _activity(_noahId, 'Noah only', DateTime(2026, 11, 12)),
      ]);
      expect(controller.snapshot.activities.map((activity) => activity.title), [
        'Morning circle',
        'Afternoon art',
      ]);

      gateway.emitActivities([
        _activity(_amayaId, 'Water play', DateTime(2026, 11, 12)),
      ]);
      expect(controller.snapshot.activities.single.title, 'Water play');
    },
  );

  test('an empty day is ready and does not keep another child', () {
    controller.watchActivities(
      _subject(_amayaId),
      parentHistoryDay(DateTime(2026, 11, 12)),
    );
    gateway.emitActivities(const []);
    expect(controller.snapshot.isReady, isTrue);
    expect(controller.snapshot.activities, isEmpty);
  });

  test('a stream error clears the timeline and retry listens again', () {
    final range = parentHistoryDay(DateTime(2026, 11, 12));
    controller.watchActivities(_subject(_amayaId), range);
    gateway.emitActivities([
      _activity(_amayaId, 'Garden play', DateTime(2026, 11, 12)),
    ]);
    expect(controller.snapshot.isReady, isTrue);

    gateway.failActivities(
      const ParentDirectoryException(
        'You are offline. Records could not be loaded.',
      ),
    );
    expect(controller.snapshot.isFailure, isTrue);
    expect(controller.snapshot.message, contains('offline'));
    expect(controller.snapshot.activities, isEmpty);
    expect(controller.activeSubscriptions, 0);

    controller.watchActivities(_subject(_amayaId), range);
    expect(controller.snapshot.isLoading, isTrue);
    gateway.emitActivities([
      _activity(_amayaId, 'Water play', DateTime(2026, 11, 12)),
    ]);
    expect(controller.snapshot.activities.single.title, 'Water play');
  });

  test('dispose cancels the activity listener', () {
    final extra = ParentHistoryController(
      gateway: gateway,
      authSession: FakeParentAuthSession(uid: _parentA),
    );
    extra.watchActivities(
      _subject(_amayaId),
      parentHistoryDay(DateTime(2026, 11, 12)),
    );
    expect(extra.activeSubscriptions, 1);
    extra.dispose();
    expect(extra.activeSubscriptions, 0);
  });

  test('signing out clears the activity snapshot', () {
    final auth = _ScriptedParentAuth(_parentA);
    final signedOut = ParentHistoryController(
      gateway: MemoryParentHistoryGateway(),
      authSession: auth,
    );
    addTearDown(signedOut.dispose);
    final range = parentHistoryDay(DateTime(2026, 11, 12));
    signedOut.watchActivities(_subject(_amayaId), range);
    auth.signOut();
    expect(signedOut.snapshot.isPermissionDenied, isTrue);
    expect(signedOut.snapshot.message, contains('Sign in is required'));
    expect(signedOut.snapshot.activities, isEmpty);
    expect(signedOut.activeSubscriptions, 0);
  });

  test(
    'decoder drops private drafts, sibling activities, and unknown attendance',
    () {
      const range = ParentHistoryRange(
        startDay: '2026-11-01',
        endDay: '2026-11-30',
      );
      expect(
        decodeParentHistoryActivity(
          document: const ParentDashboardDocument(
            id: 'draft',
            data: {
              'publicationStatus': 'draft',
              'visibility': 'teacher',
              'nurseryId': 'nursery_a',
              'studentIds': [_amayaId],
              'date': '2026-11-12',
              'title': 'Staff draft',
            },
          ),
          studentId: _amayaId,
          nurseryId: 'nursery_a',
          range: range,
        ),
        isNull,
      );
      expect(
        decodeParentHistoryActivity(
          document: const ParentDashboardDocument(
            id: 'shared',
            data: {
              'publicationStatus': 'draft',
              'visibility': 'parent',
              'nurseryId': 'nursery_a',
              'studentIds': [_amayaId],
              'date': '2026-11-12',
              'title': 'Shared note',
            },
          ),
          studentId: _amayaId,
          nurseryId: 'nursery_a',
          range: range,
        )?.title,
        'Shared note',
      );
      final published = decodeParentHistoryActivity(
        document: const ParentDashboardDocument(
          id: 'published',
          data: {
            'publicationStatus': 'published',
            'nurseryId': 'nursery_a',
            'studentIds': [_amayaId],
            'date': '2026-11-12',
            'title': 'Garden play',
            'activityType': 'Creative',
            'description': 'Painted leaves',
            'startTime': '9:00 AM',
            'className': 'Little Explorers',
            'teacherName': 'Ms. Nethmi',
            'teacherNotes': 'Shared the paints.',
            'privateNotes': 'Do not show this.',
            'learningNotes': 'Ignored when teacher notes exist.',
            'skills': ['Creativity'],
            'photoUrl': 'https://cdn.example/leaf.jpg',
            'attachments': ['gs://private/secret.jpg'],
          },
        ),
        studentId: _amayaId,
        nurseryId: 'nursery_a',
        range: range,
      );
      expect(published?.category, 'Creative');
      expect(published?.description, 'Painted leaves');
      expect(published?.time, '9:00 AM');
      expect(parentActivityClassroom(published!), 'Little Explorers');
      expect(parentActivityTeacher(published), 'Ms. Nethmi');
      expect(published.teacherNotes, 'Shared the paints.');
      expect(published.teacherNotes, isNot(contains('Do not show')));
      expect(published.learningObjective, isEmpty);
      expect(published.skillsPracticed, ['Creativity']);
      expect(published.photoUrl, 'https://cdn.example/leaf.jpg');
      expect(
        parentHistoryCalendarKey(
          parentNurseryNow(DateTime.utc(2026, 11, 13, 20)),
        ),
        '2026-11-14',
      );
      expect(
        parentHistoryDay(DateTime(2026, 11, 13, 18, 30)).startDay,
        '2026-11-13',
      );
      expect(
        decodeParentHistoryActivity(
          document: const ParentDashboardDocument(
            id: 'sibling',
            data: {
              'publicationStatus': 'published',
              'nurseryId': 'nursery_a',
              'studentIds': [_noahId],
              'date': '2026-11-12',
              'title': 'Noah only',
            },
          ),
          studentId: _amayaId,
          nurseryId: 'nursery_a',
          range: range,
        ),
        isNull,
      );
      expect(
        decodeParentHistoryAttendance(
          documentId: '${_amayaId}_2026-11-12',
          data: const {
            'studentId': _amayaId,
            'nurseryId': 'nursery_a',
            'status': 'not-a-status',
            'date': '2026-11-12',
          },
          studentId: _amayaId,
          nurseryId: 'nursery_a',
          range: range,
        ),
        isNull,
      );
      expect(parentAttendanceStatus('unmarked'), AttendanceStatus.unmarked);
      expect(parentAttendanceStatus('absent'), AttendanceStatus.absent);
    },
  );

  test('history queries are read-only, scoped, and bounded', () {
    final source = File(
      'lib/features/parent/data/history/firestore_parent_history_gateway.dart',
    ).readAsStringSync();
    final rules = File('docs/backend/parent/firestore.rules.parent.proposal')
        .readAsStringSync();

    expect(source.contains("collection('attendance')"), isTrue);
    expect(source.contains(".where('studentId'"), isTrue);
    expect(source.contains('isGreaterThanOrEqualTo:'), isTrue);
    expect(source.contains('isLessThanOrEqualTo:'), isTrue);
    expect(source.contains("value: 'published'"), isTrue);
    expect(source.contains("value: 'parent'"), isTrue);
    expect(source.contains(".where('studentIds', arrayContains:"), isTrue);
    expect(source.contains('.limit(parentHistoryAttendanceLimit)'), isTrue);
    expect(source.contains('.limit(parentHistoryActivityLimit)'), isTrue);
    expect(source.contains('.set('), isFalse);
    expect(source.contains('.update('), isFalse);
    expect(source.contains('.delete('), isFalse);
    expect(rules.contains('allow write: if false'), isTrue);
    expect(rules.contains('guardianUids'), isTrue);
    expect(rules.contains("resource.data.visibility == 'parent'"), isTrue);
  });

  testWidgets(
    'attendance history shows unmarked days and hides another family',
    (tester) async {
      final repository = await _repository();
      addTearDown(repository.dispose);
      final today = DateTime.now();
      final other = today.day > 1
          ? DateTime(today.year, today.month, today.day - 1)
          : DateTime(today.year, today.month, today.day + 1);

      await tester.pumpWidget(
        MaterialApp(
          home: ParentChildScope(
            repository: repository,
            child: ChildAttendanceHistoryScreen(history: controller),
          ),
        ),
      );
      expect(
        find.byKey(const Key('parent_attendance_loading')),
        findsOneWidget,
      );

      gateway.emitAttendance([
        _record(_amayaId, today, AttendanceStatus.absent, note: 'Stayed home'),
        _record(_amayaId, other, AttendanceStatus.unmarked),
        _record(_noahId, today, AttendanceStatus.absent, note: 'Noah was away'),
      ]);
      await tester.pump();

      expect(find.text('Unmarked 1'), findsOneWidget);
      expect(find.text('Noah was away'), findsNothing);
      expect(find.text('Stayed home'), findsWidgets);
      expect(
        controller.snapshot.attendance.any((r) => r.childId == _noahId),
        isFalse,
      );

      gateway.denyAttendance();
      await tester.pump();
      expect(find.byKey(const Key('parent_attendance_denied')), findsOneWidget);
      expect(find.text('Unmarked 1'), findsNothing);
    },
  );

  testWidgets(
    'daily timeline filters category and date and drops another child',
    (tester) async {
      final repository = await _repository();
      addTearDown(repository.dispose);
      final today = DateTime.now();

      await tester.pumpWidget(
        MaterialApp(
          home: ParentChildScope(
            repository: repository,
            child: ChildDailyActivityScreen(history: controller),
          ),
        ),
      );
      expect(find.byKey(const Key('parent_activity_loading')), findsOneWidget);

      gateway.emitActivities([
        _activity(_amayaId, 'Garden play', today, category: 'Creative'),
        _activity(_noahId, 'Noah only', today),
      ]);
      await tester.pump();

      expect(find.text('Garden play'), findsWidgets);
      expect(find.text('Noah only'), findsNothing);
      expect(find.textContaining('Amaya confidently identified'), findsNothing);

      await tester.ensureVisible(find.text('Learning'));
      await tester.tap(find.text('Learning'));
      await tester.pump();
      expect(find.text('No Activities in "Learning"'), findsOneWidget);
      expect(find.text('Garden play'), findsNothing);

      await tester.ensureVisible(find.widgetWithText(FilterChip, 'All'));
      await tester.tap(find.widgetWithText(FilterChip, 'All'));
      await tester.pump();
      expect(find.text('Garden play'), findsWidgets);

      await tester.ensureVisible(find.byTooltip('Previous Day'));
      await tester.tap(find.byTooltip('Previous Day'));
      await tester.pump();
      expect(find.byKey(const Key('parent_activity_loading')), findsOneWidget);
      expect(find.text('Garden play'), findsNothing);

      gateway.emitActivities([
        _activity(
          _amayaId,
          'Water play',
          today.subtract(const Duration(days: 1)),
          category: 'Physical',
        ),
      ]);
      await tester.pump();
      expect(find.text('Water play'), findsWidgets);
      expect(find.text('Garden play'), findsNothing);
    },
  );

  testWidgets('an empty day and a failed query can be retried', (tester) async {
    final repository = await _repository();
    addTearDown(repository.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ParentChildScope(
          repository: repository,
          child: ChildDailyActivityScreen(history: controller),
        ),
      ),
    );
    gateway.emitActivities(const []);
    await tester.pump();
    expect(find.text('No Activities in "All"'), findsOneWidget);
    expect(find.text('94% Active Engagement'), findsNothing);

    gateway.failActivities(
      const ParentDirectoryException(
        'You are offline. Records could not be loaded.',
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('parent_activity_failure')), findsOneWidget);
    expect(find.textContaining('offline'), findsOneWidget);
    expect(find.text('No Activities in "All"'), findsNothing);

    await tester.tap(find.text('Try Again'));
    await tester.pump();
    expect(find.byKey(const Key('parent_activity_loading')), findsOneWidget);

    gateway.emitActivities([
      _activity(_amayaId, 'Water play', parentNurseryNow()),
    ]);
    await tester.pump();
    expect(find.text('Water play'), findsWidgets);
  });

  testWidgets('switching children drops the previous activity timeline', (
    tester,
  ) async {
    final repository = await _repository();
    addTearDown(repository.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ParentChildScope(
          repository: repository,
          child: ChildDailyActivityScreen(history: controller),
        ),
      ),
    );
    gateway.emitActivities([
      _activity(_amayaId, 'Garden play', parentNurseryNow()),
    ]);
    await tester.pump();
    expect(find.text('Garden play'), findsWidgets);

    repository.selectChild(_kaelId);
    await tester.pump();
    expect(find.byKey(const Key('parent_activity_loading')), findsOneWidget);
    expect(find.text('Garden play'), findsNothing);

    gateway.emitActivities([
      _activity(_amayaId, 'Garden play', parentNurseryNow()),
    ]);
    await tester.pump();
    expect(find.text('Garden play'), findsNothing);
    expect(find.text('No Activities in "All"'), findsOneWidget);
  });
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
        ),
        _kaelId: studentRecord(
          id: _kaelId,
          guardianUids: const [_parentA],
          fullName: 'Kael Perera',
          classroomId: 'class_sprouts',
        ),
      },
    ),
    authSession: FakeParentAuthSession(uid: _parentA),
  );
  await repository.loadAuthorizedChildren();
  return repository;
}

ParentDashboardSubject _subject(
  String studentId, {
  String classroomId = 'class_explorers',
}) {
  return ParentDashboardSubject(
    studentId: studentId,
    nurseryId: 'nursery_a',
    classroomId: classroomId,
  );
}

AttendanceRecord _record(
  String childId,
  DateTime date,
  AttendanceStatus status, {
  String? note,
}) {
  return AttendanceRecord(
    id: '${childId}_${parentDashboardDayKey(date)}',
    childId: childId,
    date: date,
    status: status,
    teacherNote: note,
  );
}

ActivityModel _activity(
  String childId,
  String title,
  DateTime date, {
  String category = 'Creative',
  String startTime = '10:00 AM',
}) {
  return ActivityModel(
    id: '$childId-$title',
    childId: childId,
    date: date,
    title: title,
    category: category,
    description: '',
    time: startTime,
    startTime: startTime,
    endTime: '10:30 AM',
    durationMinutes: 30,
    teacherNotes: '',
    mood: '',
    iconName: 'palette',
  );
}

class MemoryParentHistoryGateway implements ParentHistoryGateway {
  final _attendance = _Lane<List<AttendanceRecord>>();
  final _activities = _Lane<List<ActivityModel>>();
  final List<ParentDashboardSubject> activitySubjects = [];
  final List<ParentHistoryRange> activityRanges = [];

  void emitAttendance(List<AttendanceRecord> records) {
    _attendance.emit(DirectoryHit(records));
  }

  void denyAttendance() {
    _attendance.emit(const DirectoryDenied());
  }

  int get activityListens => _activities.listens;

  void emitActivities(List<ActivityModel> activities) {
    _activities.emit(DirectoryHit(activities));
  }

  void failActivities(Object error) {
    _activities.fail(error);
  }

  @override
  Stream<DirectoryRead<List<AttendanceRecord>>> watchAttendance({
    required ParentDashboardSubject subject,
    required String startDay,
    required String endDay,
  }) {
    return _attendance.open();
  }

  @override
  Stream<DirectoryRead<List<ActivityModel>>> watchDailyActivities({
    required ParentDashboardSubject subject,
    required String startDay,
    required String endDay,
  }) {
    activitySubjects.add(subject);
    activityRanges.add(ParentHistoryRange(startDay: startDay, endDay: endDay));
    return _activities.open();
  }
}

class _Lane<T> {
  StreamController<DirectoryRead<T>>? active;
  int listens = 0;

  Stream<DirectoryRead<T>> open() {
    late StreamController<DirectoryRead<T>> controller;
    controller = StreamController<DirectoryRead<T>>(
      sync: true,
      onListen: () {
        active?.close();
        active = controller;
        listens += 1;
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
      throw StateError('No active history listener');
    }
    current.add(value);
  }

  void fail(Object error) {
    final current = active;
    if (current == null || current.isClosed) {
      throw StateError('No active history listener');
    }
    current.addError(error);
  }
}

class _ScriptedParentAuth implements ParentAuthSession {
  _ScriptedParentAuth(this.uid);

  @override
  String? uid;

  final _changes = StreamController<String?>.broadcast(sync: true);

  @override
  Stream<String?> get uidChanges => _changes.stream;

  @override
  Future<ParentAuthClaims> readClaims() async {
    return const ParentAuthClaims(role: 'parent', nurseryId: 'nursery_a');
  }

  void signOut() {
    uid = null;
    _changes.add(null);
  }
}
