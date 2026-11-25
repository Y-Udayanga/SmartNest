import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../data/models/event_model.dart';
import '../dashboard/parent_dashboard_codec.dart';
import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import 'parent_calendar_codec.dart';
import 'parent_calendar_gateway.dart';

/// Live calendar reads and parent RSVP writes.
///
/// Event and announcement documents are never updated. An RSVP is one `set`
/// on `events/{eventId}/rsvps/{uid}`.
class FirestoreParentCalendarGateway implements ParentCalendarGateway {
  FirestoreParentCalendarGateway({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Stream<DirectoryRead<List<PreschoolEvent>>> watchEvents({
    required ParentDashboardSubject subject,
    required ParentCalendarRange range,
    DateTime? startAfterUtc,
  }) {
    final nurseryId = subject.nurseryId.trim();
    final classroomId = subject.classroomId.trim();
    final streams = <Stream<DirectoryRead<List<PreschoolEvent>>>>[
      _events(
        nurseryId: nurseryId,
        classroomId: classroomId,
        range: range,
        startAfterUtc: startAfterUtc,
        classroomOnly: false,
      ),
    ];
    if (classroomId.isNotEmpty) {
      streams.add(
        _events(
          nurseryId: nurseryId,
          classroomId: classroomId,
          range: range,
          startAfterUtc: startAfterUtc,
          classroomOnly: true,
        ),
      );
    }
    return _merge(streams, parentCalendarEventLimit, (event) => event.id);
  }

  @override
  Stream<DirectoryRead<List<NurseryAnnouncement>>> watchAnnouncements({
    required ParentDashboardSubject subject,
  }) {
    final nurseryId = subject.nurseryId.trim();
    final classroomId = subject.classroomId.trim();
    final streams = <Stream<DirectoryRead<List<NurseryAnnouncement>>>>[
      _announcements(nurseryId, classroomId, 'parent'),
      _announcements(nurseryId, classroomId, 'all'),
      _announcements(nurseryId, classroomId, 'nursery'),
    ];
    if (classroomId.isNotEmpty) {
      streams.add(_announcements(nurseryId, classroomId, 'classroom'));
    }
    return _merge(streams, parentCalendarAnnouncementLimit, (item) => item.id);
  }

  @override
  Stream<DirectoryRead<List<ParentEventRsvp>>> watchRsvps({
    required String uid,
    required ParentDashboardSubject subject,
  }) {
    final owner = uid.trim();
    final studentId = subject.studentId.trim();
    final nurseryId = subject.nurseryId.trim();
    final query = _firestore
        .collectionGroup('rsvps')
        .where('uid', isEqualTo: owner)
        .where('nurseryId', isEqualTo: nurseryId)
        .where('studentId', isEqualTo: studentId)
        .limit(parentCalendarRsvpLimit);
    return query.snapshots().transform(
      StreamTransformer.fromHandlers(
        handleData: (snapshot, sink) {
          final rsvps = <ParentEventRsvp>[];
          for (final doc in snapshot.docs) {
            final decoded = decodeParentEventRsvp(
              documentId: doc.id,
              data: _plainMap(doc.data()),
              uid: owner,
              studentId: studentId,
              nurseryId: nurseryId,
            );
            if (decoded != null) rsvps.add(decoded);
          }
          sink.add(DirectoryHit(rsvps));
        },
        handleError: (error, stack, sink) {
          if (error is FirebaseException &&
              (error.code == 'permission-denied' ||
                  error.code == 'failed-precondition' ||
                  error.code == 'unauthenticated')) {
            sink.add(const DirectoryHit(<ParentEventRsvp>[]));
          } else {
            _onError(error, sink);
          }
        },
      ),
    );
  }

  @override
  Future<DirectoryRead<ParentEventRsvp>> submitRsvp({
    required String uid,
    required ParentDashboardSubject subject,
    required String eventId,
    required String status,
  }) async {
    final owner = uid.trim();
    final studentId = subject.studentId.trim();
    final nurseryId = subject.nurseryId.trim();
    final id = eventId.trim();
    final stored = parentRsvpStored(status);
    if (owner.isEmpty ||
        studentId.isEmpty ||
        nurseryId.isEmpty ||
        id.isEmpty ||
        id.contains('/') ||
        stored == null) {
      return const DirectoryDenied();
    }
    final rsvpRef = _firestore
        .collection('events')
        .doc(id)
        .collection('rsvps')
        .doc(owner);
    final next = ParentEventRsvp(
      eventId: id,
      uid: owner,
      studentId: studentId,
      nurseryId: nurseryId,
      status: stored,
    );
    try {
      await rsvpRef.set({
        'eventId': next.eventId,
        'uid': next.uid,
        'studentId': next.studentId,
        'nurseryId': next.nurseryId,
        'status': next.status,
      });
      return DirectoryHit(next);
    } catch (error) {
      final denied = _denied<ParentEventRsvp>(error);
      if (denied != null) return denied;
      throw _failure(error, write: true);
    }
  }

  Stream<DirectoryRead<List<PreschoolEvent>>> _events({
    required String nurseryId,
    required String classroomId,
    required ParentCalendarRange range,
    required DateTime? startAfterUtc,
    required bool classroomOnly,
  }) {
    Query<Map<String, dynamic>> query = _firestore
        .collection('events')
        .where('nurseryId', isEqualTo: nurseryId)
        .where('published', isEqualTo: true);
    if (classroomOnly) {
      query = query.where('classroomIds', arrayContains: classroomId);
    }
    query = query
        .where(
          'startsAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(range.startUtc),
        )
        .where('startsAt', isLessThan: Timestamp.fromDate(range.endUtc))
        .orderBy('startsAt');
    if (startAfterUtc != null) {
      query = query.startAfter([Timestamp.fromDate(startAfterUtc.toUtc())]);
    }
    query = query.limit(parentCalendarEventLimit);
    return query.snapshots().transform(
      StreamTransformer.fromHandlers(
        handleData: (snapshot, sink) {
          final events = <PreschoolEvent>[];
          final seen = <String>{};
          for (final doc in snapshot.docs) {
            if (!seen.add(doc.id)) continue;
            final decoded = decodeParentCalendarEvent(
              document: ParentDashboardDocument(
                id: doc.id,
                data: _plainMap(doc.data()),
              ),
              nurseryId: nurseryId,
              classroomId: classroomOnly ? classroomId : '',
              range: range,
            );
            if (decoded != null) events.add(decoded);
          }
          sink.add(DirectoryHit(events));
        },
        handleError: (error, stack, sink) => _onError(error, sink),
      ),
    );
  }

  Stream<DirectoryRead<List<NurseryAnnouncement>>> _announcements(
    String nurseryId,
    String classroomId,
    String audience,
  ) {
    Query<Map<String, dynamic>> query = _firestore
        .collection('announcements')
        .where('visibility', isEqualTo: 'parent')
        .where('nurseryId', isEqualTo: nurseryId)
        .where('publicationStatus', isEqualTo: 'published')
        .where('audience', isEqualTo: audience);
    if (audience == 'classroom') {
      query = query.where('classroomIds', arrayContains: classroomId);
    }
    query = query.limit(parentCalendarAnnouncementLimit);
    return query.snapshots().transform(
      StreamTransformer.fromHandlers(
        handleData: (snapshot, sink) {
          final items = <NurseryAnnouncement>[];
          final seen = <String>{};
          for (final doc in snapshot.docs) {
            if (!seen.add(doc.id)) continue;
            final decoded = decodeParentCalendarAnnouncement(
              document: ParentDashboardDocument(
                id: doc.id,
                data: _plainMap(doc.data()),
              ),
              nurseryId: nurseryId,
              classroomId: audience == 'classroom' ? classroomId : '',
            );
            if (decoded != null) items.add(decoded);
          }
          sink.add(DirectoryHit(items));
        },
        handleError: (error, stack, sink) => _onError(error, sink),
      ),
    );
  }

  Stream<DirectoryRead<List<T>>> _merge<T>(
    List<Stream<DirectoryRead<List<T>>>> sources,
    int limit,
    String Function(T item) idOf,
  ) {
    final controller = StreamController<DirectoryRead<List<T>>>();
    final latest = List<DirectoryRead<List<T>>?>.filled(sources.length, null);
    final broken = List<bool>.filled(sources.length, false);
    final subscriptions = <StreamSubscription<DirectoryRead<List<T>>>>[];
    var denied = false;
    Object? failure;
    controller.onListen = () {
      for (var index = 0; index < sources.length; index++) {
        final slot = index;
        subscriptions.add(
          sources[slot].listen(
            (value) {
              if (denied || controller.isClosed) return;
              if (value is DirectoryDenied<List<T>>) {
                denied = true;
                controller.add(DirectoryDenied<List<T>>());
                return;
              }
              latest[slot] = value;
              _publishMerged(controller, latest, broken, limit, idOf, failure);
            },
            onError: (Object error, StackTrace stack) {
              if (denied || controller.isClosed) return;
              broken[slot] = true;
              latest[slot] = DirectoryHit<List<T>>(<T>[]);
              failure = error;
              _publishMerged(controller, latest, broken, limit, idOf, failure);
            },
          ),
        );
      }
    };
    controller.onCancel = () async {
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
    };
    return controller.stream;
  }

  void _publishMerged<T>(
    StreamController<DirectoryRead<List<T>>> controller,
    List<DirectoryRead<List<T>>?> latest,
    List<bool> broken,
    int limit,
    String Function(T item) idOf,
    Object? failure,
  ) {
    if (controller.isClosed || latest.any((item) => item == null)) return;
    if (broken.every((item) => item)) {
      controller.addError(
        failure ??
            const ParentDirectoryException('Events could not be loaded.'),
      );
      return;
    }
    final seen = <String>{};
    final items = <T>[];
    for (var index = 0; index < latest.length; index++) {
      if (broken[index]) continue;
      final item = latest[index];
      if (item is! DirectoryHit<List<T>>) continue;
      for (final value in item.value) {
        if (seen.add(idOf(value))) items.add(value);
      }
    }
    controller.add(
      DirectoryHit(items.length <= limit ? items : items.take(limit).toList()),
    );
  }

  void _onError<T>(Object error, EventSink<DirectoryRead<List<T>>> sink) {
    final denied = _denied<List<T>>(error);
    if (denied != null) {
      sink.add(denied);
      return;
    }
    sink.addError(_failure(error, write: false));
  }

  DirectoryDenied<T>? _denied<T>(Object error) {
    if (error is FirebaseException &&
        (error.code == 'permission-denied' ||
            error.code == 'unauthenticated')) {
      return DirectoryDenied<T>();
    }
    return null;
  }

  ParentDirectoryException _failure(Object error, {required bool write}) {
    final offline =
        error is FirebaseException &&
        (error.code == 'unavailable' ||
            error.code == 'deadline-exceeded' ||
            error.code == 'network-request-failed');
    if (write) {
      return ParentDirectoryException(
        offline
            ? parentCalendarOfflineMessage
            : 'This RSVP could not be saved.',
      );
    }
    return ParentDirectoryException(
      offline
          ? 'You are offline. Events could not be loaded.'
          : 'Events could not be loaded.',
    );
  }

  Map<String, dynamic> _plainMap(Map<String, dynamic> data) {
    return data.map((key, value) => MapEntry(key, _plainValue(value)));
  }

  dynamic _plainValue(dynamic value) {
    if (value is Timestamp) return value.toDate().toUtc().toIso8601String();
    if (value is Map) {
      return value.map(
        (key, nested) => MapEntry(key.toString(), _plainValue(nested)),
      );
    }
    if (value is List) return value.map(_plainValue).toList();
    return value;
  }
}
