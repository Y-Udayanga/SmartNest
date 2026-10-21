class PreschoolEvent {
  final String id;
  final String title;
  final String description;
  final DateTime dateTime;
  final String timeString;
  final String location;
  final String category; // Celebration, Nature Day, Parent Meeting, Sports & Movement
  final bool requiresRsvp;
  final String? parentRsvpStatus; // Attending, Not Attending, Pending

  const PreschoolEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.dateTime,
    required this.timeString,
    required this.location,
    required this.category,
    this.requiresRsvp = false,
    this.parentRsvpStatus,
  });
}
