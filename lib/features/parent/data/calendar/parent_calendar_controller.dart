import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/models/event_model.dart';
import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import '../sources/parent_auth_session.dart';
import 'parent_calendar_codec.dart';
import 'parent_calendar_gateway.dart';
import 'parent_calendar_snapshot.dart';

/// Published month of events, announcements, and this parent's RSVPs.
class ParentCalendarController extends ChangeNotifier {
  ParentCalendarController({
    required ParentCalendarGateway gateway,
    required ParentAuthSession authSession,
  }) : _gateway = gateway, // ignore: prefer_initializing_formals
       _auth = authSession;

  final ParentCalendarGateway _gateway;
  final ParentAuthSession _auth;

  ParentCalendarSnapshot _snapshot = const ParentCalendarSnapshot.loading();
  ParentDashboardSubject? _subject;
  ParentCalendarRange? _range;
  List<PreschoolEvent> _events = const [];
  List<List<PreschoolEvent>> _eventPages = const [];
  List<NurseryAnnouncement> _announcements = const [];
  Map<String, ParentEventRsvp> _rsvps = const {};
  DateTime? _cursor;
  StreamSubscription<String?>? _authSub;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  String? _boundUid;
  String? _key;
  String? _notice;
  int _generation = 0;
  bool _started = false;
  bool _dataActive = false;
  bool _disposed = false;
  bool _eventsReady = false;
  bool _announcementsReady = false;
  bool _rsvpsReady = false;
  bool _hasMoreEvents = false;
  bool _pagePending = false;

  ParentCalendarSnapshot get snapshot => _snapshot;

  int get activeSubscriptions => _subscriptions.length;

  String? get notice => _notice;

  void watch(ParentDashboardSubject? subject, int year, int month) {
    final uid = _auth.uid?.trim();
    _boundUid = uid == null || uid.isEmpty ? null : uid;
    _started = true;
    _ensureAuthListener();
    final range = parentColomboMonthRange(year, month);
    final nextKey = _boundUid == null || subject == null
        ? 'denied:${_boundUid ?? ''}'
        : 'calendar|$_boundUid|${subject.studentId}|${subject.nurseryId}|${subject.classroomId}|$year|$month';
    if (nextKey == _key && _dataActive) return;

    _generation += 1;
    final generation = _generation;
    _key = nextKey;
    _subject = subject;
    _range = range;
    _events = const [];
    _eventPages = const [];
    _announcements = const [];
    _rsvps = const {};
    _cursor = null;
    _notice = null;
    _eventsReady = false;
    _announcementsReady = false;
    _rsvpsReady = false;
    _hasMoreEvents = false;
    _pagePending = false;
    _cancelData();

    if (_boundUid == null ||
        subject == null ||
        subject.nurseryId.trim().isEmpty ||
        subject.studentId.trim().isEmpty) {
      _publish(
        ParentCalendarSnapshot.permissionDenied(
          _boundUid == null
              ? 'Sign in is required before events can be read.'
              : 'Select a linked child before events can be read.',
        ),
      );
      return;
    }

    _publish(const ParentCalendarSnapshot.loading());
    _eventPages = [const []];
    _listen(generation, subject, range, page: 0, startAfterUtc: null);
    _dataActive = true;
  }

  /// Requests the next page after the last event in the current month.
  void loadMore() {
    final subject = _subject;
    final range = _range;
    final cursor = _cursor;
    if (subject == null ||
        range == null ||
        cursor == null ||
        _pagePending ||
        !_snapshot.hasMoreEvents) {
      return;
    }
    _pagePending = true;
    final page = _eventPages.length;
    _eventPages = [..._eventPages, const []];
    _listen(_generation, subject, range, page: page, startAfterUtc: cursor);
  }

  Future<ParentEventRsvp?> submitRsvp(String eventId, String label) async {
    final subject = _subject;
    final uid = _boundUid;
    final stored = parentRsvpStored(label);
    final id = eventId.trim();
    if (uid == null ||
        subject == null ||
        stored == null ||
        !_snapshot.isReady) {
      _notice = 'This RSVP could not be saved.';
      _notify();
      return null;
    }
    if (!_events.any((event) => event.id == id)) {
      _notice = 'That event is not published for this month.';
      _notify();
      return null;
    }
    try {
      final read = await _gateway.submitRsvp(
        uid: uid,
        subject: subject,
        eventId: id,
        status: stored,
      );
      if (_disposed || uid != _boundUid) return null;
      if (read is! DirectoryHit<ParentEventRsvp>) {
        _notice = 'This RSVP could not be saved.';
        _notify();
        return null;
      }
      final next = Map<String, ParentEventRsvp>.from(_rsvps);
      next[id] = read.value;
      _rsvps = Map.unmodifiable(next);
      _notice = null;
      _publishReady(hasMore: _snapshot.hasMoreEvents);
      return read.value;
    } on ParentDirectoryException catch (error) {
      if (_disposed) return null;
      _notice = error.message;
      _notify();
      return null;
    }
  }

  void _listen(
    int generation,
    ParentDashboardSubject subject,
    ParentCalendarRange range, {
    required int page,
    required DateTime? startAfterUtc,
  }) {
    final owner = _boundUid!;
    _subscriptions.add(
      _gateway
          .watchEvents(
            subject: subject,
            range: range,
            startAfterUtc: startAfterUtc,
          )
          .listen(
            (read) => _onEvents(generation, read, page: page),
            onError: (Object error, StackTrace stack) =>
                _onError(generation, error),
          ),
    );
    if (startAfterUtc != null) return;
    _subscriptions.add(
      _gateway
          .watchAnnouncements(subject: subject)
          .listen(
            (read) => _onAnnouncements(generation, read),
            onError: (Object error, StackTrace stack) =>
                _onError(generation, error),
          ),
    );
    _subscriptions.add(
      _gateway
          .watchRsvps(uid: owner, subject: subject)
          .listen(
            (read) => _onRsvps(generation, read),
            onError: (Object error, StackTrace stack) =>
                _onError(generation, error),
          ),
    );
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
      watch(_subject, range.year, range.month);
    });
  }

  void _onEvents(
    int generation,
    DirectoryRead<List<PreschoolEvent>> read, {
    required int page,
  }) {
    if (generation != _generation) return;
    _pagePending = false;
    if (read is DirectoryDenied<List<PreschoolEvent>>) {
      _deny();
      return;
    }
    final incoming = read is DirectoryHit<List<PreschoolEvent>>
        ? read.value
        : const <PreschoolEvent>[];
    final pages = [..._eventPages];
    while (pages.length <= page) {
      pages.add(const []);
    }
    pages[page] = incoming;
    _eventPages = pages;
    final seen = <String>{};
    final events = <PreschoolEvent>[];
    for (final pageEvents in pages) {
      for (final event in pageEvents) {
        if (seen.add(event.id)) events.add(event);
      }
    }
    events.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    _events = List<PreschoolEvent>.unmodifiable(events);
    _cursor = incoming.isEmpty ? _cursor : _instantOf(incoming.last);
    _eventsReady = true;
    _hasMoreEvents = incoming.length >= parentCalendarEventLimit;
    _publishIfReady();
  }

  void _onAnnouncements(
    int generation,
    DirectoryRead<List<NurseryAnnouncement>> read,
  ) {
    if (generation != _generation) return;
    if (read is DirectoryDenied<List<NurseryAnnouncement>>) {
      _deny();
      return;
    }
    _announcements = read is DirectoryHit<List<NurseryAnnouncement>>
        ? List<NurseryAnnouncement>.unmodifiable(read.value)
        : const [];
    _announcementsReady = true;
    _publishIfReady();
  }

  void _onRsvps(int generation, DirectoryRead<List<ParentEventRsvp>> read) {
    if (generation != _generation) return;
    if (read is DirectoryDenied<List<ParentEventRsvp>>) {
      _deny();
      return;
    }
    final rsvps = <String, ParentEventRsvp>{};
    if (read is DirectoryHit<List<ParentEventRsvp>>) {
      for (final item in read.value) {
        rsvps[item.eventId] = item;
      }
    }
    _rsvps = Map.unmodifiable(rsvps);
    _rsvpsReady = true;
    _publishIfReady();
  }

  DateTime? _instantOf(PreschoolEvent event) {
    final wall = event.dateTime;
    return DateTime.utc(
      wall.year,
      wall.month,
      wall.day,
      wall.hour,
      wall.minute,
    ).subtract(parentColomboOffset);
  }

  void _publishIfReady() {
    if (!_eventsReady || !_announcementsReady || !_rsvpsReady) return;
    _publishReady(hasMore: _hasMoreEvents);
  }

  void _publishReady({required bool hasMore}) {
    _publish(
      ParentCalendarSnapshot(
        phase: ParentCalendarPhase.ready,
        events: applyParentEventRsvps(_events, _rsvps),
        announcements: _announcements,
        hasMoreEvents: hasMore,
      ),
    );
  }

  void _deny() {
    _generation += 1;
    _cancelData();
    _key = null;
    _events = const [];
    _eventPages = const [];
    _announcements = const [];
    _rsvps = const {};
    _cursor = null;
    _pagePending = false;
    _publish(const ParentCalendarSnapshot.permissionDenied());
  }

  void _onError(int generation, Object error) {
    if (generation != _generation) return;
    _generation += 1;
    _cancelData();
    _key = null;
    _events = const [];
    _eventPages = const [];
    _announcements = const [];
    _rsvps = const {};
    _cursor = null;
    _pagePending = false;
    _publish(
      ParentCalendarSnapshot.failure(
        error is ParentDirectoryException
            ? error.message
            : 'Events could not be loaded.',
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

  void _publish(ParentCalendarSnapshot next) {
    _snapshot = next;
    _notify();
  }

  void _notify() {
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
