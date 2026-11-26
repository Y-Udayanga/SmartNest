import '../../../../data/mock/mock_parent_data.dart';
import '../../../../data/models/child_model.dart';
import '../models/parent_child_load_state.dart';
import '../models/parent_dashboard_subject.dart';
import 'parent_child_repository.dart';

/// Local demo and widget-test catalog.
///
/// This is not a live data source. It only exposes the children already stored
/// on [MockParentRepository] and refuses ids outside that list. Signed-in
/// Firebase sessions use [FirebaseParentRepository] instead.
class DemoParentChildRepository extends ParentChildRepository {
  DemoParentChildRepository({MockParentRepository? source})
    : _source = source ?? MockParentRepository.instance;

  final MockParentRepository _source;

  @override
  ParentChildLoadState get state {
    final children = authorizedChildren;
    if (children.isEmpty) return const ParentChildLoadState.empty();
    return ParentChildLoadState.ready(
      children: children,
      selectedStudentId: selectedChild?.id ?? children.first.id,
    );
  }

  @override
  List<ChildModel> get authorizedChildren =>
      List<ChildModel>.unmodifiable(_source.children);

  @override
  String? get selectedStudentId => selectedChild?.id;

  @override
  ParentDashboardSubject? get dashboardSubject => null;

  @override
  Map<String, dynamic>? get selectedStudentProfile => null;

  @override
  ChildModel? get selectedChild {
    if (_source.children.isEmpty) return null;
    return _source.currentChild;
  }

  @override
  Future<ParentChildLoadState> loadAuthorizedChildren() async {
    notifyListeners();
    return state;
  }

  @override
  Future<ParentChildRead> readAuthorizedChild(String studentId) async {
    final id = studentId.trim();
    for (final child in _source.children) {
      if (child.id == id) return ParentChildReadAllowed(child);
    }
    return const ParentChildReadDenied();
  }

  @override
  bool selectChild(String studentId) {
    final id = studentId.trim();
    final allowed = _source.children.any((child) => child.id == id);
    if (!allowed) return false;
    if (_source.selectedChildId == id) return true;
    _source.selectChild(id);
    notifyListeners();
    return true;
  }
}
