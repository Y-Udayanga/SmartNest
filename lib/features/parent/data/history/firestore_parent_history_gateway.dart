import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../data/models/activity_model.dart';
import '../../../../data/models/attendance_model.dart';
import '../dashboard/parent_dashboard_codec.dart';
import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import 'parent_history_codec.dart';
import 'parent_history_gateway.dart';

/// Live read adapter for attendance history and the daily activity timeline.
///
/// Queries always include the nursery, the selected student, and the date
/// window. This class has no write path.
class FirestoreParentHistoryGateway implements ParentHistoryGateway {
  FirestoreParentHistoryGateway({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Stream<DirectoryRead<List<AttendanceRecord>>> watchAttendance({
    required ParentDashboardSubject subject,
    required String startDay,
    required String endDay,
  }) {
    final studentId = subject.studentId.trim();
    final nurseryId = subject.nurseryId.trim();
    final range = ParentHistoryRange(startDay: startDay, endDay: endDay);
    final query = _firestore
        .collection('attendance')
        .where('nurseryId', isEqualTo: nurseryId)
        .where('studentId', isEqualTo: studentId)
        .where(
          'date',
          isGreaterThanOrEqualTo: Timestamp.fromDate(
            DateTime.parse('${startDay}T00:00:00Z'),
          ),
        )
        .where(
          'date',
          isLessThanOrEqualTo: Timestamp.fromDate(
            DateTime.parse('${endDay}T00:00:00Z'),
          ),
        )
        .orderBy('date')
        .limit(parentHistoryAttendanceLimit);
    return _query(query, (document) {
      return decodeParentHistoryAttendance(
        documentId: document.id,
        data: document.data,
        studentId: studentId,
        nurseryId: nurseryId,
        range: range,
      );
    });
  }

  @override
  Stream<DirectoryRead<List<ActivityModel>>> watchDailyActivities({
    required ParentDashboardSubject subject,
    required String startDay,
    required String endDay,
  }) {
    final studentId = subject.studentId.trim();
    final nurseryId = subject.nurseryId.trim();
    final range = ParentHistoryRange(startDay: startDay, endDay: endDay);
    return _merge([
      _activityQuery(
        nurseryId: nurseryId,
        studentId: studentId,
        startDay: startDay,
        endDay: endDay,
        field: 'publicationStatus',
        value: 'published',
        range: range,
      ),
      _activityQuery(
        nurseryId: nurseryId,
        studentId: studentId,
        startDay: startDay,
        endDay: endDay,
        field: 'visibility',
        value: 'parent',
        range: range,
      ),
    ]);
  }

  Stream<DirectoryRead<List<ActivityModel>>> _activityQuery({
    required String nurseryId,
    required String studentId,
    required String startDay,
    required String endDay,
    required String field,
    required String value,
    required ParentHistoryRange range,
  }) {
    final query = _firestore
        .collection('daily_activities')
        .where('nurseryId', isEqualTo: nurseryId)
        .where(field, isEqualTo: value)
        .where('studentIds', arrayContains: studentId)
        .where('date', isGreaterThanOrEqualTo: startDay)
        .where('date', isLessThanOrEqualTo: endDay)
        .orderBy('date')
        .limit(parentHistoryActivityLimit);
    return _query(query, (document) {
      return decodeParentHistoryActivity(
        document: document,
        studentId: studentId,
        nurseryId: nurseryId,
        range: range,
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
          final seen = <String>{};
          for (final doc in snapshot.docs) {
            if (!seen.add(doc.id)) continue;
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

  Stream<DirectoryRead<List<ActivityModel>>> _merge(
    List<Stream<DirectoryRead<List<ActivityModel>>>> sources,
  ) {
    final controller = StreamController<DirectoryRead<List<ActivityModel>>>();
    final latest = List<DirectoryRead<List<ActivityModel>>?>.filled(
      sources.length,
      null,
    );
    final broken = List<bool>.filled(sources.length, false);
    final subscriptions =
        <StreamSubscription<DirectoryRead<List<ActivityModel>>>>[];
    var denied = false;
    Object? failure;
    controller.onListen = () {
      for (var index = 0; index < sources.length; index++) {
        final slot = index;
        subscriptions.add(
          sources[slot].listen(
            (value) {
              if (denied) return;
              if (value is DirectoryDenied<List<ActivityModel>>) {
                denied = true;
                controller.add(DirectoryDenied<List<ActivityModel>>());
                return;
              }
              latest[slot] = value;
              _publishActivities(controller, latest, broken, denied, failure);
            },
            onError: (Object error, StackTrace stack) {
              if (denied) return;
              broken[slot] = true;
              latest[slot] = const DirectoryHit(<ActivityModel>[]);
              failure = error;
              _publishActivities(controller, latest, broken, denied, failure);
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

  void _publishActivities(
    StreamController<DirectoryRead<List<ActivityModel>>> controller,
    List<DirectoryRead<List<ActivityModel>>?> latest,
    List<bool> broken,
    bool denied,
    Object? failure,
  ) {
    if (denied || controller.isClosed) return;
    if (latest.any((item) => item == null)) return;
    if (broken.every((item) => item)) {
      controller.addError(
        failure ??
            const ParentDirectoryException('Records could not be loaded.'),
      );
      return;
    }
    final seen = <String>{};
    final items = <ActivityModel>[];
    for (var index = 0; index < latest.length; index++) {
      if (broken[index]) continue;
      final item = latest[index];
      if (item is! DirectoryHit<List<ActivityModel>>) continue;
      for (final activity in item.value) {
        if (seen.add(activity.id)) items.add(activity);
      }
    }
    controller.add(
      DirectoryHit(
        items.length <= parentHistoryActivityLimit
            ? items
            : items.take(parentHistoryActivityLimit).toList(),
      ),
    );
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
          'You are offline. Records could not be loaded.',
        ),
      );
      return;
    }
    sink.addError(
      const ParentDirectoryException('Records could not be loaded.'),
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
