import '../../../../data/models/activity_model.dart';
import '../../../../data/models/attendance_model.dart';

enum ParentHistoryPhase { loading, ready, permissionDenied, failure }

/// Records read for one selected child and date window.
///
/// This module never creates or updates attendance.
class ParentHistorySnapshot {
  const ParentHistorySnapshot({
    required this.phase,
    this.message = '',
    this.attendance = const [],
    this.activities = const [],
  });

  const ParentHistorySnapshot.loading()
    : this(phase: ParentHistoryPhase.loading);

  const ParentHistorySnapshot.permissionDenied([
    String message =
        'These records are not available for the signed-in parent.',
  ]) : this(phase: ParentHistoryPhase.permissionDenied, message: message);

  const ParentHistorySnapshot.failure([
    String message = 'Records could not be loaded.',
  ]) : this(phase: ParentHistoryPhase.failure, message: message);

  final ParentHistoryPhase phase;
  final String message;
  final List<AttendanceRecord> attendance;
  final List<ActivityModel> activities;

  bool get isLoading => phase == ParentHistoryPhase.loading;
  bool get isReady => phase == ParentHistoryPhase.ready;
  bool get isPermissionDenied => phase == ParentHistoryPhase.permissionDenied;
  bool get isFailure => phase == ParentHistoryPhase.failure;
}
