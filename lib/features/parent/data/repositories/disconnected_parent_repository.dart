import '../../../../data/models/child_model.dart';
import '../models/parent_child_load_state.dart';
import '../models/parent_dashboard_subject.dart';
import 'parent_child_repository.dart';

/// Live mode when Firebase cannot be reached.
///
/// This is not the demo catalog. Callers see a permission failure and no
/// children.
class DisconnectedParentRepository extends ParentChildRepository {
  static const String message =
      'Sign in with Firebase before parent records can be read.';

  @override
  ParentChildLoadState get state =>
      const ParentChildLoadState.permissionDenied(message);

  @override
  List<ChildModel> get authorizedChildren => const [];

  @override
  String? get selectedStudentId => null;

  @override
  ChildModel? get selectedChild => null;

  @override
  ParentDashboardSubject? get dashboardSubject => null;

  @override
  Map<String, dynamic>? get selectedStudentProfile => null;

  @override
  Future<ParentChildLoadState> loadAuthorizedChildren() async => state;

  @override
  Future<ParentChildRead> readAuthorizedChild(String studentId) async {
    return const ParentChildReadDenied(message);
  }

  @override
  bool selectChild(String studentId) => false;
}
