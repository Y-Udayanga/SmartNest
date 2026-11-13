import '../../../../data/models/activity_model.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../../data/models/event_model.dart';

enum ParentDashboardPhase { loading, ready, permissionDenied, failure }

/// One published notice the parent is allowed to see.
class ParentAnnouncement {
  const ParentAnnouncement({
    required this.id,
    required this.title,
    required this.body,
  });

  final String id;
  final String title;
  final String body;
}

/// Bounded home-screen summary for one selected child.
///
/// Missing attendance and teacher notes stay null. Callers must not replace
/// them with demo copy.
class ParentDashboardSnapshot {
  const ParentDashboardSnapshot({
    required this.phase,
    this.message = '',
    this.todayAttendance,
    this.teacherNote,
    this.activities = const [],
    this.announcements = const [],
    this.events = const [],
  });

  const ParentDashboardSnapshot.loading()
    : this(phase: ParentDashboardPhase.loading);

  const ParentDashboardSnapshot.permissionDenied([
    String message =
        'These dashboard records are not available for the signed-in parent.',
  ]) : this(phase: ParentDashboardPhase.permissionDenied, message: message);

  const ParentDashboardSnapshot.failure([
    String message = 'Dashboard records could not be loaded.',
  ]) : this(phase: ParentDashboardPhase.failure, message: message);

  final ParentDashboardPhase phase;
  final String message;
  final AttendanceRecord? todayAttendance;
  final String? teacherNote;
  final List<ActivityModel> activities;
  final List<ParentAnnouncement> announcements;
  final List<PreschoolEvent> events;

  bool get isLoading => phase == ParentDashboardPhase.loading;
  bool get isReady => phase == ParentDashboardPhase.ready;
  bool get isPermissionDenied => phase == ParentDashboardPhase.permissionDenied;
  bool get isFailure => phase == ParentDashboardPhase.failure;

  String get attendanceSummary => parentAttendanceSummary(todayAttendance);

  String get activitySummary {
    if (activities.isEmpty) return 'No published activities today';
    return '${activities.length} published • ${activities.first.title}';
  }

  String get eventSummary {
    if (events.isEmpty) return 'No upcoming events published';
    return events.first.title;
  }
}

/// Builds the attendance line from a real record only.
String parentAttendanceSummary(AttendanceRecord? record) {
  if (record == null) return 'Not recorded today';
  final parts = <String>[record.statusLabel];
  final checkIn = record.checkInTime?.trim();
  if (checkIn != null && checkIn.isNotEmpty) {
    parts.add('In at $checkIn');
  }
  final temperature = record.morningTemperatureCelsius;
  if (temperature != null) {
    parts.add('${temperature.toStringAsFixed(1)}°C');
  }
  return parts.join(' • ');
}

/// Uses a published attendance note, then a published activity note.
///
/// An empty result means the nursery has not published a note.
String? parentTeacherNote(
  AttendanceRecord? attendance,
  List<ActivityModel> activities,
) {
  final fromAttendance = attendance?.teacherNote?.trim();
  if (fromAttendance != null && fromAttendance.isNotEmpty) {
    return fromAttendance;
  }
  for (final activity in activities) {
    final note = activity.teacherNotes.trim();
    if (note.isNotEmpty) return note;
  }
  return null;
}
