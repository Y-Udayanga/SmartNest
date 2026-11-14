import 'package:flutter/foundation.dart';

import '../../../../data/models/child_model.dart';
import '../models/parent_child_load_state.dart';
import '../models/parent_dashboard_subject.dart';

/// Child-scoped parent directory.
///
/// Implementations are constructed by the caller. The live repository is not a
/// process-wide singleton, so tests can inject a gateway and an auth session.
abstract class ParentChildRepository extends ChangeNotifier {
  ParentChildLoadState get state;

  List<ChildModel> get authorizedChildren;

  String? get selectedStudentId;

  ChildModel? get selectedChild;

  /// Nursery and classroom for [selectedChild]. Demo mode has no live scope.
  ParentDashboardSubject? get dashboardSubject;

  /// Profile of the selected authorized student. Demo mode has no live profile.
  Map<String, dynamic>? get selectedStudentProfile;

  Future<ParentChildLoadState> loadAuthorizedChildren();

  /// Reads one student only when the server link list contains that id.
  Future<ParentChildRead> readAuthorizedChild(String studentId);

  /// Selects a child that is already in [authorizedChildren]. Returns false
  /// when the id belongs to another family or has not been loaded.
  bool selectChild(String studentId);
}
