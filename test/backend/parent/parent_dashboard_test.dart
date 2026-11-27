import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/activity_model.dart';
import 'package:smartnest/data/models/attendance_model.dart';
import 'package:smartnest/data/models/event_model.dart';
import 'package:smartnest/features/parent/data/dashboard/parent_dashboard_codec.dart';
import 'package:smartnest/features/parent/data/dashboard/parent_dashboard_controller.dart';
import 'package:smartnest/features/parent/data/dashboard/parent_dashboard_gateway.dart';
import 'package:smartnest/features/parent/data/models/parent_auth_claims.dart';
import 'package:smartnest/features/parent/data/models/parent_dashboard_snapshot.dart';
import 'package:smartnest/features/parent/data/models/parent_dashboard_subject.dart';
import 'package:smartnest/features/parent/data/models/parent_directory_record.dart';
import 'package:smartnest/features/parent/data/repositories/demo_parent_child_repository.dart';
import 'package:smartnest/features/parent/data/repositories/firebase_parent_repository.dart';
import 'package:smartnest/features/parent/data/sources/directory_read.dart';
import 'package:smartnest/features/parent/data/sources/parent_auth_session.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_home_dashboard_screen.dart';
import 'package:smartnest/features/parent/presentation/session/parent_child_scope.dart';

import 'support/memory_parent_directory.dart';

const _amayaId = 'stu_amaya';
const _kaelId = 'stu_kael';
const _parentA = 'parent_a';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryParentDashboardGateway gateway;
  late ParentDashboardController controller;

  setUp(() {
    ParentChildSessionBinding.debugReset();
    gateway = MemoryParentDashboardGateway();
    controller = ParentDashboardController(
      gateway: gateway,
      authSession: FakeParentAuthSession(uid: _parentA),
      clock: () => DateTime(2026, 11, 12, 9),
    );
  });

  tearDown(() async {
    controller.dispose();
    ParentChildSessionBinding.debugReset();
  });

  test('cached sections survive an attendance update', () async {
    controller.watch(_subject(_amayaId));
    gateway.emit(
      attendance: DirectoryHit(_attendance(childId: _amayaId)),
      activities: DirectoryHit([_activity('Garden play')]),
      announcements: DirectoryHit([
        const ParentAnnouncement(id: 'n1', title: 'Picnic notice', body: ''),
      ]),
      events: DirectoryHit([_event('Family Picnic')]),
    );

    expect(controller.snapshot.isReady, isTrue);
    expect(controller.snapshot.attendanceSummary, contains('Present'));
    expect(controller.snapshot.activities.single.title, 'Garden play');

    gateway.emitAttendance(
      DirectoryHit(
        _attendance(childId: _amayaId, status: AttendanceStatus.lateArrival),
      ),
    );

    expect(
      controller.snapshot.todayAttendance?.status,
      AttendanceStatus.lateArrival,
    );
    expect(controller.snapshot.activities.single.title, 'Garden play');
    expect(controller.snapshot.announcements.single.title, 'Picnic notice');
    expect(controller.activeSubscriptions, 4);
  });

  test('switching child drops the previous snapshot and listeners', () async {
    controller.watch(_subject(_amayaId));
    gateway.emit(
      attendance: DirectoryHit(_attendance(childId: _amayaId)),
      activities: DirectoryHit([_activity('Garden play')]),
      announcements: const DirectoryHit([]),
      events: const DirectoryHit([]),
    );

    controller.watch(_subject(_kaelId, classroomId: 'class_sprouts'));

    expect(controller.snapshot.isLoading, isTrue);
    expect(controller.snapshot.todayAttendance, isNull);
    expect(controller.snapshot.activities, isEmpty);
    expect(gateway.attendanceSubjects.last.studentId, _kaelId);
    expect(gateway.attendanceListens, 2);
    expect(gateway.cancels, greaterThanOrEqualTo(4));
  });

  test(
    'a missing attendance record does not invent a status or note',
    () async {
      controller.watch(_subject(_amayaId));
      gateway.emit(
        attendance: const DirectoryHit(null),
        activities: DirectoryHit([_activity('Water play', note: '')]),
        announcements: const DirectoryHit([]),
        events: const DirectoryHit([]),
      );

      expect(controller.snapshot.isReady, isTrue);
      expect(controller.snapshot.todayAttendance, isNull);
      expect(controller.snapshot.teacherNote, isNull);
      expect(controller.snapshot.attendanceSummary, 'Not recorded today');
      expect(controller.snapshot.attendanceSummary.contains('36.6'), isFalse);
      expect(
        controller.snapshot.attendanceSummary.contains('Present'),
        isFalse,
      );
    },
  );

  test('permission denied clears the cache and stops listening', () async {
    controller.watch(_subject(_amayaId));
    gateway.emit(
      attendance: DirectoryHit(_attendance(childId: _amayaId)),
      activities: DirectoryHit([_activity('Garden play')]),
      announcements: const DirectoryHit([]),
      events: const DirectoryHit([]),
    );

    gateway.emitAttendance(const DirectoryDenied());

    expect(controller.snapshot.isPermissionDenied, isTrue);
    expect(controller.snapshot.activities, isEmpty);
    expect(controller.snapshot.todayAttendance, isNull);
    expect(controller.activeSubscriptions, 0);
  });

  test(
    'signing out unsubscribes and does not keep the previous child',
    () async {
      final auth = ScriptedParentAuth(_parentA);
      final signedOut = ParentDashboardController(
        gateway: gateway,
        authSession: auth,
        clock: () => DateTime(2026, 11, 12, 9),
      );
      addTearDown(signedOut.dispose);
      signedOut.watch(_subject(_amayaId));
      gateway.emit(
        attendance: DirectoryHit(_attendance(childId: _amayaId)),
        activities: const DirectoryHit([]),
        announcements: const DirectoryHit([]),
        events: const DirectoryHit([]),
      );

      auth.signOut();

      expect(signedOut.snapshot.isPermissionDenied, isTrue);
      expect(signedOut.snapshot.message, contains('Sign in is required'));
      expect(signedOut.activeSubscriptions, 0);
      expect(signedOut.snapshot.todayAttendance, isNull);
    },
  );

  test('nursery day changes at Colombo midnight', () {
    expect(
      parentDashboardDayKey(DateTime.utc(2026, 11, 13, 18, 29)),
      '2026-11-13',
    );
    expect(
      parentDashboardDayKey(DateTime.utc(2026, 11, 13, 18, 30)),
      '2026-11-14',
    );
    expect(
      parentDashboardStartOfDay(DateTime.utc(2026, 11, 13, 20)),
      DateTime.utc(2026, 11, 13, 18, 30),
    );
  });

  test(
    'a stream error clears loaded records and retry listens again',
    () async {
      controller.watch(_subject(_amayaId));
      gateway.emit(
        attendance: DirectoryHit(_attendance(childId: _amayaId)),
        activities: DirectoryHit([_activity('Garden play')]),
        announcements: const DirectoryHit([]),
        events: const DirectoryHit([]),
      );
      expect(controller.snapshot.isReady, isTrue);

      gateway.failAttendance(
        const ParentDirectoryException(
          'You are offline. Dashboard records could not be loaded.',
        ),
      );

      expect(controller.snapshot.isFailure, isTrue);
      expect(controller.snapshot.message, contains('offline'));
      expect(controller.snapshot.activities, isEmpty);
      expect(controller.snapshot.todayAttendance, isNull);
      expect(controller.activeSubscriptions, 0);

      controller.watch(_subject(_amayaId), force: true);
      expect(controller.snapshot.isLoading, isTrue);
      gateway.emit(
        attendance: const DirectoryHit(null),
        activities: DirectoryHit([_activity('Water play')]),
        announcements: const DirectoryHit([]),
        events: const DirectoryHit([]),
      );
      expect(controller.snapshot.isReady, isTrue);
      expect(controller.snapshot.activities.single.title, 'Water play');
    },
  );

  test('dispose cancels the dashboard listeners', () async {
    final extra = ParentDashboardController(
      gateway: gateway,
      authSession: FakeParentAuthSession(uid: _parentA),
      clock: () => DateTime(2026, 11, 12, 9),
    );
    extra.watch(_subject(_amayaId));
    expect(extra.activeSubscriptions, 4);
    extra.dispose();
    expect(extra.activeSubscriptions, 0);
  });

  test('sign-out clears children and the next sign-in reloads them', () async {
    final auth = ScriptedParentAuth(_parentA);
    final repository = FirebaseParentRepository(
      gateway: MemoryParentDirectory(
        users: {
          _parentA: const ParentUserRecord(
            uid: _parentA,
            nurseryId: 'nursery_a',
            fullName: 'Mrs. Perera',
            linkedStudentIds: [_amayaId],
          ),
        },
        students: {
          _amayaId: studentRecord(
            id: _amayaId,
            guardianUids: const [_parentA],
            fullName: 'Amaya Perera',
          ),
        },
      ),
      authSession: auth,
    );
    addTearDown(repository.dispose);
    await repository.loadAuthorizedChildren();
    expect(repository.authorizedChildren.single.id, _amayaId);

    auth.signOut();
    expect(repository.state.isPermissionDenied, isTrue);
    expect(repository.authorizedChildren, isEmpty);
    expect(repository.dashboardSubject, isNull);

    auth.signIn(_parentA);
    for (
      var attempt = 0;
      attempt < 20 && !repository.state.isReady;
      attempt++
    ) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(repository.authorizedChildren.single.id, _amayaId);
    expect(repository.dashboardSubject?.studentId, _amayaId);
  });

  test('decoder drops unpublished, sibling, and incomplete records', () {
    const day = '2026-11-12';
    expect(
      decodeParentAttendance(
        documentId: parentAttendanceDocumentId(_amayaId, day),
        data: const {'studentId': _amayaId, 'nurseryId': 'nursery_a'},
        studentId: _amayaId,
        nurseryId: 'nursery_a',
        dayKey: day,
      ),
      isNull,
    );
    expect(
      decodeParentActivity(
        document: const ParentDashboardDocument(
          id: 'act_draft',
          data: {
            'publicationStatus': 'draft',
            'nurseryId': 'nursery_a',
            'classId': 'class_explorers',
            'studentIds': [_amayaId],
            'date': day,
            'title': 'Hidden draft',
          },
        ),
        studentId: _amayaId,
        nurseryId: 'nursery_a',
        classroomId: 'class_explorers',
        dayKey: day,
      ),
      isNull,
    );
    expect(
      decodeParentActivity(
        document: ParentDashboardDocument(
          id: 'act_sibling',
          data: {
            'publicationStatus': 'published',
            'nurseryId': 'nursery_a',
            'classId': 'class_explorers',
            'studentIds': const ['stu_noah'],
            'date': day,
            'title': 'Noah only',
          },
        ),
        studentId: _amayaId,
        nurseryId: 'nursery_a',
        classroomId: 'class_explorers',
        dayKey: day,
      ),
      isNull,
    );
    expect(
      decodeParentActivity(
        document: const ParentDashboardDocument(
          id: 'act_open',
          data: {
            'publicationStatus': 'published',
            'nurseryId': 'nursery_a',
            'studentIds': [_amayaId],
            'date': day,
            'title': 'Shared play',
          },
        ),
        studentId: _amayaId,
        nurseryId: 'nursery_a',
        classroomId: '',
        dayKey: day,
      )?.title,
      'Shared play',
    );
    expect(
      decodeParentAnnouncement(
        document: const ParentDashboardDocument(
          id: 'nursery_note',
          data: {
            'publicationStatus': 'published',
            'nurseryId': 'nursery_a',
            'audience': 'nursery',
            'title': 'Nursery notice',
          },
        ),
        nurseryId: 'nursery_a',
        classroomId: 'class_explorers',
      )?.title,
      'Nursery notice',
    );
    expect(
      decodeParentAnnouncement(
        document: const ParentDashboardDocument(
          id: 'other_class',
          data: {
            'publicationStatus': 'published',
            'nurseryId': 'nursery_a',
            'audience': 'classroom',
            'classroomIds': ['class_other'],
            'title': 'Other class',
          },
        ),
        nurseryId: 'nursery_a',
        classroomId: 'class_explorers',
      ),
      isNull,
    );
    expect(
      decodeParentEvent(
        document: ParentDashboardDocument(
          id: 'past',
          data: {
            'published': true,
            'nurseryId': 'nursery_a',
            'audience': 'all',
            'title': 'Yesterday',
            'startsAt': DateTime(2026, 11, 11, 9),
          },
        ),
        nurseryId: 'nursery_a',
        classroomId: 'class_explorers',
        startOfToday: DateTime(2026, 11, 12),
      ),
      isNull,
    );
  });

  test('firestore dashboard queries stay scoped and bounded', () {
    final source = File(
      'lib/features/parent/data/dashboard/firestore_parent_dashboard_gateway.dart',
    ).readAsStringSync();

    expect(
      source.contains(".where('studentId', isEqualTo: studentId)"),
      isTrue,
    );
    expect(source.contains('.limit(1)'), isTrue);
    expect(source.contains("collection('students')"), isFalse);
    expect(source.contains(".where('nurseryId'"), isTrue);
    expect(source.contains(".where('classId'"), isTrue);
    expect(
      source.contains(".where('publicationStatus', isEqualTo: 'published')"),
      isTrue,
    );
    expect(source.contains(".where('studentIds', arrayContains:"), isTrue);
    expect(source.contains("_announcementQuery(nurseryId, 'parent')"), isTrue);
    expect(source.contains("_announcementQuery(nurseryId, 'all')"), isTrue);
    expect(
      source.contains(".where('audience', isEqualTo: 'classroom')"),
      isTrue,
    );
    expect(source.contains(".where('classroomIds', arrayContains:"), isTrue);
    expect(source.contains(".where('published', isEqualTo: true)"), isTrue);
    expect(
      RegExp(r"where\(\s*'startsAt'\s*,\s*isGreaterThanOrEqualTo:")
          .hasMatch(source),
      isTrue,
    );
    expect(source.contains(".orderBy('startsAt')"), isTrue);
    expect(source.contains('.limit(parentDashboardActivityLimit)'), isTrue);
    expect(source.contains('.limit(parentDashboardAnnouncementLimit)'), isTrue);
    expect(source.contains('.limit(parentDashboardEventLimit)'), isTrue);
  });

  test(
    'live repository exposes the selected child scope and demo does not',
    () async {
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
      addTearDown(repository.dispose);
      await repository.loadAuthorizedChildren();

      expect(repository.dashboardSubject?.studentId, _amayaId);
      expect(repository.dashboardSubject?.nurseryId, 'nursery_a');
      expect(repository.dashboardSubject?.classroomId, 'class_explorers');
      expect(repository.selectChild(_kaelId), isTrue);
      expect(repository.dashboardSubject?.classroomId, 'class_sprouts');
      expect(DemoParentChildRepository().dashboardSubject, isNull);
    },
  );

  testWidgets(
    'dashboard shows live updates, child switches, loading, and denial',
    (tester) async {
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
      addTearDown(repository.dispose);
      await repository.loadAuthorizedChildren();

      await tester.pumpWidget(
        MaterialApp(
          home: ParentChildScope(
            repository: repository,
            child: ParentHomeDashboardScreen(dashboard: controller),
          ),
        ),
      );

      expect(find.byKey(const Key('parent_dashboard_loading')), findsOneWidget);

      gateway.emit(
        attendance: DirectoryHit(
          _attendance(childId: _amayaId, checkInTime: '08:15 AM'),
        ),
        activities: DirectoryHit([
          _activity('Garden play', note: 'Shared the paints.'),
        ]),
        announcements: DirectoryHit([
          const ParentAnnouncement(id: 'n1', title: 'Picnic notice', body: ''),
        ]),
        events: DirectoryHit([_event('Family Picnic')]),
      );
      await tester.pump();

      expect(find.text('Garden play'), findsWidgets);
      expect(find.text('Picnic notice'), findsOneWidget);
      expect(find.text('Announcements'), findsOneWidget);
      expect(find.text('Published notices for this classroom'), findsOneWidget);
      expect(find.text('Family Picnic'), findsWidgets);
      expect(find.text('Shared the paints.'), findsOneWidget);
      expect(find.text('Spring Garden Day • In 2 days'), findsNothing);
      expect(find.textContaining('Amaya did a wonderful job'), findsNothing);

      gateway.emitAttendance(
        DirectoryHit(
          _attendance(
            childId: _amayaId,
            status: AttendanceStatus.lateArrival,
            checkInTime: '09:05 AM',
          ),
        ),
      );
      await tester.pump();

      expect(find.textContaining('Late'), findsWidgets);
      expect(find.text('Garden play'), findsWidgets);

      expect(repository.selectChild(_kaelId), isTrue);
      await tester.pump();

      expect(find.byKey(const Key('parent_dashboard_loading')), findsOneWidget);
      expect(find.text('Garden play'), findsNothing);
      expect(find.text('Shared the paints.'), findsNothing);

      gateway.emit(
        attendance: const DirectoryHit(null),
        activities: DirectoryHit([_activity('Water play', note: '')]),
        announcements: const DirectoryHit([]),
        events: const DirectoryHit([]),
      );
      await tester.pump();

      expect(find.text('Not recorded today'), findsWidgets);
      expect(find.text('Water play'), findsWidgets);
      expect(
        find.text('No teacher note has been published today.'),
        findsOneWidget,
      );
      expect(find.text('No published announcements.'), findsOneWidget);
      expect(find.textContaining('36.6'), findsNothing);
      expect(find.text('Present Today'), findsNothing);
      expect(find.textContaining('Amaya did a wonderful job'), findsNothing);

      gateway.emitAttendance(const DirectoryDenied());
      await tester.pump();

      expect(find.byKey(const Key('parent_dashboard_denied')), findsOneWidget);
      expect(find.text('Water play'), findsNothing);
      expect(find.text('Not recorded today'), findsNothing);
    },
  );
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

AttendanceRecord _attendance({
  required String childId,
  AttendanceStatus status = AttendanceStatus.present,
  String? checkInTime,
}) {
  return AttendanceRecord(
    id: '${childId}_2026-11-12',
    childId: childId,
    date: DateTime(2026, 11, 12),
    status: status,
    checkInTime: checkInTime,
  );
}

ActivityModel _activity(String title, {String note = ''}) {
  return ActivityModel(
    id: title,
    childId: _amayaId,
    date: DateTime(2026, 11, 12),
    title: title,
    category: 'Creative',
    description: '',
    time: '10:00 AM',
    startTime: '10:00 AM',
    endTime: '10:30 AM',
    durationMinutes: 30,
    teacherNotes: note,
    mood: '',
    iconName: 'palette',
  );
}

PreschoolEvent _event(String title) {
  return PreschoolEvent(
    id: title,
    nurseryId: 'nursery_a',
    title: title,
    description: '',
    dateTime: DateTime(2026, 11, 20, 9),
    timeString: '09:00 AM',
    location: 'Garden',
    category: 'School Events',
  );
}

class ScriptedParentAuth implements ParentAuthSession {
  ScriptedParentAuth(this.uid);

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

  void signIn(String next) {
    uid = next;
    _changes.add(next);
  }
}

class MemoryParentDashboardGateway implements ParentDashboardGateway {
  final _attendance = _Lane<AttendanceRecord?>();
  final _activities = _Lane<List<ActivityModel>>();
  final _announcements = _Lane<List<ParentAnnouncement>>();
  final _events = _Lane<List<PreschoolEvent>>();
  final List<ParentDashboardSubject> attendanceSubjects = [];

  int get attendanceListens => _attendance.listens;
  int get cancels =>
      _attendance.cancels +
      _activities.cancels +
      _announcements.cancels +
      _events.cancels;

  void emit({
    required DirectoryRead<AttendanceRecord?> attendance,
    required DirectoryRead<List<ActivityModel>> activities,
    required DirectoryRead<List<ParentAnnouncement>> announcements,
    required DirectoryRead<List<PreschoolEvent>> events,
  }) {
    _attendance.emit(attendance);
    _activities.emit(activities);
    _announcements.emit(announcements);
    _events.emit(events);
  }

  void emitAttendance(DirectoryRead<AttendanceRecord?> value) {
    _attendance.emit(value);
  }

  void failAttendance(Object error) {
    _attendance.fail(error);
  }

  @override
  Stream<DirectoryRead<AttendanceRecord?>> watchTodayAttendance({
    required ParentDashboardSubject subject,
    required String dayKey,
  }) {
    attendanceSubjects.add(subject);
    return _attendance.open();
  }

  @override
  Stream<DirectoryRead<List<ActivityModel>>> watchPublishedActivities({
    required ParentDashboardSubject subject,
    required String dayKey,
  }) {
    return _activities.open();
  }

  @override
  Stream<DirectoryRead<List<ParentAnnouncement>>> watchPublishedAnnouncements({
    required ParentDashboardSubject subject,
  }) {
    return _announcements.open();
  }

  @override
  Stream<DirectoryRead<List<PreschoolEvent>>> watchUpcomingEvents({
    required ParentDashboardSubject subject,
    required DateTime startOfToday,
  }) {
    return _events.open();
  }
}

class _Lane<T> {
  StreamController<DirectoryRead<T>>? active;
  int listens = 0;
  int cancels = 0;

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
        cancels += 1;
        if (identical(active, controller)) active = null;
      },
    );
    return controller.stream;
  }

  void emit(DirectoryRead<T> value) {
    final current = active;
    if (current == null || current.isClosed) {
      throw StateError('No active dashboard listener');
    }
    current.add(value);
  }

  void fail(Object error) {
    final current = active;
    if (current == null || current.isClosed) {
      throw StateError('No active dashboard listener');
    }
    current.addError(error);
  }
}
