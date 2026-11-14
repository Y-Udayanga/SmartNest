import '../../../../data/models/child_model.dart';

enum ParentChildLoadKind { loading, ready, empty, permissionDenied, failure }

/// Explicit result of a parent child-directory read.
///
/// Ready results contain only children the signed-in parent is allowed to see.
/// Messages never include another family's student id or name.
class ParentChildLoadState {
  const ParentChildLoadState._({
    required this.kind,
    this.children = const [],
    this.selectedStudentId,
    this.message = '',
  });

  const ParentChildLoadState.loading()
    : this._(
        kind: ParentChildLoadKind.loading,
        message: 'Loading linked children',
      );

  const ParentChildLoadState.empty()
    : this._(
        kind: ParentChildLoadKind.empty,
        message: 'No children are linked to this parent account yet.',
      );

  const ParentChildLoadState.permissionDenied([String? message])
    : this._(
        kind: ParentChildLoadKind.permissionDenied,
        message: message ?? 'You do not have access to these child records.',
      );

  const ParentChildLoadState.failure(String message)
    : this._(kind: ParentChildLoadKind.failure, message: message);

  factory ParentChildLoadState.ready({
    required List<ChildModel> children,
    required String selectedStudentId,
  }) {
    return ParentChildLoadState._(
      kind: ParentChildLoadKind.ready,
      children: List<ChildModel>.unmodifiable(children),
      selectedStudentId: selectedStudentId,
    );
  }

  final ParentChildLoadKind kind;
  final List<ChildModel> children;
  final String? selectedStudentId;
  final String message;

  bool get isLoading => kind == ParentChildLoadKind.loading;
  bool get isReady => kind == ParentChildLoadKind.ready;
  bool get isEmpty => kind == ParentChildLoadKind.empty;
  bool get isPermissionDenied => kind == ParentChildLoadKind.permissionDenied;
  bool get isFailure => kind == ParentChildLoadKind.failure;

  ChildModel? get selectedChild {
    final id = selectedStudentId;
    if (id == null) return null;
    for (final child in children) {
      if (child.id == id) return child;
    }
    return null;
  }
}

/// Result of reading one student id. Unauthorized ids are denied and carry no profile.
sealed class ParentChildRead {
  const ParentChildRead();
}

final class ParentChildReadAllowed extends ParentChildRead {
  const ParentChildReadAllowed(this.child);

  final ChildModel child;
}

final class ParentChildReadDenied extends ParentChildRead {
  const ParentChildReadDenied([
    this.message = 'You do not have access to this child record.',
  ]);

  final String message;
}
