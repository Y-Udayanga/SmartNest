import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/models/activity_model.dart';
import '../../../../data/models/attendance_model.dart';
import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import '../sources/parent_auth_session.dart';
import 'parent_history_codec.dart';
import 'parent_history_gateway.dart';
import 'parent_history_snapshot.dart';

/// Caches one child's attendance or daily activities and drops them when the
/// child, the date window, or the signed-in user changes.
class ParentHistoryController extends ChangeNotifier {
  ParentHistoryController({
    required ParentHistoryGateway gateway,
    required ParentAuthSession authSession,
  }) : _gateway = gateway, // ignore: prefer_initializing_formals
       _auth = authSession;

  final ParentHistoryGateway _gateway;
  final ParentAuthSession _auth;

  ParentHistorySnapshot _snapshot = const ParentHistorySnapshot.loading();
  ParentDashboardSubject? _subject;
  ParentHistoryRange? _range;
  StreamSubscription<String?>? _authSub;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  String? _boundUid;
  String? _key;
  int _generation = 0;
  bool _started = false;
  bool _dataActive = false;
  bool _disposed = false;
  bool _watchingActivities = false;

  ParentHistorySnapshot get snapshot => _snapshot;

  int get activeSubscriptions => _subscriptions.length;

  void watchAttendance(
    ParentDashboardSubject? subject,
    ParentHistoryRange range,
  ) {
    _watch(subject, range, activities: false);
  }

  void watchActivities(
    ParentDashboardSubject? subject,
    ParentHistoryRange range,
  ) {
    _watch(subject, range, activities: true);
  }

  void _watch(
    ParentDashboardSubject? subject,
    ParentHistoryRange range, {
    required bool activities,
  }) {
    final uid = _auth.uid?.trim();
    _boundUid = uid == null || uid.isEmpty ? null : uid;
    _started = true;
    _ensureAuthListener();

    final nextKey = _boundUid == null || subject == null
        ? 'denied:${_boundUid ?? ''}'
        : '${activities ? 'activities' : 'attendance'}|$_boundUid|${subject.studentId}|${subject.nurseryId}|${range.startDay}|${range.endDay}';
    if (nextKey == _key && _dataActive) return;

    _generation += 1;
    final generation = _generation;
    _key = nextKey;
    _subject = subject;
    _range = range;
    _watchingActivities = activities;
    _cancelData();

    if (_boundUid == null ||
        subject == null ||
        subject.studentId.trim().isEmpty ||
        subject.nurseryId.trim().isEmpty) {
      _publish(
        ParentHistorySnapshot.permissionDenied(
          _boundUid == null
              ? 'Sign in is required before these records can be read.'
              : 'Select a linked child before these records can be read.',
        ),
      );
      return;
    }

    _publish(const ParentHistorySnapshot.loading());
    if (activities) {
      _listen(
        generation,
        _gateway.watchDailyActivities(
          subject: subject,
          startDay: range.startDay,
          endDay: range.endDay,
        ),
        _onActivities,
      );
    } else {
      _listen(
        generation,
        _gateway.watchAttendance(
          subject: subject,
          startDay: range.startDay,
          endDay: range.endDay,
        ),
        _onAttendance,
      );
    }
    _dataActive = true;
  }

  void _ensureAuthListener() {
    if (_authSub != null) return;
    _authSub = _auth.uidChanges.listen((uid) {
      if (!_started || _disposed) return;
      final next = uid?.trim();
      final normalized = next == null || next.isEmpty ? null : next;
      if (normalized == _boundUid) return;
      final range = _range;
      if (range == null) return;
      _key = null;
      _watch(_subject, range, activities: _watchingActivities);
    });
  }

  void _listen<T>(
    int generation,
    Stream<DirectoryRead<T>> source,
    void Function(int generation, DirectoryRead<T> read) onData,
  ) {
    _subscriptions.add(
      source.listen(
        (read) => onData(generation, read),
        onError: (Object error, StackTrace stack) =>
            _onError(generation, error),
      ),
    );
  }

  void _onAttendance(
    int generation,
    DirectoryRead<List<AttendanceRecord>> read,
  ) {
    if (generation != _generation) return;
    if (read is DirectoryDenied<List<AttendanceRecord>>) {
      _deny();
      return;
    }
    final subject = _subject;
    final range = _range;
    if (subject == null || range == null) return;
    final records = read is DirectoryHit<List<AttendanceRecord>>
        ? keepParentAttendance(
            read.value,
            studentId: subject.studentId,
            range: range,
          )
        : const <AttendanceRecord>[];
    _publish(
      ParentHistorySnapshot(
        phase: ParentHistoryPhase.ready,
        attendance: List<AttendanceRecord>.unmodifiable(records),
      ),
    );
  }

  void _onActivities(int generation, DirectoryRead<List<ActivityModel>> read) {
    if (generation != _generation) return;
    if (read is DirectoryDenied<List<ActivityModel>>) {
      _deny();
      return;
    }
    final subject = _subject;
    final range = _range;
    if (subject == null || range == null) return;
    final activities = read is DirectoryHit<List<ActivityModel>>
        ? keepParentActivities(
            read.value,
            studentId: subject.studentId,
            range: range,
          )
        : const <ActivityModel>[];
    _publish(
      ParentHistorySnapshot(
        phase: ParentHistoryPhase.ready,
        activities: List<ActivityModel>.unmodifiable(activities),
      ),
    );
  }

  void _deny() {
    _generation += 1;
    _cancelData();
    _key = null;
    _publish(const ParentHistorySnapshot.permissionDenied());
  }

  void _onError(int generation, Object error) {
    if (generation != _generation || _snapshot.isReady) return;
    _generation += 1;
    _cancelData();
    _publish(
      ParentHistorySnapshot.failure(
        error is ParentDirectoryException
            ? error.message
            : 'Records could not be loaded.',
      ),
    );
  }

  void _cancelData() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    _dataActive = false;
  }

  void _publish(ParentHistorySnapshot next) {
    _snapshot = next;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelData();
    unawaited(_authSub?.cancel());
    super.dispose();
  }
}
