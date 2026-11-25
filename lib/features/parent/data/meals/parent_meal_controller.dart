import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/models/meal_model.dart';
import '../dashboard/parent_dashboard_codec.dart';
import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import '../sources/parent_auth_session.dart';
import 'parent_meal_codec.dart';
import 'parent_meal_gateway.dart';
import 'parent_meal_snapshot.dart';

/// Caches one child's published meals and drops them when the child, the day,
/// the meal type, or the signed-in user changes.
class ParentMealController extends ChangeNotifier {
  ParentMealController({
    required ParentMealGateway gateway,
    required ParentAuthSession authSession,
  }) : _gateway = gateway, // ignore: prefer_initializing_formals
       _auth = authSession;

  final ParentMealGateway _gateway;
  final ParentAuthSession _auth;

  ParentMealSnapshot _snapshot = const ParentMealSnapshot.loading();
  ParentDashboardSubject? _subject;
  String? _day;
  MealType? _mealType;
  StreamSubscription<String?>? _authSub;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  String? _boundUid;
  String? _key;
  int _generation = 0;
  bool _started = false;
  bool _dataActive = false;
  bool _disposed = false;

  ParentMealSnapshot get snapshot => _snapshot;

  int get activeSubscriptions => _subscriptions.length;

  void watchMeals(
    ParentDashboardSubject? subject,
    DateTime day, {
    MealType? mealType,
  }) {
    final uid = _auth.uid?.trim();
    _boundUid = uid == null || uid.isEmpty ? null : uid;
    _started = true;
    _ensureAuthListener();

    final dayKey = parentDashboardDayKey(day);
    final typeName = mealType == null ? '*' : parentMealTypeName(mealType);
    final nextKey = _boundUid == null || subject == null
        ? 'denied:${_boundUid ?? ''}'
        : 'meals|$_boundUid|${subject.studentId}|${subject.nurseryId}|$dayKey|$typeName';
    if (nextKey == _key && _dataActive) return;

    _generation += 1;
    final generation = _generation;
    _key = nextKey;
    _subject = subject;
    _day = dayKey;
    _mealType = mealType;
    _cancelData();

    if (_boundUid == null ||
        subject == null ||
        subject.studentId.trim().isEmpty ||
        subject.nurseryId.trim().isEmpty) {
      _publish(
        ParentMealSnapshot.permissionDenied(
          _boundUid == null
              ? 'Sign in is required before meal records can be read.'
              : 'Select a linked child before meal records can be read.',
        ),
      );
      return;
    }

    _publish(const ParentMealSnapshot.loading());
    _subscriptions.add(
      _gateway
          .watchMeals(subject: subject, day: dayKey, mealType: mealType)
          .listen(
            (read) => _onMeals(generation, read),
            onError: (Object error, StackTrace stack) =>
                _onError(generation, error),
          ),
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
      final day = _day;
      if (day == null) return;
      _key = null;
      final parts = day.split('-');
      if (parts.length != 3) return;
      final year = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final date = int.tryParse(parts[2]);
      if (year == null || month == null || date == null) return;
      watchMeals(_subject, DateTime(year, month, date), mealType: _mealType);
    });
  }

  void _onMeals(int generation, DirectoryRead<List<ParentMealLog>> read) {
    if (generation != _generation) return;
    if (read is DirectoryDenied<List<ParentMealLog>>) {
      _deny();
      return;
    }
    final subject = _subject;
    final day = _day;
    if (subject == null || day == null) return;
    final meals = read is DirectoryHit<List<ParentMealLog>>
        ? keepParentMeals(
            read.value,
            studentId: subject.studentId,
            day: day,
            mealType: _mealType,
          )
        : const <ParentMealLog>[];
    _publish(ParentMealSnapshot(phase: ParentMealPhase.ready, meals: meals));
  }

  void _deny() {
    _generation += 1;
    _cancelData();
    _key = null;
    _publish(const ParentMealSnapshot.permissionDenied());
  }

  void _onError(int generation, Object error) {
    if (generation != _generation || _snapshot.isReady) return;
    _generation += 1;
    _cancelData();
    _publish(
      ParentMealSnapshot.failure(
        error is ParentDirectoryException
            ? error.message
            : 'Meal records could not be loaded.',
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

  void _publish(ParentMealSnapshot next) {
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
