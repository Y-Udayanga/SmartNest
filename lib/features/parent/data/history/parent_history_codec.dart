import '../../../../data/models/activity_model.dart';
import '../../../../data/models/attendance_model.dart';
import '../dashboard/parent_dashboard_codec.dart';
import '../models/parent_directory_record.dart';

const int parentHistoryAttendanceLimit = 62;
const int parentHistoryActivityLimit = 40;

/// Inclusive local-day window. Day keys sort correctly as `yyyy-MM-dd`.
class ParentHistoryRange {
  const ParentHistoryRange({required this.startDay, required this.endDay});

  final String startDay;
  final String endDay;

  bool contains(String dayKey) {
    return dayKey.compareTo(startDay) >= 0 && dayKey.compareTo(endDay) <= 0;
  }
}

/// Selected month plus the previous month, so the rate comparison stays scoped.
ParentHistoryRange parentHistoryMonthWindow(DateTime month) {
  final start = DateTime(month.year, month.month - 1, 1);
  final end = DateTime(month.year, month.month + 1, 0);
  return ParentHistoryRange(
    startDay: parentDashboardDayKey(start),
    endDay: parentDashboardDayKey(end),
  );
}

ParentHistoryRange parentHistoryDay(DateTime day) {
  final key = parentDashboardDayKey(day);
  return ParentHistoryRange(startDay: key, endDay: key);
}

class ParentAttendanceTotals {
  const ParentAttendanceTotals({
    required this.present,
    required this.absent,
    required this.lateArrivals,
    required this.excused,
    required this.unmarked,
  });

  final int present;
  final int absent;
  final int lateArrivals;
  final int excused;
  final int unmarked;

  int get total => present + absent + lateArrivals + excused + unmarked;

  /// Late arrivals count as attended. Unmarked days are not counted as absent.
  double get attendancePercentage {
    if (total == 0) return 0;
    return ((present + lateArrivals) / total) * 100;
  }
}

AttendanceRecord? decodeParentHistoryAttendance({
  required String documentId,
  required Map<String, dynamic> data,
  required String studentId,
  required String nurseryId,
  required ParentHistoryRange range,
}) {
  if (!_documentBelongsToStudent(documentId, studentId)) return null;
  final recordStudent = readOptionalString(data['studentId']);
  final recordNursery = readOptionalString(data['nurseryId']);
  if (recordStudent != studentId.trim()) return null;
  if (recordNursery != nurseryId.trim()) return null;
  final dayKey = _dayKeyOf(data['date']);
  if (dayKey == null || !range.contains(dayKey)) return null;
  final status = parentAttendanceStatus(data['status']);
  if (status == null) return null;
  final parsedDay = _dateTimeOf(data['date']);
  if (parsedDay == null) return null;
  return AttendanceRecord(
    id: documentId,
    childId: studentId.trim(),
    date: parsedDay,
    status: status,
    classroomId: readOptionalString(data['classroomId']),
    checkInTime: readOptionalString(data['checkInTime']),
    checkOutTime: readOptionalString(data['checkOutTime']),
    morningTemperatureCelsius: data['morningTemperatureCelsius'] is num
        ? (data['morningTemperatureCelsius'] as num).toDouble()
        : null,
    checkedInBy: readOptionalString(data['checkedInBy']),
    remarks: readOptionalString(data['remarks']),
    absenceReason: readOptionalString(data['absenceReason']),
    teacherNote: readOptionalString(data['teacherNote']),
  );
}

/// A parent may see a published activity or one explicitly marked `visibility=parent`.
/// Drafts and teacher-only notes are dropped.
bool parentHistoryActivityVisible(Map<String, dynamic> data) {
  if (readOptionalString(data['publicationStatus']) == 'published') return true;
  return readOptionalString(data['visibility']) == 'parent';
}

ActivityModel? decodeParentHistoryActivity({
  required ParentDashboardDocument document,
  required String studentId,
  required String nurseryId,
  required ParentHistoryRange range,
}) {
  final data = document.data;
  if (!parentHistoryActivityVisible(data)) return null;
  if (readOptionalString(data['nurseryId']) != nurseryId.trim()) return null;
  if (!readStringList(data['studentIds']).contains(studentId.trim())) {
    return null;
  }
  final dayKey = _dayKeyOf(data['date']);
  if (dayKey == null || !range.contains(dayKey)) return null;
  final when = _dateTimeOf(data['date']);
  if (when == null) return null;
  return ActivityModel(
    id: document.id,
    childId: studentId.trim(),
    date: when,
    title: readOptionalString(data['title']) ?? 'Published activity',
    category: readOptionalString(data['category']) ?? 'Activity',
    description: readOptionalString(data['description']) ?? '',
    time: readOptionalString(data['time']) ?? '',
    startTime: readOptionalString(data['startTime']) ?? '',
    endTime: readOptionalString(data['endTime']) ?? '',
    durationMinutes: data['durationMinutes'] is num
        ? (data['durationMinutes'] as num).toInt()
        : 0,
    teacherNotes: readOptionalString(data['teacherNotes']) ?? '',
    mood: readOptionalString(data['mood']) ?? '',
    iconName: readOptionalString(data['iconName']) ?? 'palette',
  );
}

List<AttendanceRecord> parentAttendanceForMonth(
  List<AttendanceRecord> records,
  DateTime month,
) {
  final monthRecords = records
      .where(
        (record) =>
            record.date.year == month.year && record.date.month == month.month,
      )
      .toList();
  monthRecords.sort((a, b) => b.date.compareTo(a.date));
  return monthRecords;
}

ParentAttendanceTotals parentAttendanceTotals(List<AttendanceRecord> records) {
  var present = 0;
  var absent = 0;
  var lateArrivals = 0;
  var excused = 0;
  var unmarked = 0;
  for (final record in records) {
    switch (record.status) {
      case AttendanceStatus.present:
        present += 1;
      case AttendanceStatus.absent:
        absent += 1;
      case AttendanceStatus.lateArrival:
        lateArrivals += 1;
      case AttendanceStatus.excused:
        excused += 1;
      case AttendanceStatus.unmarked:
        unmarked += 1;
    }
  }
  return ParentAttendanceTotals(
    present: present,
    absent: absent,
    lateArrivals: lateArrivals,
    excused: excused,
    unmarked: unmarked,
  );
}

/// Same chips as the attendance screen. Absent does not include unmarked.
List<AttendanceRecord> filterParentAttendance(
  List<AttendanceRecord> records,
  String filter,
) {
  switch (filter) {
    case 'Present':
      return records
          .where((record) => record.status == AttendanceStatus.present)
          .toList();
    case 'Absent':
      return records
          .where((record) => record.status == AttendanceStatus.absent)
          .toList();
    case 'Late':
      return records
          .where((record) => record.status == AttendanceStatus.lateArrival)
          .toList();
    default:
      return records;
  }
}

List<ActivityModel> filterParentActivities(
  List<ActivityModel> activities,
  String category,
) {
  if (category == 'All') return activities;
  return activities.where((activity) => activity.category == category).toList();
}

List<AttendanceRecord> keepParentAttendance(
  List<AttendanceRecord> records, {
  required String studentId,
  required ParentHistoryRange range,
}) {
  return records
      .where(
        (record) =>
            record.childId == studentId.trim() &&
            range.contains(parentDashboardDayKey(record.date)),
      )
      .toList();
}

List<ActivityModel> keepParentActivities(
  List<ActivityModel> activities, {
  required String studentId,
  required ParentHistoryRange range,
}) {
  return activities
      .where(
        (activity) =>
            activity.childId == studentId.trim() &&
            range.contains(parentDashboardDayKey(activity.date)),
      )
      .toList();
}

bool _documentBelongsToStudent(String documentId, String studentId) {
  final match = RegExp(r'_(\d{4}-\d{2}-\d{2})$').firstMatch(documentId);
  if (match == null) return true;
  return documentId.substring(0, match.start) == studentId.trim();
}

String? _dayKeyOf(dynamic raw) {
  if (raw is String) {
    final value = raw.trim();
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return value;
  }
  final parsed = _dateTimeOf(raw);
  if (parsed == null) return null;
  return parentDashboardDayKey(parsed);
}

DateTime? _dateTimeOf(dynamic raw) {
  if (raw is DateTime) return raw;
  if (raw is String) {
    final value = raw.trim();
    if (value.isEmpty) return null;
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
      final parts = value.split('-');
      return DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
    }
    return DateTime.tryParse(value);
  }
  return null;
}
