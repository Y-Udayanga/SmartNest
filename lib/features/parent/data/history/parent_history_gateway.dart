import '../../../../data/models/activity_model.dart';
import '../../../../data/models/attendance_model.dart';
import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';

/// Read-only history queries. There is no method that marks attendance.
abstract class ParentHistoryGateway {
  Stream<DirectoryRead<List<AttendanceRecord>>> watchAttendance({
    required ParentDashboardSubject subject,
    required String startDay,
    required String endDay,
  });

  Stream<DirectoryRead<List<ActivityModel>>> watchDailyActivities({
    required ParentDashboardSubject subject,
    required String startDay,
    required String endDay,
  });
}
