import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import '../sources/parent_auth_session.dart';
import 'parent_summary_codec.dart';
import 'parent_summary_gateway.dart';
import 'parent_summary_snapshot.dart';

/// Published observations, passport entries, and development reports.
class ParentSummaryController extends ChangeNotifier {
  ParentSummaryController({
    required ParentSummaryGateway gateway,
    required ParentAuthSession authSession,
  }) : _gateway = gateway, // ignore: prefer_initializing_formals
       _auth = authSession;

  final ParentSummaryGateway _gateway;
  final ParentAuthSession _auth;

  ParentSummarySnapshot _snapshot = const ParentSummarySnapshot.loading();
  ParentDashboardSubject? _subject;
  List<ParentPublishedNote> _observations = const [];
  List<ParentPublishedNote> _passports = const [];
  List<ParentPublishedReport> _reports = const [];
  String? _boundUid;
  String? _key;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  StreamSubscription<String?>? _authSub;
  int _generation = 0;
  bool _started = false;
  bool _disposed = false;
  bool _observationsReady = false;
  bool _passportsReady = false;
  bool _reportsReady = false;

  ParentSummarySnapshot get snapshot => _snapshot;

  void watch(ParentDashboardSubject? subject) {
    final uid = _auth.uid?.trim();
    _boundUid = uid == null || uid.isEmpty ? null : uid;
    _started = true;
    _ensureAuthListener();
    final nextKey = _boundUid == null || subject == null
        ? 'denied:${_boundUid ?? ''}'
        : 'summary|$_boundUid|${subject.studentId}|${subject.nurseryId}|${subject.classroomId}';
    if (nextKey == _key && _subscriptions.isNotEmpty) return;

    _generation += 1;
    final generation = _generation;
    _key = nextKey;
    _subject = subject;
    _observations = const [];
    _passports = const [];
    _reports = const [];
    _observationsReady = false;
    _passportsReady = false;
    _reportsReady = false;
    _cancel();

    if (_boundUid == null ||
        subject == null ||
        subject.nurseryId.trim().isEmpty ||
        subject.studentId.trim().isEmpty) {
      _publish(
        ParentSummarySnapshot.permissionDenied(
          _boundUid == null
              ? 'Sign in is required before the summary can be read.'
              : 'Select a linked child before the summary can be read.',
        ),
      );
      return;
    }

    _publish(const ParentSummarySnapshot.loading());
    _subscriptions.add(
      _gateway
          .watchObservations(subject: subject)
          .listen(
            (read) => _onObservations(generation, read),
            onError: (Object error, StackTrace stack) =>
                _fail(generation, error),
          ),
    );
    _subscriptions.add(
      _gateway
          .watchPassports(subject: subject)
          .listen(
            (read) => _onPassports(generation, read),
            onError: (Object error, StackTrace stack) =>
                _fail(generation, error),
          ),
    );
    _subscriptions.add(
      _gateway
          .watchReports(subject: subject)
          .listen(
            (read) => _onReports(generation, read),
            onError: (Object error, StackTrace stack) =>
                _fail(generation, error),
          ),
    );
  }

  void _onObservations(
    int generation,
    DirectoryRead<List<ParentPublishedNote>> read,
  ) {
    if (generation != _generation) return;
    if (read is DirectoryDenied<List<ParentPublishedNote>>) {
      _deny();
      return;
    }
    _observations = read is DirectoryHit<List<ParentPublishedNote>>
        ? List<ParentPublishedNote>.unmodifiable(read.value)
        : const [];
    _observationsReady = true;
    _publishReady();
  }

  void _onPassports(
    int generation,
    DirectoryRead<List<ParentPublishedNote>> read,
  ) {
    if (generation != _generation) return;
    if (read is DirectoryDenied<List<ParentPublishedNote>>) {
      _deny();
      return;
    }
    _passports = read is DirectoryHit<List<ParentPublishedNote>>
        ? List<ParentPublishedNote>.unmodifiable(read.value)
        : const [];
    _passportsReady = true;
    _publishReady();
  }

  void _onReports(
    int generation,
    DirectoryRead<List<ParentPublishedReport>> read,
  ) {
    if (generation != _generation) return;
    if (read is DirectoryDenied<List<ParentPublishedReport>>) {
      _deny();
      return;
    }
    _reports = read is DirectoryHit<List<ParentPublishedReport>>
        ? List<ParentPublishedReport>.unmodifiable(read.value)
        : const [];
    _reportsReady = true;
    _publishReady();
  }

  void _publishReady() {
    if (!_observationsReady || !_passportsReady || !_reportsReady) return;
    final seen = <String>{};
    final notes = <ParentPublishedNote>[];
    for (final note in [..._observations, ..._passports]) {
      if (seen.add(note.id)) notes.add(note);
    }
    _publish(
      ParentSummarySnapshot(
        phase: ParentSummaryPhase.ready,
        notes: List.unmodifiable(notes),
        reports: _reports,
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
      _key = null;
      watch(_subject);
    });
  }

  void _deny() {
    _generation += 1;
    _cancel();
    _key = null;
    _publish(const ParentSummarySnapshot.permissionDenied());
  }

  void _fail(int generation, Object error) {
    if (generation != _generation) return;
    _generation += 1;
    _cancel();
    _publish(
      ParentSummarySnapshot.failure(
        error is ParentDirectoryException
            ? error.message
            : 'The child summary could not be loaded.',
      ),
    );
  }

  void _cancel() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
  }

  void _publish(ParentSummarySnapshot next) {
    _snapshot = next;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancel();
    unawaited(_authSub?.cancel());
    super.dispose();
  }
}
