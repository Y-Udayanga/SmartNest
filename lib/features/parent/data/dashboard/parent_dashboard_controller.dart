import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/models/activity_model.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../../data/models/event_model.dart';
import '../models/parent_dashboard_snapshot.dart';
import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import '../sources/parent_auth_session.dart';
import 'parent_dashboard_codec.dart';
import 'parent_dashboard_gateway.dart';

/// Caches the latest scoped snapshots and drops them when the child or the
/// signed-in user changes.
class ParentDashboardController extends ChangeNotifier {
  ParentDashboardController({
    required ParentDashboardGateway gateway,
    required ParentAuthSession authSession,
    DateTime Function()? clock,
  }) : _gateway = gateway, // ignore: prefer_initializing_formals
       _auth = authSession,
       _clock = clock ?? DateTime.now;

  final ParentDashboardGateway _gateway;
  final ParentAuthSession _auth;
  final DateTime Function() _clock;

  ParentDashboardSnapshot _snapshot = const ParentDashboardSnapshot.loading();
  ParentDashboardSubject? _subject;
  StreamSubscription<String?>? _authSub;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  String? _boundUid;
  String? _key;
  int _generation = 0;
  bool _started = false;
  bool _dataActive = false;
  bool _disposed = false;

  AttendanceRecord? _attendance;
  List<ActivityModel> _activities = const [];
  List<ParentAnnouncement> _announcements = const [];
  List<PreschoolEvent> _events = const [];
  bool _attendanceReady = false;
  bool _activitiesReady = false;
  bool _announcementsReady = false;
  bool _eventsReady = false;

  ParentDashboardSnapshot get snapshot => _snapshot;

  int get activeSubscriptions => _subscriptions.length;

  void watch(ParentDashboardSubject? subject, {bool force = false}) {
    final uid = _auth.uid?.trim();
    _boundUid = uid == null || uid.isEmpty ? null : uid;
    _started = true;
    _ensureAuthListener();

    final dayKey = parentDashboardDayKey(_clock());
    final nextKey = _boundUid == null || subject == null
        ? 'denied:${_boundUid ?? ''}'
        : '$_boundUid|${subject.studentId}|${subject.nurseryId}|${subject.classroomId}|$dayKey';
    if (!force && nextKey == _key && _dataActive) return;

    _generation += 1;
    final generation = _generation;
    _key = nextKey;
    _subject = subject;
    _cancelData();
    _clearCache();

    if (_boundUid == null ||
        subject == null ||
        subject.studentId.trim().isEmpty ||
        subject.nurseryId.trim().isEmpty) {
      _publish(
        ParentDashboardSnapshot.permissionDenied(
          _boundUid == null
              ? 'Sign in is required before dashboard records can be read.'
              : 'Select a linked child before dashboard records can be read.',
        ),
      );
      return;
    }

    _publish(const ParentDashboardSnapshot.loading());
    final startOfToday = parentDashboardStartOfDay(_clock());
    _listen(
      generation,
      _gateway.watchTodayAttendance(subject: subject, dayKey: dayKey),
      _onAttendance,
    );
    _listen(
      generation,
      _gateway.watchPublishedActivities(subject: subject, dayKey: dayKey),
      _onActivities,
    );
    _listen(
      generation,
      _gateway.watchPublishedAnnouncements(subject: subject),
      _onAnnouncements,
    );
    _listen(
      generation,
      _gateway.watchUpcomingEvents(
        subject: subject,
        startOfToday: startOfToday,
      ),
      _onEvents,
    );
    _dataActive = true;
  }

  void _ensureAuthListener() {
    if (_authSub != null) return;
    _authSub = _auth.uidChanges.listen((uid) {
      if (!_started || _disposed) return;
      final next = uid?.trim();
      final normalized = next == null || next.isEmpty ? null : next;
      if (normalized == _boundUid) return;
      _key = null;
      watch(_subject);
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

  void _onAttendance(int generation, DirectoryRead<AttendanceRecord?> read) {
    if (generation != _generation) return;
    if (read is DirectoryDenied<AttendanceRecord?>) {
      _deny();
      return;
    }
    _attendance = read is DirectoryHit<AttendanceRecord?> ? read.value : null;
    _attendanceReady = true;
    _compose();
  }

  void _onActivities(int generation, DirectoryRead<List<ActivityModel>> read) {
    if (generation != _generation) return;
    if (read is DirectoryDenied<List<ActivityModel>>) {
      _deny();
      return;
    }
    _activities = read is DirectoryHit<List<ActivityModel>>
        ? capParentDashboard(read.value, parentDashboardActivityLimit)
        : const [];
    _activitiesReady = true;
    _compose();
  }

  void _onAnnouncements(
    int generation,
    DirectoryRead<List<ParentAnnouncement>> read,
  ) {
    if (generation != _generation) return;
    if (read is DirectoryDenied<List<ParentAnnouncement>>) {
      _deny();
      return;
    }
    _announcements = read is DirectoryHit<List<ParentAnnouncement>>
        ? capParentDashboard(read.value, parentDashboardAnnouncementLimit)
        : const [];
    _announcementsReady = true;
    _compose();
  }

  void _onEvents(int generation, DirectoryRead<List<PreschoolEvent>> read) {
    if (generation != _generation) return;
    if (read is DirectoryDenied<List<PreschoolEvent>>) {
      _deny();
      return;
    }
    _events = read is DirectoryHit<List<PreschoolEvent>>
        ? capParentDashboard(read.value, parentDashboardEventLimit)
        : const [];
    _eventsReady = true;
    _compose();
  }

  void _compose() {
    if (!_attendanceReady ||
        !_activitiesReady ||
        !_announcementsReady ||
        !_eventsReady) {
      return;
    }
    _publish(
      ParentDashboardSnapshot(
        phase: ParentDashboardPhase.ready,
        todayAttendance: _attendance,
        teacherNote: parentTeacherNote(_attendance, _activities),
        activities: _activities,
        announcements: _announcements,
        events: _events,
      ),
    );
  }

  void _deny() {
    _generation += 1;
    _cancelData();
    _clearCache();
    _key = null;
    _publish(const ParentDashboardSnapshot.permissionDenied());
  }

  void _onError(int generation, Object error) {
    if (generation != _generation) return;
    _generation += 1;
    _cancelData();
    _clearCache();
    _key = null;
    _publish(
      ParentDashboardSnapshot.failure(
        error is ParentDirectoryException
            ? error.message
            : 'Dashboard records could not be loaded.',
      ),
    );
  }

  void _clearCache() {
    _attendance = null;
    _activities = const [];
    _announcements = const [];
    _events = const [];
    _attendanceReady = false;
    _activitiesReady = false;
    _announcementsReady = false;
    _eventsReady = false;
  }

  void _cancelData() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    _dataActive = false;
  }

  void _publish(ParentDashboardSnapshot next) {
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
