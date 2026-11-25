import '../../../../data/models/event_model.dart';
import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import 'parent_calendar_codec.dart';

/// Reads published events and announcements, and writes only this parent's RSVP.
abstract class ParentCalendarGateway {
  Stream<DirectoryRead<List<PreschoolEvent>>> watchEvents({
    required ParentDashboardSubject subject,
    required ParentCalendarRange range,
    DateTime? startAfterUtc,
  });

  Stream<DirectoryRead<List<NurseryAnnouncement>>> watchAnnouncements({
    required ParentDashboardSubject subject,
  });

  Stream<DirectoryRead<List<ParentEventRsvp>>> watchRsvps({
    required String uid,
    required ParentDashboardSubject subject,
  });

  /// Creates or replaces `events/{eventId}/rsvps/{uid}` without editing the event.
  Future<DirectoryRead<ParentEventRsvp>> submitRsvp({
    required String uid,
    required ParentDashboardSubject subject,
    required String eventId,
    required String status,
  });
}
