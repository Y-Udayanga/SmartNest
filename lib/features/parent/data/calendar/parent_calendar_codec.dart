import '../../../../data/models/event_model.dart';
import '../dashboard/parent_dashboard_codec.dart';
import '../models/parent_directory_record.dart';

const Duration parentColomboOffset = Duration(hours: 5, minutes: 30);
const int parentCalendarEventLimit = 30;
const int parentCalendarAnnouncementLimit = 20;
const int parentCalendarRsvpLimit = 40;

const parentCalendarOfflineMessage =
    'You are offline. This RSVP was not saved.';

/// Inclusive start and exclusive end of one calendar month in Asia/Colombo.
class ParentCalendarRange {
  const ParentCalendarRange({
    required this.year,
    required this.month,
    required this.startUtc,
    required this.endUtc,
  });

  final int year;
  final int month;
  final DateTime startUtc;
  final DateTime endUtc;

  bool containsInstant(DateTime instant) {
    final utc = instant.toUtc();
    return !utc.isBefore(startUtc) && utc.isBefore(endUtc);
  }
}

/// Midnight at the start of [month] in Asia/Colombo, stored as a UTC instant.
ParentCalendarRange parentColomboMonthRange(int year, int month) {
  final startUtc = DateTime.utc(year, month, 1).subtract(parentColomboOffset);
  final endUtc = DateTime.utc(year, month + 1, 1).subtract(parentColomboOffset);
  return ParentCalendarRange(
    year: year,
    month: month,
    startUtc: startUtc,
    endUtc: endUtc,
  );
}

/// Wall-clock fields for Asia/Colombo. The returned value is not a UTC instant.
DateTime parentColomboWallClock(DateTime instant) {
  final shifted = instant.toUtc().add(parentColomboOffset);
  return DateTime(
    shifted.year,
    shifted.month,
    shifted.day,
    shifted.hour,
    shifted.minute,
  );
}

class ParentEventRsvp {
  const ParentEventRsvp({
    required this.eventId,
    required this.uid,
    required this.studentId,
    required this.nurseryId,
    required this.status,
  });

  final String eventId;
  final String uid;
  final String studentId;
  final String nurseryId;

  /// `going`, `not_going`, or `maybe`.
  final String status;
}

/// Published event for this nursery and classroom. Teacher-only rows are dropped.
PreschoolEvent? decodeParentCalendarEvent({
  required ParentDashboardDocument document,
  required String nurseryId,
  required String classroomId,
  required ParentCalendarRange range,
}) {
  final data = document.data;
  if (data['published'] != true || data['archived'] == true) return null;
  final publication =
      readOptionalString(data['publicationStatus']) ??
      readOptionalString(data['status']);
  if (publication == 'draft' || publication == 'archived') return null;
  if (readOptionalString(data['nurseryId']) != nurseryId.trim()) return null;
  if (!_eventAudienceAllowed(data, classroomId)) return null;
  final startsAt = _instant(data['startsAt']);
  if (startsAt == null || !range.containsInstant(startsAt)) return null;
  final title = readOptionalString(data['title']);
  if (title == null) return null;
  final wall = parentColomboWallClock(startsAt);
  final endWall = _wall(data['endsAt']);
  final category = _eventCategory(readOptionalString(data['category']));
  final imageUrl = readOptionalString(data['imageUrl']);
  return PreschoolEvent(
    id: document.id,
    nurseryId: nurseryId.trim(),
    title: title,
    description: readOptionalString(data['description']) ?? '',
    dateTime: wall,
    endDateTime: endWall,
    timeString: readOptionalString(data['timeString']) ?? _clock(wall),
    startTime: readOptionalString(data['startTime']) ?? _clock(wall),
    endTime:
        readOptionalString(data['endTime']) ??
        (endWall == null ? '' : _clock(endWall)),
    location:
        readOptionalString(data['location']) ??
        readOptionalString(data['venue']) ??
        '',
    venueDetails: readOptionalString(data['venueDetails']) ?? '',
    category: category,
    illustrationEmoji: readOptionalString(data['illustrationEmoji']) ?? '🎉',
    imageUrl: _https(imageUrl) ? imageUrl : null,
    requiresRsvp: data['requiresRsvp'] == true,
    organizer: readOptionalString(data['organizer']) ?? '',
    schedule: readStringList(data['schedule']),
    materialsRequired: readOptionalString(data['materialsRequired']) ?? '',
    parentInstructions: readOptionalString(data['parentInstructions']) ?? '',
  );
}

bool _https(String? value) {
  if (value == null) return false;
  final uri = Uri.tryParse(value);
  return uri != null && (uri.scheme == 'https' || uri.scheme == 'http');
}

/// Published parent, nursery-wide, or this classroom notice.
///
/// `teacher`, `staff`, and `visibility: private` are not returned.
NurseryAnnouncement? decodeParentCalendarAnnouncement({
  required ParentDashboardDocument document,
  required String nurseryId,
  required String classroomId,
}) {
  final data = document.data;
  if (readOptionalString(data['publicationStatus']) != 'published') return null;
  if (readOptionalString(data['visibility']) == 'private') return null;
  if (readOptionalString(data['nurseryId']) != nurseryId.trim()) return null;
  if (!_announcementAudienceAllowed(data, classroomId)) return null;
  final title = readOptionalString(data['title']);
  if (title == null) return null;
  final body =
      readOptionalString(data['body']) ??
      readOptionalString(data['fullContent']) ??
      '';
  final summary = readOptionalString(data['summary']) ?? body;
  final publishedAt = _instant(data['publishedAt']) ?? _instant(data['date']);
  return NurseryAnnouncement(
    id: document.id,
    title: title,
    summary: summary,
    fullContent: body.isEmpty ? summary : body,
    date: publishedAt == null
        ? parentColomboWallClock(DateTime.now().toUtc())
        : parentColomboWallClock(publishedAt),
    category: readOptionalString(data['category']) ?? 'Notice',
    isUrgent: data['isUrgent'] == true || data['urgent'] == true,
    iconEmoji: readOptionalString(data['iconEmoji']) ?? '📢',
    author: readOptionalString(data['author']) ?? 'Nursery',
  );
}

ParentEventRsvp? decodeParentEventRsvp({
  required String documentId,
  required Map<String, dynamic> data,
  required String uid,
  required String studentId,
  required String nurseryId,
}) {
  if (documentId.trim() != uid.trim()) return null;
  if (readOptionalString(data['uid']) != uid.trim()) return null;
  if (readOptionalString(data['studentId']) != studentId.trim()) return null;
  if (readOptionalString(data['nurseryId']) != nurseryId.trim()) return null;
  final eventId = readOptionalString(data['eventId']);
  final status = parentRsvpStored(data['status']);
  if (eventId == null || eventId.contains('/') || status == null) return null;
  return ParentEventRsvp(
    eventId: eventId,
    uid: uid.trim(),
    studentId: studentId.trim(),
    nurseryId: nurseryId.trim(),
    status: status,
  );
}

/// UI labels used by the calendar. Unknown values are not an RSVP.
String? parentRsvpLabel(String? stored) {
  switch (parentRsvpStored(stored)) {
    case 'going':
      return 'Going';
    case 'not_going':
      return 'Not Going';
    case 'maybe':
      return 'Maybe';
    default:
      return null;
  }
}

String? parentRsvpStored(dynamic raw) {
  final value = readOptionalString(raw)?.toLowerCase().replaceAll(' ', '_');
  switch (value) {
    case 'going':
      return 'going';
    case 'not_going':
    case 'notgoing':
      return 'not_going';
    case 'maybe':
      return 'maybe';
    default:
      return null;
  }
}

List<PreschoolEvent> applyParentEventRsvps(
  List<PreschoolEvent> events,
  Map<String, ParentEventRsvp> rsvps,
) {
  return List<PreschoolEvent>.unmodifiable(
    events.map((event) {
      final label = parentRsvpLabel(rsvps[event.id]?.status);
      if (label == null) return event;
      return event.copyWith(parentRsvpStatus: label);
    }),
  );
}

List<PreschoolEvent> filterParentCalendarEvents(
  List<PreschoolEvent> events, {
  required String category,
  DateTime? selectedDate,
  required bool calendarView,
  DateTime? now,
}) {
  var list = events;
  if (calendarView && selectedDate != null) {
    list = list
        .where(
          (event) =>
              event.dateTime.year == selectedDate.year &&
              event.dateTime.month == selectedDate.month &&
              event.dateTime.day == selectedDate.day,
        )
        .toList();
  }
  if (category == 'All') return List<PreschoolEvent>.unmodifiable(list);
  if (category == 'Upcoming') {
    final clock = now ?? parentColomboWallClock(DateTime.now());
    return List<PreschoolEvent>.unmodifiable(
      list.where(
        (event) =>
            event.dateTime.isAfter(clock.subtract(const Duration(hours: 12))),
      ),
    );
  }
  const names = {
    'Meetings': 'Parent Meetings',
    'Celebrations': 'Celebrations',
    'Holidays': 'Holidays',
    'Educational': 'Educational Programs',
    'School Events': 'School Events',
  };
  final name = names[category];
  if (name == null) return List<PreschoolEvent>.unmodifiable(list);
  return List<PreschoolEvent>.unmodifiable(
    list.where((event) => event.category == name),
  );
}

bool _eventAudienceAllowed(Map<String, dynamic> data, String classroomId) {
  final audience = readOptionalString(data['audience']);
  if (audience == 'teacher' || audience == 'staff' || audience == 'admin') {
    return false;
  }
  final classes = readStringList(data['classroomIds']);
  if (classes.isEmpty) {
    return audience == null ||
        audience == 'all' ||
        audience == 'parent' ||
        audience == 'nursery';
  }
  if (classroomId.trim().isEmpty || !classes.contains(classroomId.trim())) {
    return false;
  }
  return audience == null ||
      audience == 'all' ||
      audience == 'parent' ||
      audience == 'nursery' ||
      audience == 'classroom';
}

bool _announcementAudienceAllowed(
  Map<String, dynamic> data,
  String classroomId,
) {
  final audience = readOptionalString(data['audience']);
  if (audience == 'parent' || audience == 'all' || audience == 'nursery') {
    return true;
  }
  if (audience != 'classroom') return false;
  final classes = readStringList(data['classroomIds']);
  return classroomId.trim().isNotEmpty && classes.contains(classroomId.trim());
}

String _eventCategory(String? raw) {
  switch (raw) {
    case 'Parent Meetings':
    case 'Meetings':
      return 'Parent Meetings';
    case 'Celebrations':
    case 'Celebration':
      return 'Celebrations';
    case 'Holidays':
    case 'Holiday':
      return 'Holidays';
    case 'Educational Programs':
    case 'Educational':
      return 'Educational Programs';
    case 'School Events':
      return 'School Events';
    default:
      return 'School Events';
  }
}

DateTime? _instant(dynamic raw) {
  if (raw is DateTime) return raw.toUtc();
  if (raw is String) {
    final value = raw.trim();
    if (value.isEmpty) return null;
    return DateTime.tryParse(value)?.toUtc();
  }
  return null;
}

DateTime? _wall(dynamic raw) {
  final instant = _instant(raw);
  if (instant == null) return null;
  return parentColomboWallClock(instant);
}

String _clock(DateTime wall) {
  final hour = wall.hour % 12 == 0 ? 12 : wall.hour % 12;
  final minute = wall.minute.toString().padLeft(2, '0');
  final suffix = wall.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $suffix';
}
