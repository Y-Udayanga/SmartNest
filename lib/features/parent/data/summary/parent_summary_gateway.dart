import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import 'parent_summary_codec.dart';

/// Reads published development records. Parents cannot write them.
abstract class ParentSummaryGateway {
  Stream<DirectoryRead<List<ParentPublishedNote>>> watchObservations({
    required ParentDashboardSubject subject,
  });

  Stream<DirectoryRead<List<ParentPublishedNote>>> watchPassports({
    required ParentDashboardSubject subject,
  });

  Stream<DirectoryRead<List<ParentPublishedReport>>> watchReports({
    required ParentDashboardSubject subject,
  });
}
