import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../data/models/activity_model.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../../data/models/event_model.dart';
import '../models/parent_dashboard_snapshot.dart';
import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import 'parent_dashboard_codec.dart';
import 'parent_dashboard_gateway.dart';

/// Live dashboard adapter.
///
/// Attendance is one deterministic document. The other listeners are bounded
/// queries that already include the nursery, publication, and child or
/// classroom constraint. This class does not list `students`.
class FirestoreParentDashboardGateway implements ParentDashboardGateway {
  FirestoreParentDashboardGateway({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Stream<DirectoryRead<AttendanceRecord?>> watchTodayAttendance({
    required ParentDashboardSubject subject,
    required String dayKey,
  }) {
    final studentId = subject.studentId.trim();
    final nurseryId = subject.nurseryId.trim();
    final day = DateTime.parse(dayKey);
    // Querying a scoped empty register is authorized; reading a missing document
    // cannot prove ownership under resource-based Firestore rules.
    final query = _firestore
        .collection('attendance')
        .where('nurseryId', isEqualTo: nurseryId)
        .where('studentId', isEqualTo: studentId)
        .where(
          'date',
          isEqualTo: Timestamp.fromDate(
            DateTime.utc(day.year, day.month, day.day),
          ),
        )
        .limit(1);
    return query.snapshots().transform(
      StreamTransformer.fromHandlers(
        handleData: (snapshot, sink) {
          final document = snapshot.docs.firstOrNull;
          sink.add(
            DirectoryHit(
              document == null
                  ? null
                  : decodeParentAttendance(
                      documentId: document.id,
                      data: _plainMap(document.data()),
                      studentId: studentId,
                      nurseryId: nurseryId,
                      dayKey: dayKey,
                    ),
            ),
          );
        },
        handleError: _handleError<AttendanceRecord?>,
      ),
    );
  }

  @override
  Stream<DirectoryRead<List<ActivityModel>>> watchPublishedActivities({
    required ParentDashboardSubject subject,
    required String dayKey,
  }) {
    final classroomId = subject.classroomId.trim();
    final nurseryId = subject.nurseryId.trim();
    final studentId = subject.studentId.trim();
    final Query<Map<String, dynamic>> query = classroomId.isEmpty
        ? _firestore
              .collection('daily_activities')
              .where('nurseryId', isEqualTo: nurseryId)
              .where('publicationStatus', isEqualTo: 'published')
              .where('studentIds', arrayContains: studentId)
              .where('date', isEqualTo: dayKey)
              .limit(parentDashboardActivityLimit)
        : _firestore
              .collection('daily_activities')
              .where('nurseryId', isEqualTo: nurseryId)
              .where('classId', isEqualTo: classroomId)
              .where('publicationStatus', isEqualTo: 'published')
              .where('date', isEqualTo: dayKey)
              .where('studentIds', arrayContains: studentId)
              .limit(parentDashboardActivityLimit);
    return _query(query, (document) {
      return decodeParentActivity(
        document: document,
        studentId: subject.studentId,
        nurseryId: subject.nurseryId,
        classroomId: classroomId,
        dayKey: dayKey,
      );
    });
  }

  @override
  Stream<DirectoryRead<List<ParentAnnouncement>>> watchPublishedAnnouncements({
    required ParentDashboardSubject subject,
  }) {
    final nurseryId = subject.nurseryId.trim();
    final classroomId = subject.classroomId.trim();
    final streams = <Stream<DirectoryRead<List<ParentAnnouncement>>>>[
      _announcementQuery(nurseryId, 'parent'),
      _announcementQuery(nurseryId, 'all'),
      _announcementQuery(nurseryId, 'nursery'),
    ];
    if (classroomId.isNotEmpty) {
      streams.add(
        _query(
          _firestore
              .collection('announcements')
              .where('visibility', isEqualTo: 'parent')
              .where('nurseryId', isEqualTo: nurseryId)
              .where('publicationStatus', isEqualTo: 'published')
              .where('audience', isEqualTo: 'classroom')
              .where('classroomIds', arrayContains: classroomId)
              .limit(parentDashboardAnnouncementLimit),
          (document) => decodeParentAnnouncement(
            document: document,
            nurseryId: nurseryId,
            classroomId: classroomId,
          ),
        ),
      );
    }
    return _merge(streams, (parts) {
      final seen = <String>{};
      final items = <ParentAnnouncement>[];
      for (final part in parts) {
        for (final item in part) {
          if (seen.add(item.id)) items.add(item);
        }
      }
      return capParentDashboard(items, parentDashboardAnnouncementLimit);
    });
  }

  @override
  Stream<DirectoryRead<List<PreschoolEvent>>> watchUpcomingEvents({
    required ParentDashboardSubject subject,
    required DateTime startOfToday,
  }) {
    final nurseryId = subject.nurseryId.trim();
    final classroomId = subject.classroomId.trim();
    final streams = <Stream<DirectoryRead<List<PreschoolEvent>>>>[
      _eventQuery(
        nurseryId: nurseryId,
        classroomId: classroomId,
        startOfToday: startOfToday,
        classroomOnly: false,
      ),
    ];
    if (classroomId.isNotEmpty) {
      streams.add(
        _eventQuery(
          nurseryId: nurseryId,
          classroomId: classroomId,
          startOfToday: startOfToday,
          classroomOnly: true,
        ),
      );
    }
    return _merge(streams, (parts) {
      final seen = <String>{};
      final items = <PreschoolEvent>[];
      for (final part in parts) {
        for (final item in part) {
          if (seen.add(item.id)) items.add(item);
        }
      }
      items.sort((a, b) => a.dateTime.compareTo(b.dateTime));
      return capParentDashboard(items, parentDashboardEventLimit);
    });
  }

  Stream<DirectoryRead<List<ParentAnnouncement>>> _announcementQuery(
    String nurseryId,
    String audience,
  ) {
    return _query(
      _firestore
          .collection('announcements')
          .where('visibility', isEqualTo: 'parent')
          .where('nurseryId', isEqualTo: nurseryId)
          .where('publicationStatus', isEqualTo: 'published')
          .where('audience', isEqualTo: audience)
          .limit(parentDashboardAnnouncementLimit),
      (document) => decodeParentAnnouncement(
        document: document,
        nurseryId: nurseryId,
        classroomId: '',
      ),
    );
  }

  Stream<DirectoryRead<List<PreschoolEvent>>> _eventQuery({
    required String nurseryId,
    required String classroomId,
    required DateTime startOfToday,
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
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfToday),
        )
        .orderBy('startsAt')
        .limit(parentDashboardEventLimit);
    return _query(query, (document) {
      return decodeParentEvent(
        document: document,
        nurseryId: nurseryId,
        classroomId: classroomOnly ? classroomId : '',
        startOfToday: startOfToday,
      );
    });
  }

  Stream<DirectoryRead<List<T>>> _query<T>(
    Query<Map<String, dynamic>> query,
    T? Function(ParentDashboardDocument document) decode,
  ) {
    return query.snapshots().transform(
      StreamTransformer.fromHandlers(
        handleData: (snapshot, sink) {
          final values = <T>[];
          for (final doc in snapshot.docs) {
            final decoded = decode(
              ParentDashboardDocument(id: doc.id, data: _plainMap(doc.data())),
            );
            if (decoded != null) values.add(decoded);
          }
          sink.add(DirectoryHit(values));
        },
        handleError: _handleError<List<T>>,
      ),
    );
  }

  Stream<DirectoryRead<List<T>>> _merge<T>(
    List<Stream<DirectoryRead<List<T>>>> sources,
    List<T> Function(List<List<T>> parts) combine,
  ) {
    final controller = StreamController<DirectoryRead<List<T>>>();
    final latest = List<DirectoryRead<List<T>>?>.filled(sources.length, null);
    final subscriptions = <StreamSubscription<DirectoryRead<List<T>>>>[];
    controller.onListen = () {
      for (var index = 0; index < sources.length; index++) {
        final slot = index;
        subscriptions.add(
          sources[slot].listen((value) {
            if (value is DirectoryDenied<List<T>>) {
              controller.add(DirectoryDenied<List<T>>());
              return;
            }
            latest[slot] = value;
            if (latest.any((item) => item == null)) return;
            final parts = <List<T>>[];
            for (final item in latest) {
              if (item is DirectoryHit<List<T>>) {
                parts.add(item.value);
              } else {
                parts.add(<T>[]);
              }
            }
            controller.add(DirectoryHit(combine(parts)));
          }, onError: controller.addError),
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

  void _handleError<T>(
    Object error,
    StackTrace stack,
    EventSink<DirectoryRead<T>> sink,
  ) {
    if (error is FirebaseException &&
        (error.code == 'permission-denied' ||
            error.code == 'unauthenticated')) {
      sink.add(DirectoryDenied<T>());
      return;
    }
    if (error is FirebaseException &&
        (error.code == 'unavailable' ||
            error.code == 'deadline-exceeded' ||
            error.code == 'network-request-failed')) {
      sink.addError(
        const ParentDirectoryException(
          'You are offline. Dashboard records could not be loaded.',
        ),
      );
      return;
    }
    sink.addError(
      const ParentDirectoryException('Dashboard records could not be loaded.'),
    );
  }

  Map<String, dynamic> _plainMap(Map<String, dynamic> data) {
    return data.map((key, value) => MapEntry(key, _plainValue(value)));
  }

  dynamic _plainValue(dynamic value) {
    if (value is Timestamp) return value.toDate().toIso8601String();
    if (value is Map) {
      return value.map(
        (key, nested) => MapEntry(key.toString(), _plainValue(nested)),
      );
    }
    if (value is List) return value.map(_plainValue).toList();
    return value;
  }
}
