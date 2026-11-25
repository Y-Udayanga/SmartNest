import '../../../../data/models/activity_model.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../../data/models/event_model.dart';
import '../models/parent_dashboard_snapshot.dart';
import '../models/parent_directory_record.dart';

class ParentDashboardDocument {
  const ParentDashboardDocument({required this.id, required this.data});

  final String id;
  final Map<String, dynamic> data;
}

const int parentDashboardActivityLimit = 20;
const int parentDashboardAnnouncementLimit = 10;
const int parentDashboardEventLimit = 8;

/// Asia/Colombo has no daylight saving. Nursery days use this fixed offset.
const Duration _colomboOffset = Duration(hours: 5, minutes: 30);

/// Colombo calendar day, not the device timezone.
String parentDashboardDayKey(DateTime time) {
  final wall = time.toUtc().add(_colomboOffset);
  final year = wall.year.toString().padLeft(4, '0');
  final month = wall.month.toString().padLeft(2, '0');
  final day = wall.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// Colombo midnight as an absolute instant for `startsAt` queries.
DateTime parentDashboardStartOfDay(DateTime time) {
  final wall = time.toUtc().add(_colomboOffset);
  return DateTime.utc(wall.year, wall.month, wall.day).subtract(_colomboOffset);
}

String parentAttendanceDocumentId(String studentId, String dayKey) {
  return '${studentId.trim()}_${dayKey.trim()}';
}

AttendanceRecord? decodeParentAttendance({
  required String documentId,
  required Map<String, dynamic>? data,
  required String studentId,
  required String nurseryId,
  required String dayKey,
}) {
  if (data == null || data.isEmpty) return null;
  final classroomId = readOptionalString(data['classroomId']);
  final canonicalId =
      '$nurseryId~$classroomId~${dayKey.replaceAll('-', '')}~$studentId';
  if (documentId != parentAttendanceDocumentId(studentId, dayKey) &&
      documentId != canonicalId)
    return null;
  final recordStudent = readOptionalString(data['studentId']);
  final recordNursery = readOptionalString(data['nurseryId']);
  if (recordStudent != studentId.trim()) return null;
  if (recordNursery != nurseryId.trim()) return null;
  final recordDay = _dayKeyOf(data['date']);
  if (recordDay != null && recordDay != dayKey) return null;
  final status = parentAttendanceStatus(data['status']);
  if (status == null) return null;
  final parsedDay = _dateTimeOf(data['date']) ?? _dateTimeOf(dayKey);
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
    morningTemperatureCelsius: _temperature(data['morningTemperatureCelsius']),
    checkedInBy: readOptionalString(data['checkedInBy']),
    remarks: readOptionalString(data['remarks']),
    absenceReason: readOptionalString(data['absenceReason']),
    teacherNote: readOptionalString(data['teacherNote']),
  );
}

ActivityModel? decodeParentActivity({
  required ParentDashboardDocument document,
  required String studentId,
  required String nurseryId,
  required String classroomId,
  required String dayKey,
}) {
  final data = document.data;
  if (readOptionalString(data['publicationStatus']) != 'published') return null;
  if (readOptionalString(data['nurseryId']) != nurseryId.trim()) return null;
  final classId = readOptionalString(data['classId']);
  if (classroomId.trim().isNotEmpty && classId != classroomId.trim()) {
    return null;
  }
  if (!readStringList(data['studentIds']).contains(studentId.trim())) {
    return null;
  }
  final recordDay = _dayKeyOf(data['date']);
  if (recordDay != dayKey) return null;
  final when = _dateTimeOf(data['date']);
  if (when == null) return null;
  final title = readOptionalString(data['title']) ?? 'Published activity';
  return ActivityModel(
    id: document.id,
    childId: studentId.trim(),
    date: when,
    title: title,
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

ParentAnnouncement? decodeParentAnnouncement({
  required ParentDashboardDocument document,
  required String nurseryId,
  required String classroomId,
}) {
  final data = document.data;
  if (readOptionalString(data['publicationStatus']) != 'published') return null;
  if (readOptionalString(data['nurseryId']) != nurseryId.trim()) return null;
  final audience = readOptionalString(data['audience']);
  if (audience == 'parent' || audience == 'all' || audience == 'nursery') {
    return _announcement(document.id, data);
  }
  if (audience != 'classroom') return null;
  final classes = readStringList(data['classroomIds']);
  if (classroomId.trim().isEmpty || !classes.contains(classroomId.trim())) {
    return null;
  }
  return _announcement(document.id, data);
}

PreschoolEvent? decodeParentEvent({
  required ParentDashboardDocument document,
  required String nurseryId,
  required String classroomId,
  required DateTime startOfToday,
}) {
  final data = document.data;
  if (data['published'] != true) return null;
  if (readOptionalString(data['nurseryId']) != nurseryId.trim()) return null;
  if (!_eventVisibleToClassroom(data, classroomId)) return null;
  final startsAt = _dateTimeOf(data['startsAt']);
  if (startsAt == null || startsAt.isBefore(startOfToday)) return null;
  final title = readOptionalString(data['title']);
  if (title == null) return null;
  return PreschoolEvent(
    id: document.id,
    nurseryId: nurseryId.trim(),
    title: title,
    description: readOptionalString(data['description']) ?? '',
    dateTime: startsAt,
    timeString: readOptionalString(data['timeString']) ?? '',
    location: readOptionalString(data['location']) ?? '',
    category: readOptionalString(data['category']) ?? 'School Events',
  );
}

List<T> capParentDashboard<T>(List<T> values, int limit) {
  if (values.length <= limit) return List<T>.unmodifiable(values);
  return List<T>.unmodifiable(values.take(limit));
}

ParentAnnouncement _announcement(String id, Map<String, dynamic> data) {
  return ParentAnnouncement(
    id: id,
    title: readOptionalString(data['title']) ?? 'Announcement',
    body: readOptionalString(data['body']) ?? '',
  );
}

bool _eventVisibleToClassroom(Map<String, dynamic> data, String classroomId) {
  final audience = readOptionalString(data['audience']);
  final classes = readStringList(data['classroomIds']);
  if (classes.isEmpty) {
    return audience == null ||
        audience == 'all' ||
        audience == 'parent' ||
        audience == 'nursery';
  }
  if (classroomId.trim().isEmpty) return false;
  if (!classes.contains(classroomId.trim())) return false;
  return audience == null ||
      audience == 'all' ||
      audience == 'parent' ||
      audience == 'nursery' ||
      audience == 'classroom';
}

/// Maps a teacher-written status. Unknown values are not treated as present.
AttendanceStatus? parentAttendanceStatus(dynamic raw) {
  final value = readOptionalString(raw);
  switch (value) {
    case 'present':
      return AttendanceStatus.present;
    case 'late':
    case 'lateArrival':
    case 'late_arrival':
      return AttendanceStatus.lateArrival;
    case 'absent':
      return AttendanceStatus.absent;
    case 'excused':
      return AttendanceStatus.excused;
    case 'unmarked':
      return AttendanceStatus.unmarked;
    default:
      return null;
  }
}

double? _temperature(dynamic raw) {
  if (raw is! num) return null;
  return raw.toDouble();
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
