import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/models/ai_insight_model.dart';
import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import '../sources/parent_auth_session.dart';
import 'parent_home_activity_codec.dart';
import 'parent_home_activity_gateway.dart';
import 'parent_home_activity_snapshot.dart';

/// Published suggestions plus this parent's progress.
///
/// Changing favorite or completion writes only `users/{uid}/.../items/{id}`.
class ParentHomeActivityController extends ChangeNotifier {
  ParentHomeActivityController({
    required ParentHomeActivityGateway gateway,
    required ParentAuthSession authSession,
  }) : _gateway = gateway, // ignore: prefer_initializing_formals
       _auth = authSession;

  final ParentHomeActivityGateway _gateway;
  final ParentAuthSession _auth;

  ParentHomeActivitySnapshot _snapshot =
      const ParentHomeActivitySnapshot.loading();
  ParentDashboardSubject? _subject;
  List<ParentHomeSuggestion> _catalog = const [];
  Map<String, ParentActivityProgress> _progress = const {};
  StreamSubscription<String?>? _authSub;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  String? _boundUid;
  String? _key;
  String? _notice;
  int _generation = 0;
  bool _started = false;
  bool _dataActive = false;
  bool _disposed = false;
  bool _suggestionsReady = false;
  bool _progressReady = false;

  ParentHomeActivitySnapshot get snapshot => _snapshot;

  String? get notice => _notice;

  bool isFavorite(String activityId) =>
      _progress[activityId]?.favorite ?? false;

  bool isCompleted(String activityId) =>
      _progress[activityId]?.completed ?? false;

  void watch(ParentDashboardSubject? subject) {
    final uid = _auth.uid?.trim();
    _boundUid = uid == null || uid.isEmpty ? null : uid;
    _started = true;
    _ensureAuthListener();

    final nextKey = _boundUid == null || subject == null
        ? 'denied:${_boundUid ?? ''}'
        : 'home|$_boundUid|${subject.studentId}|${subject.nurseryId}';
    if (nextKey == _key && _dataActive) return;

    _generation += 1;
    final generation = _generation;
    _key = nextKey;
    _subject = subject;
    _catalog = const [];
    _progress = const {};
    _suggestionsReady = false;
    _progressReady = false;
    _notice = null;
    _cancelData();

    if (_boundUid == null ||
        subject == null ||
        subject.studentId.trim().isEmpty ||
        subject.nurseryId.trim().isEmpty) {
      _publish(
        ParentHomeActivitySnapshot.permissionDenied(
          _boundUid == null
              ? 'Sign in is required before home activities can be read.'
              : 'Select a linked child before home activities can be read.',
        ),
      );
      return;
    }

    _publish(const ParentHomeActivitySnapshot.loading());
    final owner = _boundUid!;
    _subscriptions.add(
      _gateway
          .watchSuggestions(subject: subject)
          .listen(
            (read) => _onSuggestions(generation, read),
            onError: (Object error, StackTrace stack) =>
                _onError(generation, error),
          ),
    );
    _subscriptions.add(
      _gateway
          .watchProgress(uid: owner, subject: subject)
          .listen(
            (read) => _onProgress(generation, read),
            onError: (Object error, StackTrace stack) =>
                _onError(generation, error),
          ),
    );
    _dataActive = true;
  }

  Future<ParentActivityProgress?> toggleFavorite(String activityId) {
    return _toggle(activityId, ParentActivityToggle.favorite);
  }

  Future<ParentActivityProgress?> toggleCompleted(String activityId) {
    return _toggle(activityId, ParentActivityToggle.completed);
  }

  Future<ParentActivityProgress?> _toggle(
    String activityId,
    ParentActivityToggle field,
  ) async {
    final subject = _subject;
    final uid = _boundUid;
    final id = activityId.trim();
    if (uid == null || subject == null || !_snapshot.isReady) return null;
    if (!_catalog.any((item) => item.activity.id == id)) {
      _notice = 'That activity is not a published suggestion.';
      _notify();
      return null;
    }
    try {
      final read = await _gateway.toggle(
        uid: uid,
        subject: subject,
        activityId: id,
        field: field,
      );
      if (_disposed || uid != _boundUid) return null;
      if (read is DirectoryDenied<ParentActivityProgress>) {
        _notice = 'This activity could not be updated.';
        _notify();
        return null;
      }
      if (read is! DirectoryHit<ParentActivityProgress>) return null;
      final next = Map<String, ParentActivityProgress>.from(_progress);
      next[id] = read.value;
      _progress = Map.unmodifiable(next);
      _notice = null;
      _publishReady();
      return read.value;
    } on ParentDirectoryException catch (error) {
      if (_disposed) return null;
      _notice = error.message;
      _notify();
      return null;
    }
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

  void _onSuggestions(
    int generation,
    DirectoryRead<List<ParentHomeSuggestion>> read,
  ) {
    if (generation != _generation) return;
    if (read is DirectoryDenied<List<ParentHomeSuggestion>>) {
      _deny();
      return;
    }
    _catalog = read is DirectoryHit<List<ParentHomeSuggestion>>
        ? keepParentHomeSuggestions(
            read.value,
            studentId: _subject?.studentId ?? '',
          )
        : const [];
    _suggestionsReady = true;
    _publishIfReady();
  }

  void _onProgress(
    int generation,
    DirectoryRead<List<ParentActivityProgress>> read,
  ) {
    if (generation != _generation) return;
    if (read is DirectoryDenied<List<ParentActivityProgress>>) {
      _deny();
      return;
    }
    final progress = <String, ParentActivityProgress>{};
    if (read is DirectoryHit<List<ParentActivityProgress>>) {
      for (final entry in read.value) {
        if (_catalog.isEmpty ||
            _catalog.any((item) => item.activity.id == entry.activityId)) {
          progress[entry.activityId] = entry;
        }
      }
    }
    _progress = Map.unmodifiable(progress);
    _progressReady = true;
    _publishIfReady();
  }

  void _publishIfReady() {
    if (!_suggestionsReady || !_progressReady) return;
    _publishReady();
  }

  void _publishReady() {
    final visible = applyParentActivityProgress(_catalog, _progress);
    HomeActivitySuggestion? featured;
    for (final item in visible) {
      if (!item.reviewedAi) continue;
      featured = item.activity;
      break;
    }
    _publish(
      ParentHomeActivitySnapshot(
        phase: ParentHomeActivityPhase.ready,
        activities: List<HomeActivitySuggestion>.unmodifiable(
          visible.map((item) => item.activity),
        ),
        featured: featured,
      ),
    );
  }

  void _deny() {
    _generation += 1;
    _cancelData();
    _key = null;
    _catalog = const [];
    _progress = const {};
    _publish(const ParentHomeActivitySnapshot.permissionDenied());
  }

  void _onError(int generation, Object error) {
    if (generation != _generation) return;
    _generation += 1;
    _cancelData();
    _publish(
      ParentHomeActivitySnapshot.failure(
        error is ParentDirectoryException
            ? error.message
            : 'Home activities could not be loaded.',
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

  void _publish(ParentHomeActivitySnapshot next) {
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
