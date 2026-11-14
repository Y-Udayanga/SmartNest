import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/event_model.dart';
import 'package:smartnest/features/parent/data/calendar/parent_calendar_codec.dart';
import 'package:smartnest/features/parent/data/calendar/parent_calendar_controller.dart';
import 'package:smartnest/features/parent/data/calendar/parent_calendar_gateway.dart';
import 'package:smartnest/features/parent/data/dashboard/parent_dashboard_codec.dart';
import 'package:smartnest/features/parent/data/models/parent_auth_claims.dart';
import 'package:smartnest/features/parent/data/models/parent_dashboard_subject.dart';
import 'package:smartnest/features/parent/data/sources/parent_auth_session.dart';
import 'package:smartnest/features/parent/data/models/parent_directory_record.dart';
import 'package:smartnest/features/parent/data/repositories/firebase_parent_repository.dart';
import 'package:smartnest/features/parent/data/sources/directory_read.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_events_calendar_screen.dart';
import 'package:smartnest/features/parent/presentation/session/parent_child_scope.dart';

import 'support/memory_parent_directory.dart';

const _amayaId = 'stu_amaya';
const _kaelId = 'stu_kael';
const _parentA = 'parent_a';
const _parentB = 'parent_b';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryCalendarGateway gateway;
  late ParentCalendarController controller;

  setUp(() {
    ParentChildSessionBinding.debugReset();
    gateway = MemoryCalendarGateway();
    controller = ParentCalendarController(
      gateway: gateway,
      authSession: FakeParentAuthSession(uid: _parentA),
    );
  });

  tearDown(() {
    controller.dispose();
    ParentChildSessionBinding.debugReset();
  });

  test('current month keeps this classroom and drops another month', () {
    final november = parentColomboMonthRange(2026, 11);
    expect(november.startUtc, DateTime.utc(2026, 10, 31, 18, 30));
    expect(november.endUtc, DateTime.utc(2026, 11, 30, 18, 30));

    gateway
      ..addEvent(
        id: 'garden',
        title: 'Garden morning',
        startsAtUtc: DateTime.utc(2026, 11, 13, 4, 30),
        requiresRsvp: true,
      )
      ..addEvent(
        id: 'staff',
        title: 'Staff meeting',
        startsAtUtc: DateTime.utc(2026, 11, 13, 5, 0),
        audience: 'teacher',
      )
      ..addEvent(
        id: 'sprouts',
        title: 'Sprouts party',
        startsAtUtc: DateTime.utc(2026, 11, 14, 4, 30),
        audience: 'classroom',
        classroomIds: const ['class_sprouts'],
      )
      ..addEvent(
        id: 'explorers',
        title: 'Explorer morning',
        startsAtUtc: DateTime.utc(2026, 11, 15, 4, 30),
        audience: 'classroom',
        classroomIds: const ['class_explorers'],
      )
      ..addEvent(
        id: 'december',
        title: 'December concert',
        startsAtUtc: november.endUtc,
      )
      ..addAnnouncement(
        id: 'picnic',
        title: 'Picnic notice',
        audience: 'parent',
      )
      ..addAnnouncement(
        id: 'private',
        title: 'Staff only briefing',
        audience: 'parent',
        visibility: 'private',
      )
      ..addAnnouncement(
        id: 'teachers',
        title: 'Teacher briefing',
        audience: 'teacher',
      );

    controller.watch(_subject(_amayaId), 2026, 11);
    gateway.emit();

    expect(controller.snapshot.events.map((event) => event.title), [
      'Garden morning',
      'Explorer morning',
    ]);
    expect(
      controller.snapshot.events.map((event) => event.dateTime.month),
      everyElement(11),
    );
    expect(controller.snapshot.announcements.map((item) => item.title), [
      'Picnic notice',
    ]);
  });

  test(
    'RSVP updates the parent record and leaves the event unchanged',
    () async {
      gateway.addEvent(
        id: 'garden',
        title: 'Garden morning',
        startsAtUtc: DateTime.utc(2026, 11, 13, 4, 30),
        requiresRsvp: true,
      );
      controller.watch(_subject(_amayaId), 2026, 11);
      gateway.emit();

      final saved = await controller.submitRsvp('garden', 'Going');
      expect(saved?.status, 'going');
      expect(controller.snapshot.events.single.title, 'Garden morning');
      expect(controller.snapshot.events.single.parentRsvpStatus, 'Going');
      expect(gateway.eventTitle('garden'), 'Garden morning');
      expect(gateway.writes.single['status'], 'going');
      expect(gateway.writes.single.containsKey('title'), isFalse);
      expect(gateway.writes.single['uid'], _parentA);

      gateway.offline = true;
      final denied = await controller.submitRsvp('garden', 'Maybe');
      expect(denied, isNull);
      expect(controller.snapshot.events.single.parentRsvpStatus, 'Going');
      expect(controller.notice, parentCalendarOfflineMessage);
      expect(gateway.writes.single['status'], 'going');

      final other = ParentCalendarController(
        gateway: gateway,
        authSession: FakeParentAuthSession(uid: _parentB),
      );
      addTearDown(other.dispose);
      other.watch(_subject(_amayaId), 2026, 11);
      gateway.emit();
      expect(other.snapshot.events.single.parentRsvpStatus, isNull);
      expect(other.snapshot.events.single.title, 'Garden morning');
    },
  );

  test('a full month page requests the next cursor', () {
    final november = parentColomboMonthRange(2026, 11);
    for (var index = 0; index < parentCalendarEventLimit + 1; index++) {
      gateway.addEvent(
        id: 'event_$index',
        title: 'Event $index',
        startsAtUtc: november.startUtc.add(Duration(minutes: 30 + index * 30)),
      );
    }
    gateway.addEvent(
      id: 'december',
      title: 'December concert',
      startsAtUtc: november.endUtc,
    );

    controller.watch(_subject(_amayaId), 2026, 11);
    gateway.emit();
    expect(controller.snapshot.events, hasLength(parentCalendarEventLimit));
    expect(controller.snapshot.hasMoreEvents, isTrue);
    expect(controller.snapshot.events.last.title, 'Event 29');
    expect(
      controller.snapshot.events.map((event) => event.title),
      isNot(contains('December concert')),
    );

    controller.loadMore();
    expect(gateway.lastStartAfter, isNotNull);
    gateway.emit();
    expect(controller.snapshot.events, hasLength(parentCalendarEventLimit + 1));
    expect(controller.snapshot.events.last.title, 'Event 30');
    expect(controller.snapshot.hasMoreEvents, isFalse);
  });

  test(
    'private announcements and teacher events are denied by the decoder',
    () {
      final range = parentColomboMonthRange(2026, 11);
      expect(
        decodeParentCalendarAnnouncement(
          document: const ParentDashboardDocument(
            id: 'private',
            data: {
              'publicationStatus': 'published',
              'visibility': 'private',
              'nurseryId': 'nursery_a',
              'audience': 'parent',
              'title': 'Staff only briefing',
              'body': 'Hidden.',
            },
          ),
          nurseryId: 'nursery_a',
          classroomId: 'class_explorers',
        ),
        isNull,
      );
      expect(
        decodeParentCalendarEvent(
          document: ParentDashboardDocument(
            id: 'staff',
            data: {
              'published': true,
              'nurseryId': 'nursery_a',
              'audience': 'teacher',
              'title': 'Staff meeting',
              'startsAt': DateTime.utc(2026, 11, 13, 4, 30).toIso8601String(),
            },
          ),
          nurseryId: 'nursery_a',
          classroomId: 'class_explorers',
          range: range,
        ),
        isNull,
      );
      final wall = parentColomboWallClock(DateTime.utc(2026, 11, 12, 18, 30));
      expect(wall, DateTime(2026, 11, 13));
      expect(
        decodeParentCalendarEvent(
          document: ParentDashboardDocument(
            id: 'archived',
            data: {
              'published': true,
              'archived': true,
              'nurseryId': 'nursery_a',
              'audience': 'parent',
              'title': 'Old picnic',
              'startsAt': DateTime.utc(2026, 11, 13, 4, 30).toIso8601String(),
            },
          ),
          nurseryId: 'nursery_a',
          classroomId: 'class_explorers',
          range: range,
        ),
        isNull,
      );
      final timed = decodeParentCalendarEvent(
        document: ParentDashboardDocument(
          id: 'timed',
          data: {
            'published': true,
            'nurseryId': 'nursery_a',
            'audience': 'nursery',
            'title': 'Nursery concert',
            'description': 'Songs in the hall',
            'startsAt': DateTime.utc(2026, 11, 13, 4, 30).toIso8601String(),
            'endsAt': DateTime.utc(2026, 11, 13, 6, 0).toIso8601String(),
            'location': 'Main hall',
            'category': 'Celebrations',
            'imageUrl': 'gs://private/poster.jpg',
          },
        ),
        nurseryId: 'nursery_a',
        classroomId: 'class_explorers',
        range: range,
      );
      expect(timed?.title, 'Nursery concert');
      expect(timed?.description, 'Songs in the hall');
      expect(timed?.location, 'Main hall');
      expect(timed?.startTime, '10:00 AM');
      expect(timed?.endTime, '11:30 AM');
      expect(timed?.dateTime, DateTime(2026, 11, 13, 10));
      expect(timed?.materialsRequired, isEmpty);
      expect(timed?.imageUrl, isNull);
      expect(
        decodeParentCalendarAnnouncement(
          document: const ParentDashboardDocument(
            id: 'nursery',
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
    },
  );

  test('month and child changes replace the previous events', () {
    gateway.addEvent(
      id: 'garden',
      title: 'Garden morning',
      startsAtUtc: DateTime.utc(2026, 11, 13, 4, 30),
    );
    gateway.addEvent(
      id: 'sprouts',
      title: 'Sprouts party',
      startsAtUtc: DateTime.utc(2026, 11, 14, 4, 30),
      audience: 'classroom',
      classroomIds: const ['class_sprouts'],
    );
    gateway.addEvent(
      id: 'explorers',
      title: 'Explorer morning',
      startsAtUtc: DateTime.utc(2026, 11, 15, 4, 30),
      audience: 'classroom',
      classroomIds: const ['class_explorers'],
    );
    gateway.addEvent(
      id: 'december',
      title: 'December concert',
      startsAtUtc: parentColomboMonthRange(2026, 11).endUtc,
    );

    controller.watch(_subject(_amayaId), 2026, 11);
    final listens = controller.activeSubscriptions;
    controller.watch(_subject(_amayaId), 2026, 11);
    expect(controller.activeSubscriptions, listens);
    gateway.emit();
    expect(
      controller.snapshot.events.map((event) => event.title),
      containsAll(['Garden morning', 'Explorer morning']),
    );
    expect(
      controller.snapshot.events.map((event) => event.title),
      isNot(contains('Sprouts party')),
    );

    controller.watch(_subject(_amayaId), 2026, 12);
    expect(controller.snapshot.isLoading, isTrue);
    expect(controller.snapshot.events, isEmpty);
    gateway.emit();
    expect(controller.snapshot.events.single.title, 'December concert');

    controller.watch(_subject(_kaelId), 2026, 11);
    expect(controller.snapshot.isLoading, isTrue);
    expect(controller.snapshot.events, isEmpty);
    gateway.emit();
    expect(
      controller.snapshot.events.map((event) => event.title),
      containsAll(['Garden morning', 'Sprouts party']),
    );
    expect(
      controller.snapshot.events.map((event) => event.title),
      isNot(contains('Explorer morning')),
    );
  });

  test('an empty month is ready and a stream error can be retried', () {
    controller.watch(_subject(_amayaId), 2026, 11);
    gateway.emit();
    expect(controller.snapshot.isReady, isTrue);
    expect(controller.snapshot.events, isEmpty);

    gateway.failEvents(
      const ParentDirectoryException(
        'You are offline. Events could not be loaded.',
      ),
    );
    expect(controller.snapshot.isFailure, isTrue);
    expect(controller.snapshot.events, isEmpty);
    expect(controller.activeSubscriptions, 0);

    controller.watch(_subject(_amayaId), 2026, 11);
    expect(controller.snapshot.isLoading, isTrue);
    gateway.addEvent(
      id: 'garden',
      title: 'Garden morning',
      startsAtUtc: DateTime.utc(2026, 11, 13, 4, 30),
    );
    gateway.emit();
    expect(controller.snapshot.events.single.title, 'Garden morning');

    gateway.denyEvents();
    expect(controller.snapshot.isPermissionDenied, isTrue);
    expect(controller.snapshot.events, isEmpty);
    expect(controller.activeSubscriptions, 0);
  });

  test('signing out drops the calendar snapshot', () {
    final auth = _ScriptedParentAuth(_parentA);
    final signedOut = ParentCalendarController(
      gateway: MemoryCalendarGateway(),
      authSession: auth,
    );
    addTearDown(signedOut.dispose);
    signedOut.watch(_subject(_amayaId), 2026, 11);
    expect(signedOut.activeSubscriptions, 3);
    auth.signOut();
    expect(signedOut.snapshot.isPermissionDenied, isTrue);
    expect(signedOut.snapshot.message, contains('Sign in is required'));
    expect(signedOut.snapshot.events, isEmpty);
    expect(signedOut.activeSubscriptions, 0);
  });

  test('dispose cancels the calendar listeners', () {
    final extra = ParentCalendarController(
      gateway: MemoryCalendarGateway(),
      authSession: FakeParentAuthSession(uid: _parentA),
    );
    extra.watch(_subject(_amayaId), 2026, 11);
    expect(extra.activeSubscriptions, 3);
    extra.dispose();
    expect(extra.activeSubscriptions, 0);
  });

  test('event writes stay on the RSVP document', () {
    final source = File(
      'lib/features/parent/data/calendar/firestore_parent_calendar_gateway.dart',
    ).readAsStringSync();
    final rules = File('docs/backend/parent/firestore.rules.parent.proposal')
        .readAsStringSync();

    expect(source.contains("collection('events')"), isTrue);
    expect(source.contains("collection('announcements')"), isTrue);
    expect(source.contains("collection('rsvps')"), isTrue);
    expect(source.contains('.limit('), isTrue);
    expect(source.contains('startAfter('), isTrue);
    expect(source.contains('rsvpRef.set('), isTrue);
    expect(source.contains('.update('), isFalse);
    expect(source.contains('.delete('), isFalse);

    final events = rules
        .split('match /events/{eventId}')
        .last
        .split('match /meals')
        .first;
    expect(events.contains('allow write: if false'), isTrue);
    expect(events.contains('match /rsvps/{rsvpUid}'), isTrue);
    expect(events.contains('request.auth.uid == rsvpUid'), isTrue);
    expect(
      events.contains("status in ['going', 'not_going', 'maybe']"),
      isTrue,
    );
    expect(rules.contains("visibility != 'private'"), isTrue);
  });

  testWidgets(
    'calendar shows this month and saves RSVP for the signed-in parent',
    (tester) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final now = DateTime.now();
      final month = parentColomboMonthRange(now.year, now.month);
      gateway
        ..addEvent(
          id: 'garden',
          title: 'Garden morning',
          startsAtUtc: DateTime.utc(now.year, now.month, now.day, 4, 30),
          requiresRsvp: true,
        )
        ..addEvent(
          id: 'later',
          title: 'Next month concert',
          startsAtUtc: month.endUtc,
        )
        ..addAnnouncement(
          id: 'picnic',
          title: 'Picnic notice',
          audience: 'parent',
        )
        ..addAnnouncement(
          id: 'private',
          title: 'Staff only briefing',
          audience: 'parent',
          visibility: 'private',
        );

      final repository = await _repository();
      addTearDown(repository.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: ParentChildScope(
            repository: repository,
            child: ParentEventsCalendarScreen(calendar: controller),
          ),
        ),
      );
      expect(find.byKey(const Key('parent_events_loading')), findsOneWidget);

      gateway.emit();
      expect(controller.snapshot.isReady, isTrue);
      expect(
        controller.snapshot.events.map((event) => event.title),
        contains('Garden morning'),
      );
      await tester.pump();
      await tester.tap(find.text('List View'));
      await tester.pump();

      expect(find.textContaining('Garden morning'), findsWidgets);
      expect(find.textContaining('Next month concert'), findsNothing);
      expect(find.text('Picnic notice', skipOffstage: false), findsOneWidget);
      expect(
        find.text('Staff only briefing', skipOffstage: false),
        findsNothing,
      );

      await tester.tap(find.textContaining('Garden morning').first);
      await tester.pumpAndSettle();
      final going = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Going'),
      );
      expect(going, findsOneWidget);
      await tester.tap(going);
      await tester.pump();

      expect(find.textContaining('RSVP for "Garden morning"'), findsOneWidget);
      expect(find.textContaining('(Local session state).'), findsNothing);
      expect(find.text('Current: Going'), findsOneWidget);
      expect(gateway.writes.single['status'], 'going');
      expect(gateway.eventTitle('garden'), 'Garden morning');

      gateway.offline = true;
      final maybe = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Maybe'),
      );
      await tester.tap(maybe);
      await tester.pump();
      expect(find.text('Current: Going'), findsOneWidget);
      expect(find.text(parentCalendarOfflineMessage), findsWidgets);
      expect(gateway.writes, hasLength(1));
    },
  );

  testWidgets('next month reloads and a failed query can be retried', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final now = parentColomboWallClock(DateTime.now());
    gateway.addEvent(
      id: 'garden',
      title: 'Garden morning',
      startsAtUtc: DateTime.utc(now.year, now.month, now.day, 4, 30),
      requiresRsvp: true,
    );
    final repository = await _repository();
    addTearDown(repository.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ParentChildScope(
          repository: repository,
          child: ParentEventsCalendarScreen(calendar: controller),
        ),
      ),
    );
    gateway.emit();
    await tester.pump();
    expect(controller.snapshot.events.single.title, 'Garden morning');
    await tester.ensureVisible(find.byTooltip('Next Month'));
    await tester.tap(find.byTooltip('Next Month'));
    await tester.pump();
    expect(find.byKey(const Key('parent_events_loading')), findsOneWidget);
    expect(find.textContaining('Garden morning'), findsNothing);

    gateway.failEvents(
      const ParentDirectoryException(
        'You are offline. Events could not be loaded.',
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('parent_events_failure')), findsOneWidget);
    expect(find.textContaining('offline'), findsOneWidget);

    await tester.tap(find.text('Try Again'));
    await tester.pump();
    expect(find.byKey(const Key('parent_events_loading')), findsOneWidget);
    gateway.emit();
    await tester.pump();
    expect(find.textContaining('No Events on'), findsOneWidget);
  });
}

ParentDashboardSubject _subject(String studentId) {
  return ParentDashboardSubject(
    studentId: studentId,
    nurseryId: 'nursery_a',
    classroomId: studentId == _kaelId ? 'class_sprouts' : 'class_explorers',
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

class MemoryCalendarGateway implements ParentCalendarGateway {
  final List<ParentDashboardDocument> events = [];
  final List<ParentDashboardDocument> announcements = [];
  final Map<String, ParentEventRsvp> rsvps = {};
  final List<Map<String, dynamic>> writes = [];
  final List<_EventQuery> _eventQueries = [];
  final List<_TextQuery> _announcementQueries = [];
  final List<_RsvpQuery> _rsvpQueries = [];
  bool offline = false;
  DateTime? lastStartAfter;

  void addEvent({
    required String id,
    required String title,
    required DateTime startsAtUtc,
    String audience = 'parent',
    List<String> classroomIds = const [],
    bool published = true,
    bool requiresRsvp = false,
    String nurseryId = 'nursery_a',
  }) {
    events.add(
      ParentDashboardDocument(
        id: id,
        data: {
          'published': published,
          'nurseryId': nurseryId,
          'audience': audience,
          'classroomIds': classroomIds,
          'title': title,
          'description': 'Published event',
          'startsAt': startsAtUtc.toIso8601String(),
          'requiresRsvp': requiresRsvp,
          'category': 'Celebrations',
        },
      ),
    );
  }

  void addAnnouncement({
    required String id,
    required String title,
    required String audience,
    String visibility = 'parents',
    String nurseryId = 'nursery_a',
  }) {
    announcements.add(
      ParentDashboardDocument(
        id: id,
        data: {
          'publicationStatus': 'published',
          'visibility': visibility,
          'nurseryId': nurseryId,
          'audience': audience,
          'title': title,
          'body': 'Please read this notice.',
        },
      ),
    );
  }

  String? eventTitle(String id) {
    for (final event in events) {
      if (event.id == id) return event.data['title'] as String?;
    }
    return null;
  }

  void failEvents(Object error) {
    for (final query in _eventQueries) {
      query.lane.fail(error);
    }
  }

  void denyEvents() {
    for (final query in _eventQueries) {
      query.lane.deny();
    }
  }

  void emit() {
    for (final query in _eventQueries) {
      query.lane.add(_eventPage(query));
    }
    for (final query in _announcementQueries) {
      query.lane.add(_announcementPage(query));
    }
    for (final query in _rsvpQueries) {
      query.lane.add(_rsvpPage(query));
    }
  }

  List<PreschoolEvent> _eventPage(_EventQuery query) {
    final decoded = <PreschoolEvent>[];
    for (final document in events) {
      final event = decodeParentCalendarEvent(
        document: document,
        nurseryId: query.nurseryId,
        classroomId: query.classroomId,
        range: query.range,
      );
      if (event != null) decoded.add(event);
    }
    decoded.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    final page = <PreschoolEvent>[];
    for (final event in decoded) {
      if (query.startAfter != null &&
          !_isAfterCursor(event, query.startAfter!)) {
        continue;
      }
      page.add(event);
      if (page.length == parentCalendarEventLimit) break;
    }
    return page;
  }

  bool _isAfterCursor(PreschoolEvent event, DateTime cursor) {
    final wall = event.dateTime;
    final instant = DateTime.utc(
      wall.year,
      wall.month,
      wall.day,
      wall.hour,
      wall.minute,
    ).subtract(parentColomboOffset);
    return instant.isAfter(cursor);
  }

  List<NurseryAnnouncement> _announcementPage(_TextQuery query) {
    final items = <NurseryAnnouncement>[];
    for (final document in announcements) {
      final item = decodeParentCalendarAnnouncement(
        document: document,
        nurseryId: query.nurseryId,
        classroomId: query.classroomId,
      );
      if (item != null) items.add(item);
      if (items.length == parentCalendarAnnouncementLimit) break;
    }
    return items;
  }

  List<ParentEventRsvp> _rsvpPage(_RsvpQuery query) {
    final items = <ParentEventRsvp>[];
    for (final item in rsvps.values) {
      final decoded = decodeParentEventRsvp(
        documentId: item.uid,
        data: {
          'eventId': item.eventId,
          'uid': item.uid,
          'studentId': item.studentId,
          'nurseryId': item.nurseryId,
          'status': item.status,
        },
        uid: query.uid,
        studentId: query.studentId,
        nurseryId: query.nurseryId,
      );
      if (decoded != null) items.add(decoded);
    }
    return items;
  }

  @override
  Stream<DirectoryRead<List<PreschoolEvent>>> watchEvents({
    required ParentDashboardSubject subject,
    required ParentCalendarRange range,
    DateTime? startAfterUtc,
  }) {
    lastStartAfter = startAfterUtc;
    final query = _EventQuery(
      nurseryId: subject.nurseryId,
      classroomId: subject.classroomId,
      range: range,
      startAfter: startAfterUtc,
      lane: _Lane<List<PreschoolEvent>>(),
    );
    _eventQueries.add(query);
    return query.lane.stream;
  }

  @override
  Stream<DirectoryRead<List<NurseryAnnouncement>>> watchAnnouncements({
    required ParentDashboardSubject subject,
  }) {
    final query = _TextQuery(
      nurseryId: subject.nurseryId,
      classroomId: subject.classroomId,
      lane: _Lane<List<NurseryAnnouncement>>(),
    );
    _announcementQueries.add(query);
    return query.lane.stream;
  }

  @override
  Stream<DirectoryRead<List<ParentEventRsvp>>> watchRsvps({
    required String uid,
    required ParentDashboardSubject subject,
  }) {
    final query = _RsvpQuery(
      uid: uid,
      studentId: subject.studentId,
      nurseryId: subject.nurseryId,
      lane: _Lane<List<ParentEventRsvp>>(),
    );
    _rsvpQueries.add(query);
    return query.lane.stream;
  }

  @override
  Future<DirectoryRead<ParentEventRsvp>> submitRsvp({
    required String uid,
    required ParentDashboardSubject subject,
    required String eventId,
    required String status,
  }) async {
    final stored = parentRsvpStored(status);
    if (stored == null) return const DirectoryDenied();
    if (offline) {
      throw const ParentDirectoryException(parentCalendarOfflineMessage);
    }
    final next = ParentEventRsvp(
      eventId: eventId,
      uid: uid,
      studentId: subject.studentId,
      nurseryId: subject.nurseryId,
      status: stored,
    );
    rsvps['$uid|$eventId'] = next;
    writes.add({
      'eventId': next.eventId,
      'uid': next.uid,
      'studentId': next.studentId,
      'nurseryId': next.nurseryId,
      'status': next.status,
    });
    return DirectoryHit(next);
  }
}

class _EventQuery {
  _EventQuery({
    required this.nurseryId,
    required this.classroomId,
    required this.range,
    required this.startAfter,
    required this.lane,
  });

  final String nurseryId;
  final String classroomId;
  final ParentCalendarRange range;
  final DateTime? startAfter;
  final _Lane<List<PreschoolEvent>> lane;
}

class _TextQuery {
  _TextQuery({
    required this.nurseryId,
    required this.classroomId,
    required this.lane,
  });

  final String nurseryId;
  final String classroomId;
  final _Lane<List<NurseryAnnouncement>> lane;
}

class _RsvpQuery {
  _RsvpQuery({
    required this.uid,
    required this.studentId,
    required this.nurseryId,
    required this.lane,
  });

  final String uid;
  final String studentId;
  final String nurseryId;
  final _Lane<List<ParentEventRsvp>> lane;
}

class _Lane<T> {
  final StreamController<DirectoryRead<T>> _controller =
      StreamController<DirectoryRead<T>>.broadcast(sync: true);

  Stream<DirectoryRead<T>> get stream => _controller.stream;

  void add(T value) {
    if (_controller.isClosed) return;
    _controller.add(DirectoryHit(value));
  }

  void fail(Object error) {
    if (_controller.isClosed) return;
    _controller.addError(error);
  }

  void deny() {
    if (_controller.isClosed) return;
    _controller.add(DirectoryDenied<T>());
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
