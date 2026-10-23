class PreschoolEvent {
  final String id;
  final String nurseryId;
  final String title;
  final String description;
  final DateTime dateTime;
  final DateTime? endDateTime;
  final String timeString;
  final String startTime;
  final String endTime;
  final String location;
  final String venueDetails;
  final String category; // School Events, Parent Meetings, Holidays, Celebrations, Educational Programs
  final String illustrationEmoji;
  final String? imageUrl;
  final bool requiresRsvp;
  final String? parentRsvpStatus; // Going, Not Going, Maybe, or null
  final String reminderPreference; // None, 2 hours before, 1 day before, 2 days before
  final String organizer;
  final List<String> schedule;
  final String materialsRequired;
  final String parentInstructions;

  const PreschoolEvent({
    required this.id,
    this.nurseryId = 'nursery_smartnest_01',
    required this.title,
    required this.description,
    required this.dateTime,
    this.endDateTime,
    required this.timeString,
    this.startTime = '09:00 AM',
    this.endTime = '11:30 AM',
    required this.location,
    this.venueDetails = 'SmartNest Main Campus',
    required this.category,
    this.illustrationEmoji = '🎉',
    this.imageUrl,
    this.requiresRsvp = false,
    this.parentRsvpStatus,
    this.reminderPreference = '1 day before',
    this.organizer = 'SmartNest Preschool Faculty',
    this.schedule = const [],
    this.materialsRequired = 'No special materials needed.',
    this.parentInstructions = 'All families are warmly welcome to participate.',
  });

  PreschoolEvent copyWith({
    String? id,
    String? nurseryId,
    String? title,
    String? description,
    DateTime? dateTime,
    DateTime? endDateTime,
    String? timeString,
    String? startTime,
    String? endTime,
    String? location,
    String? venueDetails,
    String? category,
    String? illustrationEmoji,
    String? imageUrl,
    bool? requiresRsvp,
    String? parentRsvpStatus,
    String? reminderPreference,
    String? organizer,
    List<String>? schedule,
    String? materialsRequired,
    String? parentInstructions,
  }) {
    return PreschoolEvent(
      id: id ?? this.id,
      nurseryId: nurseryId ?? this.nurseryId,
      title: title ?? this.title,
      description: description ?? this.description,
      dateTime: dateTime ?? this.dateTime,
      endDateTime: endDateTime ?? this.endDateTime,
      timeString: timeString ?? this.timeString,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      location: location ?? this.location,
      venueDetails: venueDetails ?? this.venueDetails,
      category: category ?? this.category,
      illustrationEmoji: illustrationEmoji ?? this.illustrationEmoji,
      imageUrl: imageUrl ?? this.imageUrl,
      requiresRsvp: requiresRsvp ?? this.requiresRsvp,
      parentRsvpStatus: parentRsvpStatus ?? this.parentRsvpStatus,
      reminderPreference: reminderPreference ?? this.reminderPreference,
      organizer: organizer ?? this.organizer,
      schedule: schedule ?? this.schedule,
      materialsRequired: materialsRequired ?? this.materialsRequired,
      parentInstructions: parentInstructions ?? this.parentInstructions,
    );
  }
}

class NurseryAnnouncement {
  final String id;
  final String title;
  final String summary;
  final String fullContent;
  final DateTime date;
  final String category; // Uniform Reminder, Holiday Notice, Special Activity, Parent Orientation
  final bool isUrgent;
  final String iconEmoji;
  final String author;

  const NurseryAnnouncement({
    required this.id,
    required this.title,
    required this.summary,
    required this.fullContent,
    required this.date,
    required this.category,
    this.isUrgent = false,
    this.iconEmoji = '📢',
    this.author = 'SmartNest Administration',
  });
}
