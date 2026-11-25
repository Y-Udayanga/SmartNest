import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import 'parent_home_activity_codec.dart';

/// Reads published suggestions and writes only this parent's progress.
abstract class ParentHomeActivityGateway {
  Stream<DirectoryRead<List<ParentHomeSuggestion>>> watchSuggestions({
    required ParentDashboardSubject subject,
  });

  Stream<DirectoryRead<List<ParentActivityProgress>>> watchProgress({
    required String uid,
    required ParentDashboardSubject subject,
  });

  /// Flips one progress field in a single write. Does not change the suggestion.
  Future<DirectoryRead<ParentActivityProgress>> toggle({
    required String uid,
    required ParentDashboardSubject subject,
    required String activityId,
    required ParentActivityToggle field,
  });
}
