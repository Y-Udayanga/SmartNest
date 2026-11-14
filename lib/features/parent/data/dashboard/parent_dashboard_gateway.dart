import '../../../../data/models/activity_model.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../../data/models/event_model.dart';
import '../models/parent_dashboard_snapshot.dart';
import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';

/// Scoped dashboard reads. Implementations must not list a collection without
/// a nursery, child, classroom, or audience constraint.
abstract class ParentDashboardGateway {
  Stream<DirectoryRead<AttendanceRecord?>> watchTodayAttendance({
    required ParentDashboardSubject subject,
    required String dayKey,
  });

  Stream<DirectoryRead<List<ActivityModel>>> watchPublishedActivities({
    required ParentDashboardSubject subject,
    required String dayKey,
  });

  Stream<DirectoryRead<List<ParentAnnouncement>>> watchPublishedAnnouncements({
    required ParentDashboardSubject subject,
  });

  Stream<DirectoryRead<List<PreschoolEvent>>> watchUpcomingEvents({
    required ParentDashboardSubject subject,
    required DateTime startOfToday,
  });
}
