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
import 'package:smartnest/features/parent/data/models/parent_dashboard_subject.dart';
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
}) {
  return ActivityModel(
    id: '$childId-$title',
    childId: childId,
    date: date,
    title: title,
    category: category,
    description: '',
    time: '10:00 AM',
    startTime: '10:00 AM',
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

  void emitActivities(List<ActivityModel> activities) {
    _activities.emit(DirectoryHit(activities));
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
      throw StateError('No active history listener');
    }
    current.add(value);
  }
}
