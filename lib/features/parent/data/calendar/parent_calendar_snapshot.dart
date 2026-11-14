import '../../../../data/models/event_model.dart';

enum ParentCalendarPhase { loading, ready, permissionDenied, failure }

/// Published events and announcements for one Colombo month.
///
/// RSVP state is overlaid. The event document itself is not edited here.
class ParentCalendarSnapshot {
  const ParentCalendarSnapshot({
    required this.phase,
    this.message = '',
    this.events = const [],
    this.announcements = const [],
    this.hasMoreEvents = false,
  });

  const ParentCalendarSnapshot.loading()
    : this(phase: ParentCalendarPhase.loading);

  const ParentCalendarSnapshot.permissionDenied([
    String message = 'Events are not available for the signed-in parent.',
  ]) : this(phase: ParentCalendarPhase.permissionDenied, message: message);

  const ParentCalendarSnapshot.failure([
    String message = 'Events could not be loaded.',
  ]) : this(phase: ParentCalendarPhase.failure, message: message);

  final ParentCalendarPhase phase;
  final String message;
  final List<PreschoolEvent> events;
  final List<NurseryAnnouncement> announcements;
  final bool hasMoreEvents;

  bool get isLoading => phase == ParentCalendarPhase.loading;
  bool get isReady => phase == ParentCalendarPhase.ready;
  bool get isPermissionDenied => phase == ParentCalendarPhase.permissionDenied;
  bool get isFailure => phase == ParentCalendarPhase.failure;
}
