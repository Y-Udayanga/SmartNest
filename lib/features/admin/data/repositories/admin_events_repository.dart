import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/admin_event_model.dart';
import '../models/admin_models.dart';
import 'admin_repository.dart';
import 'admin_student_callable.dart';

typedef WatchNurseryEvents = Stream<List<AdminDocument>> Function(
  String nurseryId,
);

abstract class AdminEventsRepository extends ChangeNotifier {
  AdminEventsRepository(this.session);
  final AdminRepository session;

  static AdminEventsRepository forAdmin(AdminRepository session) {
    if (session is MockAdminRepository) {
      return MockAdminEventsRepository(session);
    }
    return FirestoreAdminEventsRepository(
      session: session,
      watch: (nurseryId) => FirebaseFirestore.instance
          .collection('events')
          .where('nurseryId', isEqualTo: nurseryId)
          .snapshots(includeMetadataChanges: true)
          .where(
            (snapshot) =>
                !snapshot.metadata.isFromCache &&
                !snapshot.metadata.hasPendingWrites,
          )
          .map(
            (snapshot) => [
              for (final doc in snapshot.docs)
                AdminDocument(doc.id, doc.data()),
            ],
          ),
      write: callAdminNurseryEvents,
    );
  }

  List<AdminEventModel> get events;
  bool get loading;
  String? get error;
  bool get canManage =>
      !session.isLoading &&
      session.error == null &&
      session.nursery.id.isNotEmpty;
  Future<String?> save(AdminEventModel event, {required bool creating});
  Future<String?> archive(String eventId);
}

class FirestoreAdminEventsRepository extends AdminEventsRepository {
  FirestoreAdminEventsRepository({
    required AdminRepository session,
    required this._watch,
    required this._write,
  }) : super(session) {
    session.addListener(_sessionChanged);
    _sessionChanged();
  }

  final WatchNurseryEvents _watch;
  final AdminWriteCallable _write;
  StreamSubscription<List<AdminDocument>>? _subscription;
  List<AdminEventModel> _events = const [];
  String? _nurseryId;
  String? _error;
  bool _loading = true;
  bool _disposed = false;
  int _generation = 0;

  @override
  List<AdminEventModel> get events => _events;
  @override
  bool get loading => _loading;
  @override
  String? get error => _error;

  void _sessionChanged() {
    if (_disposed) return;
    final nursery = canManage ? session.nursery.id : null;
    if (nursery == _nurseryId && _subscription != null) return;
    _generation++;
    unawaited(_subscription?.cancel());
    _subscription = null;
    _nurseryId = nursery;
    _events = const [];
    _error = session.error?.message;
    _loading = session.isLoading || nursery != null;
    final generation = _generation;
    if (nursery != null) {
      try {
        final subscription = _watch(nursery).listen(
          (documents) {
            if (_disposed || generation != _generation) return;
            try {
              if (documents.any((doc) => doc.data['nurseryId'] != nursery)) {
                throw const FormatException('Invalid event scope');
              }
              final events = documents.map(mapAdminEvent).toList()
                ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
              _events = List.unmodifiable(events);
              _error = null;
              _loading = false;
              notifyListeners();
            } catch (_) {
              _fail('Some event records could not be read.');
            }
          },
          onError: (Object failure) {
            if (!_disposed && generation == _generation) {
              _fail('Nursery events could not be loaded.');
            }
          },
          onDone: () {
            if (!_disposed && generation == _generation) {
              _fail(
                'The event connection closed. Reopen this screen to retry.',
              );
            }
          },
        );
        if (_disposed || generation != _generation) {
          unawaited(subscription.cancel());
        } else {
          _subscription = subscription;
        }
      } catch (_) {
        _fail('Nursery events could not be loaded.');
      }
    }
    notifyListeners();
  }

  void _fail(String message) {
    _generation++;
    unawaited(_subscription?.cancel());
    _subscription = null;
    _events = const [];
    _error = message;
    _loading = false;
    if (!_disposed) notifyListeners();
  }

  @override
  Future<String?> save(AdminEventModel event, {required bool creating}) =>
      _submit({
        'action': creating ? 'create' : 'update',
        if (!creating) 'eventId': event.id,
        'event': {
          'title': event.title,
          'description': event.description,
          'location': event.location,
          'category': event.category,
          'timezone': AdminEventModel.timezone,
          'startsLocal': AdminEventModel.localSchedule(event.startsAt),
          'endsLocal': event.endsAt == null
              ? null
              : AdminEventModel.localSchedule(event.endsAt!),
          'status': event.status.name,
          'audience': event.audience.name,
          'classroomIds': event.classroomIds,
          'rsvpEnabled': event.rsvpEnabled,
          'rsvpClosesLocal': event.rsvpEnabled && event.rsvpClosesAt != null
              ? AdminEventModel.localSchedule(event.rsvpClosesAt!)
              : null,
        },
      });

  @override
  Future<String?> archive(String eventId) =>
      _submit({'action': 'archive', 'eventId': eventId});

  Future<String?> _submit(Map<String, Object?> data) async {
    if (_disposed || !canManage || _nurseryId == null) {
      return 'Sign in to manage nursery events.';
    }
    final generation = _generation;
    try {
      await _write(data);
      if (!_disposed && generation == _generation) return null;
      return 'The admin session changed. Reopen the event screen.';
    } on AdminStudentWriteException catch (failure) {
      return failure.message;
    } catch (_) {
      return 'The event service is unavailable. Refresh the list before retrying.';
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    session.removeListener(_sessionChanged);
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}

class MockAdminEventsRepository extends AdminEventsRepository {
  MockAdminEventsRepository(this.demo, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(demo);
  final MockAdminRepository demo;
  final DateTime Function() _clock;
  int _sequence = 0;

  @override
  List<AdminEventModel> get events => List.unmodifiable(demo.demoEvents);
  @override
  bool get loading => false;
  @override
  String? get error => null;

  @override
  Future<String?> save(AdminEventModel event, {required bool creating}) async {
    final index = demo.demoEvents.indexWhere((entry) => entry.id == event.id);
    if (!creating && index < 0) return 'Event was not found.';
    final previous = creating ? null : demo.demoEvents[index];
    if (previous?.status == AdminEventStatus.archived) {
      return 'Archived events cannot be edited.';
    }
    final error = event.validate(now: _clock(), previous: previous);
    if (error != null) return error;
    if (event.classroomIds.any(
      (id) => demo.getClassroomById(id)?.status != ClassroomStatus.active,
    )) {
      return 'Choose existing active classrooms.';
    }
    if (creating) {
      String next;
      do {
        next = 'demo-event-${++_sequence}';
      } while (demo.demoEvents.any((entry) => entry.id == next));
      demo.demoEvents.add(
        event.copyWith(
          id: next,
          classroomIds: List.unmodifiable(event.classroomIds),
        ),
      );
    } else {
      demo.demoEvents[index] = event.copyWith(
        classroomIds: List.unmodifiable(event.classroomIds),
      );
    }
    notifyListeners();
    return null;
  }

  @override
  Future<String?> archive(String eventId) async {
    final index = demo.demoEvents.indexWhere((event) => event.id == eventId);
    if (index < 0) return 'Event was not found.';
    demo.demoEvents[index] = demo.demoEvents[index].copyWith(
      status: AdminEventStatus.archived,
    );
    notifyListeners();
    return null;
  }
}

AdminEventModel mapAdminEvent(AdminDocument document) {
  final data = document.data;
  String text(String key, {String fallback = ''}) {
    final value = data[key];
    if (value == null) return fallback;
    if (value is! String) throw FormatException('Invalid event $key');
    return value;
  }

  DateTime? date(String key, {bool required = false}) {
    final value = data[key];
    if (value == null && !required) return null;
    if (value is! Timestamp) throw FormatException('Invalid event $key');
    return value.toDate().toUtc();
  }

  final statusName =
      data['status'] ?? (data['published'] == true ? 'published' : 'draft');
  final status = AdminEventStatus.values
      .where((value) => value.name == statusName)
      .firstOrNull;
  final audience = AdminEventAudience.values
      .where((value) => value.name == data['audience'])
      .firstOrNull;
  final ids = data['classroomIds'] ?? const <String>[];
  final rsvp = data['rsvpEnabled'] ?? false;
  if (status == null ||
      audience == null ||
      ids is! List ||
      ids.any((id) => id is! String) ||
      (data['timezone'] != null &&
          data['timezone'] != AdminEventModel.timezone) ||
      rsvp is! bool ||
      data['published'] != (status == AdminEventStatus.published)) {
    throw const FormatException('Invalid event');
  }
  return AdminEventModel(
    id: document.id,
    title: text('title'),
    description: text('description'),
    location: text('location'),
    category: text('category', fallback: 'School Events'),
    startsAt: date('startsAt', required: true)!,
    endsAt: date('endsAt'),
    status: status,
    audience: audience,
    classroomIds: List<String>.unmodifiable(ids),
    rsvpEnabled: rsvp,
    rsvpClosesAt: date('rsvpClosesAt'),
  );
}
