import 'package:intl/intl.dart';

enum AdminEventStatus { draft, published, archived }

enum AdminEventAudience { nursery, classrooms }

/// Event instants are UTC. Wall-clock getters always use Asia/Colombo.
class AdminEventModel {
  static const timezone = 'Asia/Colombo';
  static const categories = [
    'School Events',
    'Parent Meetings',
    'Holidays',
    'Celebrations',
    'Educational Programs',
  ];

  const AdminEventModel({
    required this.id,
    required this.title,
    required this.startsAt,
    required this.endsAt,
    this.description = '',
    this.location = '',
    this.category = 'School Events',
    this.status = AdminEventStatus.draft,
    this.audience = AdminEventAudience.nursery,
    this.classroomIds = const [],
    this.rsvpEnabled = false,
    this.rsvpClosesAt,
  });

  final String id, title, description, location, category;
  final DateTime startsAt;
  final DateTime? endsAt;
  final AdminEventStatus status;
  final AdminEventAudience audience;
  final List<String> classroomIds;
  final bool rsvpEnabled;
  final DateTime? rsvpClosesAt;

  static DateTime colomboClock(DateTime instant) =>
      instant.toUtc().add(const Duration(minutes: 330));
  static DateTime instantFromColombo(DateTime wallClock) => DateTime.utc(
    wallClock.year,
    wallClock.month,
    wallClock.day,
    wallClock.hour,
    wallClock.minute,
  ).subtract(const Duration(minutes: 330));
  static String localSchedule(DateTime instant) =>
      DateFormat("yyyy-MM-dd'T'HH:mm", 'en_US').format(colomboClock(instant));
  String get scheduleLabel =>
      DateFormat('MMM d, yyyy • h:mm a').format(colomboClock(startsAt));
  bool canRsvp(DateTime now) =>
      status == AdminEventStatus.published &&
      rsvpEnabled &&
      rsvpClosesAt != null &&
      now.isBefore(startsAt) &&
      now.isBefore(rsvpClosesAt!);

  String? validate({required DateTime now, AdminEventModel? previous}) {
    if (title.trim().isEmpty || location.trim().isEmpty) {
      return 'Enter an event title and venue.';
    }
    if (!categories.contains(category)) return 'Select an event category.';
    if (endsAt == null || !endsAt!.isAfter(startsAt)) {
      return 'The event must end after it starts.';
    }
    if (status == AdminEventStatus.archived) {
      return 'Use Archive to retain this event.';
    }
    final rescheduled =
        previous == null ||
        previous.startsAt != startsAt ||
        previous.endsAt != endsAt;
    final newlyPublished =
        status == AdminEventStatus.published &&
        previous?.status != AdminEventStatus.published;
    if ((rescheduled || newlyPublished) && !startsAt.isAfter(now)) {
      return 'Schedule the event in the future.';
    }
    if (audience == AdminEventAudience.classrooms && classroomIds.isEmpty) {
      return 'Select at least one classroom.';
    }
    if (classroomIds.length > 30 ||
        classroomIds.toSet().length != classroomIds.length) {
      return 'Select up to 30 unique classrooms.';
    }
    if (audience == AdminEventAudience.nursery && classroomIds.isNotEmpty) {
      return 'Nursery events have no classroom filter.';
    }
    if (rsvpEnabled) {
      if (rsvpClosesAt == null || rsvpClosesAt!.isAfter(startsAt)) {
        return 'RSVP must close on or before the event starts.';
      }
      if ((previous?.rsvpEnabled != true ||
              previous?.rsvpClosesAt != rsvpClosesAt) &&
          !rsvpClosesAt!.isAfter(now)) {
        return 'Choose a future RSVP deadline.';
      }
    }
    return null;
  }

  AdminEventModel copyWith({
    String? id,
    String? title,
    String? description,
    String? location,
    String? category,
    DateTime? startsAt,
    DateTime? endsAt,
    AdminEventStatus? status,
    AdminEventAudience? audience,
    List<String>? classroomIds,
    bool? rsvpEnabled,
    DateTime? rsvpClosesAt,
  }) => AdminEventModel(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    location: location ?? this.location,
    category: category ?? this.category,
    startsAt: startsAt ?? this.startsAt,
    endsAt: endsAt ?? this.endsAt,
    status: status ?? this.status,
    audience: audience ?? this.audience,
    classroomIds: classroomIds ?? this.classroomIds,
    rsvpEnabled: rsvpEnabled ?? this.rsvpEnabled,
    rsvpClosesAt: rsvpClosesAt ?? this.rsvpClosesAt,
  );
}
