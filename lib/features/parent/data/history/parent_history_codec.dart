import '../../../../data/models/activity_model.dart';
import '../../../../data/models/attendance_model.dart';
import '../dashboard/parent_dashboard_codec.dart';
import '../models/parent_directory_record.dart';

const int parentHistoryAttendanceLimit = 62;
const int parentHistoryActivityLimit = 40;

/// Asia/Colombo has no daylight saving. Nursery days use this fixed offset.
const Duration _colomboOffset = Duration(hours: 5, minutes: 30);

/// Colombo wall clock for the nursery day the parent is viewing.
DateTime parentNurseryNow([DateTime? instant]) {
  final wall = (instant ?? DateTime.now()).toUtc().add(_colomboOffset);
  return DateTime(
    wall.year,
    wall.month,
    wall.day,
    wall.hour,
    wall.minute,
    wall.second,
    wall.millisecond,
  );
}

/// Calendar fields of a selected nursery day. Do not shift them through UTC.
String parentHistoryCalendarKey(DateTime day) {
  final year = day.year.toString().padLeft(4, '0');
  final month = day.month.toString().padLeft(2, '0');
  final date = day.day.toString().padLeft(2, '0');
  return '$year-$month-$date';
}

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
    startDay: parentHistoryCalendarKey(start),
    endDay: parentHistoryCalendarKey(end),
  );
}

ParentHistoryRange parentHistoryDay(DateTime day) {
  final key = parentHistoryCalendarKey(day);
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
  int get markedDays => present + lateArrivals + absent;
  int get attended => present + lateArrivals;

  /// Formula: attended / total marked days (unmarked days are excluded)
  double get attendancePercentage {
    if (markedDays == 0) return 0;
    return (attended / markedDays) * 100;
  }
}

AttendanceRecord? decodeParentHistoryAttendance({
  required String documentId,
  required Map<String, dynamic> data,
  required String studentId,
  required String nurseryId,
  required ParentHistoryRange range,
}) {
  final day = _dayKeyOf(data['date']);
  final canonical =
      '$nurseryId~${data['classroomId']}~${day?.replaceAll('-', '')}~$studentId';
  if (!_documentBelongsToStudent(documentId, studentId) &&
      documentId != canonical)
    return null;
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
    checkInTime:
        readOptionalString(data['checkInTime']) ??
        readOptionalString(data['arrivalTime']),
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
  final startTime = readOptionalString(data['startTime']) ?? '';
  final endTime = readOptionalString(data['endTime']) ?? '';
  final classroom =
      readOptionalString(data['className']) ??
      readOptionalString(data['classroomName']);
  final teacher =
      readOptionalString(data['teacherName']) ??
      readOptionalString(data['teacher']);
  final tags = <String>[
    if (classroom != null) 'classroom:$classroom',
    if (teacher != null) 'teacher:$teacher',
    ...readStringList(data['tags']),
  ];
  return ActivityModel(
    id: document.id,
    childId: studentId.trim(),
    date: _calendarDate(dayKey),
    title: readOptionalString(data['title']) ?? 'Published activity',
    category:
        readOptionalString(data['category']) ??
        readOptionalString(data['activityType']) ??
        readOptionalString(data['type']) ??
        'Activity',
    description: readOptionalString(data['description']) ?? '',
    time: readOptionalString(data['time']) ?? startTime,
    startTime: startTime,
    endTime: endTime,
    durationMinutes: data['durationMinutes'] is num
        ? (data['durationMinutes'] as num).toInt()
        : 0,
    teacherNotes: _publishedLearningNote(data),
    mood: readOptionalString(data['mood']) ?? '',
    participationStatus: readOptionalString(data['participationStatus']) ?? '',
    learningObjective: readOptionalString(data['learningObjective']) ?? '',
    skillsPracticed: readStringList(data['skillsPracticed'] ?? data['skills']),
    tags: tags,
    iconName: readOptionalString(data['iconName']) ?? 'palette',
    illustrationEmoji: readOptionalString(data['illustrationEmoji']) ?? '🎨',
    photoUrl: _authorizedAttachment(data),
  );
}

String parentActivityClassroom(ActivityModel activity) {
  return _tagged(activity, 'classroom:');
}

String parentActivityTeacher(ActivityModel activity) {
  return _tagged(activity, 'teacher:');
}

String _tagged(ActivityModel activity, String prefix) {
  for (final tag in activity.tags) {
    if (tag.startsWith(prefix)) return tag.substring(prefix.length);
  }
  return '';
}

/// Published learning notes only. Private teacher fields stay off the model.
String _publishedLearningNote(Map<String, dynamic> data) {
  return readOptionalString(data['teacherNotes']) ??
      readOptionalString(data['learningNotes']) ??
      '';
}

String? _authorizedAttachment(Map<String, dynamic> data) {
  final direct = readOptionalString(data['photoUrl']);
  if (_https(direct)) return direct;
  final attachments = data['attachments'];
  if (attachments is! List) return null;
  for (final item in attachments) {
    if (item is String && _https(item)) return item;
    if (item is Map) {
      final url =
          readOptionalString(item['url']) ??
          readOptionalString(item['downloadUrl']);
      if (_https(url)) return url;
    }
  }
  return null;
}

DateTime _calendarDate(String dayKey) {
  final parts = dayKey.split('-');
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
    12,
  );
}

bool _https(String? value) {
  if (value == null) return false;
  final uri = Uri.tryParse(value);
  return uri != null && (uri.scheme == 'https' || uri.scheme == 'http');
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
            range.contains(parentHistoryCalendarKey(record.date)),
      )
      .toList();
}

List<ActivityModel> keepParentActivities(
  List<ActivityModel> activities, {
  required String studentId,
  required ParentHistoryRange range,
}) {
  final kept = activities
      .where(
        (activity) =>
            activity.childId == studentId.trim() &&
            range.contains(parentHistoryCalendarKey(activity.date)),
      )
      .toList();
  kept.sort((a, b) {
    final byDay = parentHistoryCalendarKey(a.date)
        .compareTo(parentHistoryCalendarKey(b.date));
    if (byDay != 0) return byDay;
    return _clockMinutes(a).compareTo(_clockMinutes(b));
  });
  return kept;
}

int _clockMinutes(ActivityModel activity) {
  final raw = activity.startTime.trim().isNotEmpty
      ? activity.startTime
      : activity.time;
  final match = RegExp(
    r'^(\d{1,2})(?::(\d{2}))?\s*(AM|PM)?$',
    caseSensitive: false,
  ).firstMatch(raw.trim());
  if (match == null) return 24 * 60;
  var hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2) ?? '0');
  final meridiem = match.group(3)?.toUpperCase();
  if (hour > 23 || minute > 59) return 24 * 60;
  if (meridiem == 'PM' && hour < 12) hour += 12;
  if (meridiem == 'AM' && hour == 12) hour = 0;
  return hour * 60 + minute;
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
