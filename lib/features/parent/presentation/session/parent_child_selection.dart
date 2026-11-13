import 'package:flutter/material.dart';

import '../../../../data/models/child_model.dart';
import '../../data/parent_module_environment.dart';
import '../../data/repositories/parent_child_repository.dart';
import '../widgets/child_switcher_sheet.dart';
import 'parent_child_scope.dart';

/// Resolves the selected child for parent screens.
///
/// Live mode uses the scoped repository. Screens opened without that scope,
/// including existing widget tests, keep reading [MockParentRepository].
class ParentChildSelection {
  const ParentChildSelection._();

  static const ChildModel _unavailableChild = ChildModel(
    id: '',
    name: 'Child',
    age: 0,
    birthDate: '',
    className: '',
    teacherName: '',
    nurseryName: '',
    avatarEmoji: '👶',
    bloodGroup: '',
    allergies: [],
    emergencyContact: '',
    parentName: '',
    enrollmentDate: '',
    interests: [],
    favoriteActivities: [],
  );

  static ParentChildRepository? repositoryOf(BuildContext context) {
    return ParentChildScope.maybeOf(context) ??
        ParentChildSessionBinding.attached;
  }

  static ParentChildRepository? peek(BuildContext context) {
    return ParentChildScope.readOf(context) ??
        ParentChildSessionBinding.attached;
  }

  static bool isDemoCatalogChild(String childId) {
    final demo = ParentModuleEnvironment.instance.demoCatalog;
    if (demo == null) return false;
    return demo.children.any((child) => child.id == childId);
  }

  static ChildModel childOf(BuildContext context) {
    return _selectedChild(repositoryOf(context));
  }

  static List<ChildModel> childrenOf(BuildContext context) {
    return _children(repositoryOf(context));
  }

  static ChildModel _selectedChild(ParentChildRepository? repository) {
    final selected = repository?.selectedChild;
    if (repository != null && repository.state.isReady && selected != null) {
      return selected;
    }
    return ParentModuleEnvironment.instance.demoCatalog?.currentChild ??
        _unavailableChild;
  }

  static List<ChildModel> _children(ParentChildRepository? repository) {
    if (repository != null && repository.state.isReady) {
      return repository.authorizedChildren;
    }
    return ParentModuleEnvironment.instance.demoCatalog?.children ?? const [];
  }

  static bool select(BuildContext context, String studentId) {
    final repository = peek(context);
    if (repository != null) return repository.selectChild(studentId);
    final mock = ParentModuleEnvironment.instance.demoCatalog;
    if (mock == null) return false;
    final allowed = mock.children.any((child) => child.id == studentId);
    if (!allowed) return false;
    mock.selectChild(studentId);
    return true;
  }

  static void openSwitcher(
    BuildContext context, {
    required VoidCallback onChanged,
  }) {
    final repository = peek(context);
    final selected = _selectedChild(repository);
    ChildSwitcherSheet.show(
      context,
      selectedChildId: selected.id,
      children: _children(repository),
      onSelect: (studentId) {
        select(context, studentId);
        onChanged();
      },
    );
  }
}
