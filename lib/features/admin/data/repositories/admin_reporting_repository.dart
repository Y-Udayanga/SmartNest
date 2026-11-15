import 'dart:async';

import 'package:flutter/foundation.dart';

import 'admin_repository.dart';
import 'admin_student_callable.dart';

typedef AdminReportingCall = Future<Map<String, Object?>> Function(
  Map<String, Object?> request,
);

/// A period snapshot and separately paginated drilldowns. No client totals cache
/// is treated as authoritative; every refresh obtains a new server snapshot.
class AdminReportingRepository extends ChangeNotifier {
  AdminReportingRepository(this.session, {AdminReportingCall? call})
    : _call = call ?? ((data) => callAdminRead('adminReporting', data)) {
    session.addListener(_sessionChanged);
  }

  final AdminRepository session;
  final AdminReportingCall _call;
  Map<String, Object?>? summary;
  List<Map<String, Object?>> rows = const [];
  Map<String, Object?>? nextCursor;
  String? error;
  bool loading = false;
  bool _disposed = false;
  int _generation = 0;
  String? _scope;
  String _start = '', _end = '', kind = 'students';

  static String day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String? get _currentScope =>
      session.isLoading || session.error != null || session.nursery.id.isEmpty
      ? null
      : session.nursery.id;

  void _sessionChanged() {
    if (_disposed || _scope == _currentScope) return;
    _generation++;
    _scope = _currentScope;
    summary = null;
    rows = const [];
    nextCursor = null;
    error = 'The admin session changed. Refresh the report.';
    loading = false;
    notifyListeners();
    if (_scope != null && _start.isNotEmpty) {
      unawaited(load(DateTime.parse(_start), DateTime.parse(_end)));
    }
  }

  Future<void> load(DateTime start, DateTime end) async {
    _start = day(start);
    _end = day(end);
    _scope = _currentScope;
    summary = null;
    rows = const [];
    nextCursor = null;
    await _request({'action': 'summary'}, (result) {
      for (final key in [
        'enrollment',
        'staff',
        'classrooms',
        'invoices',
        'observations',
      ]) {
        if (result[key] is! Map) throw const FormatException('Invalid report.');
      }
      const counts = {
        'enrollment': ['total', 'newInPeriod'],
        'staff': ['total'],
        'classrooms': [
          'total',
          'active',
          'capacity',
          'occupied',
          'available',
          'overCapacity',
          'activeStudentsOutsideActiveRooms',
        ],
        'invoices': [
          'count',
          'voidedCount',
          'billedMinor',
          'paidMinor',
          'outstandingMinor',
          'overdueMinor',
          'receiptsMinor',
          'retainedVoidedMinor',
        ],
      };
      for (final section in counts.entries) {
        final fields = result[section.key] as Map;
        for (final key in section.value) {
          final value = fields[key];
          if (value is! int || value < 0) {
            throw const FormatException('Invalid report count or amount.');
          }
        }
      }
      if (result['currency'] != 'LKR' ||
          result['timezone'] != 'Asia/Colombo' ||
          (result['observations'] as Map)['explanation'] is! String) {
        throw const FormatException('Invalid report contract.');
      }
      summary = Map.unmodifiable(result);
    });
  }

  Future<void> page(String collection, {bool more = false}) async {
    if (!const [
      'students',
      'staff',
      'classrooms',
      'invoices',
      'transactions',
    ].contains(collection)) {
      throw ArgumentError.value(collection);
    }
    final cursor = more && collection == kind ? nextCursor : null;
    if (more && cursor == null) return;
    kind = collection;
    if (!more) rows = const [];
    nextCursor = null;
    await _request(
      {'action': 'page', 'kind': kind, 'pageSize': 25, 'cursor': ?cursor},
      (result) {
        final values = (result['rows'] as List).map(
          (row) => Map<String, Object?>.unmodifiable(
            Map<String, Object?>.from(row as Map),
          ),
        );
        rows = List.unmodifiable([...rows, ...values]);
        nextCursor = result['nextCursor'] == null
            ? null
            : Map<String, Object?>.from(result['nextCursor'] as Map);
      },
    );
  }

  Future<void> _request(
    Map<String, Object?> data,
    void Function(Map<String, Object?>) apply,
  ) async {
    final generation = ++_generation;
    loading = true;
    error = null;
    notifyListeners();
    try {
      if (_scope == null) {
        throw const AdminStudentWriteException(
          'Sign in with a nursery admin account.',
        );
      }
      final result = await _call({...data, 'start': _start, 'end': _end});
      if (_disposed || generation != _generation) return;
      if (result['nurseryId'] != _scope || _scope != _currentScope) {
        throw const FormatException('Invalid report scope.');
      }
      apply(result);
    } on AdminStudentWriteException catch (failure) {
      if (!_disposed && generation == _generation) error = failure.message;
    } catch (_) {
      if (!_disposed && generation == _generation) {
        error = 'The report could not be loaded. Retry or narrow the period.';
      }
    } finally {
      if (!_disposed && generation == _generation) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    session.removeListener(_sessionChanged);
    super.dispose();
  }
}
