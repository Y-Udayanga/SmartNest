import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smartnest/features/admin/data/models/admin_event_model.dart';
import 'package:smartnest/features/admin/data/models/admin_models.dart';
import 'package:smartnest/features/admin/data/repositories/admin_events_repository.dart';
import 'package:smartnest/features/admin/data/repositories/admin_repository.dart';
import 'package:smartnest/features/admin/presentation/screens/admin_events_screen.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('Colombo schedules round-trip without the device time zone', () {
    final instant = DateTime.utc(2030, 1, 2, 4);
    expect(AdminEventModel.localSchedule(instant), '2030-01-02T09:30');
    expect(
      AdminEventModel.instantFromColombo(DateTime(2030, 1, 2, 9, 30)),
      instant,
    );
    final event = _event();
    expect(event.canRsvp(DateTime.utc(2029, 1, 1)), isTrue);
    expect(event.canRsvp(event.rsvpClosesAt!), isFalse);
    expect(event.validate(now: event.startsAt), contains('future'));
    expect(
      event
          .copyWith(audience: AdminEventAudience.classrooms)
          .validate(now: DateTime.utc(2029)),
      contains('classroom'),
    );
    expect(
      event.copyWith(endsAt: event.startsAt).validate(now: DateTime.utc(2029)),
      contains('end after'),
    );
  });

  test('Firestore event updates are scoped, cancellable, and isolated from other admin reads', () async {
    final session = _Session();
    final streams = <String, StreamController<List<AdminDocument>>>{};
    final allStreams = <StreamController<List<AdminDocument>>>[];
    final watched = <String>[];
    final cancelled = <String>[];
    final writes = <Map<String, Object?>>[];
    final repository = FirestoreAdminEventsRepository(
      session: session,
      watch: (nurseryId) {
        watched.add(nurseryId);
        final stream = StreamController<List<AdminDocument>>(
          onCancel: () => cancelled.add(nurseryId),
        );
        allStreams.add(stream);
        streams[nurseryId] = stream;
        return stream.stream;
      },
      write: (data) async => writes.add(data),
    );
    addTearDown(() async {
      repository.dispose();
      session.dispose();
      for (final stream in allStreams) {
        await stream.close();
      }
    });
    expect(repository.loading, isTrue);
    streams['north']!.add([_document('north')]);
    await _flush();
    expect(repository.events.single.title, 'Nursery gathering');
    expect(repository.loading, isFalse);
    expect(await repository.save(_event(), creating: true), isNull);
    expect(writes.single.keys, unorderedEquals(['action', 'event']));
    final payload = writes.single['event'] as Map;
    expect(payload['startsLocal'], '2030-01-02T09:30');
    expect(payload['timezone'], 'Asia/Colombo');
    expect(payload.containsKey('nurseryId'), isFalse);
    expect(payload.containsKey('createdBy'), isFalse);
    expect(await repository.archive('event-1'), isNull);
    expect(writes.last, {'action': 'archive', 'eventId': 'event-1'});
    expect(repository.events.single.status, AdminEventStatus.published);

    session.scope = 'south';
    session.notifyListeners();
    expect(repository.events, isEmpty);
    expect(cancelled, contains('north'));
    expect(watched, ['north', 'south']);
    streams['south']!.add([_document('north')]);
    await _flush();
    expect(repository.events, isEmpty);
    expect(repository.error, isNotNull);
    expect(session.error, isNull);
  });

  test(
    'demo event archive retains the record and rejects missing classrooms',
    () async {
      final session = MockAdminRepository();
      final repository = MockAdminEventsRepository(
        session,
        clock: () => DateTime.utc(2029),
      );
      addTearDown(() {
        repository.dispose();
        session.dispose();
      });
      final invalid = _event().copyWith(
        audience: AdminEventAudience.classrooms,
        classroomIds: ['deleted-room'],
      );
      expect(
        await repository.save(invalid, creating: true),
        contains('active classrooms'),
      );
      expect(await repository.save(_event(), creating: true), isNull);
      final saved = repository.events.single;
      expect(saved.id, startsWith('demo-event-'));
      expect(
        await repository.save(
          saved.copyWith(title: 'Edited event'),
          creating: false,
        ),
        isNull,
      );
      expect(repository.events.single.title, 'Edited event');
      expect(await repository.archive(saved.id), isNull);
      expect(repository.events.single.id, saved.id);
      expect(repository.events.single.status, AdminEventStatus.archived);
      expect(
        await repository.save(saved, creating: false),
        contains('cannot be edited'),
      );
    },
  );

  testWidgets('compact admin event screen creates a draft through the form', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final session = MockAdminRepository();
    final repository = MockAdminEventsRepository(session);
    addTearDown(() {
      repository.dispose();
      session.dispose();
    });
    await tester.pumpWidget(
      MaterialApp(home: AdminEventsScreen(repository: repository)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create event'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Family morning');
    await tester.enterText(find.byType(TextFormField).at(1), 'Nursery hall');
    await tester.scrollUntilVisible(
      find.text('Save event'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Save event'));
    await tester.pumpAndSettle();
    expect(repository.events.single.title, 'Family morning');
    expect(repository.events.single.status, AdminEventStatus.draft);
    expect(find.text('Family morning'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

AdminEventModel _event() => AdminEventModel(
  id: 'event-1',
  title: 'Nursery gathering',
  location: 'Main hall',
  startsAt: DateTime.utc(2030, 1, 2, 4),
  endsAt: DateTime.utc(2030, 1, 2, 5),
  status: AdminEventStatus.published,
  rsvpEnabled: true,
  rsvpClosesAt: DateTime.utc(2030, 1, 1),
);

AdminDocument _document(String nurseryId) => AdminDocument('event-1', {
  'nurseryId': nurseryId,
  'title': 'Nursery gathering',
  'location': 'Main hall',
  'timezone': 'Asia/Colombo',
  'startsAt': Timestamp.fromDate(DateTime.utc(2030, 1, 2, 4)),
  'endsAt': Timestamp.fromDate(DateTime.utc(2030, 1, 2, 5)),
  'status': 'published',
  'published': true,
  'audience': 'nursery',
  'classroomIds': <String>[],
  'rsvpEnabled': false,
});

class _Session extends AdminRepository {
  String scope = 'north';
  @override
  NurseryModel get nursery => NurseryModel(
    id: scope,
    name: scope,
    tagline: '',
    address: '',
    phone: '',
    email: '',
    website: '',
    principalName: '',
    licenseNumber: '',
  );
}
