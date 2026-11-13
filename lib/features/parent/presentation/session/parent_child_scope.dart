import 'package:flutter/widgets.dart';

import '../../data/repositories/parent_child_repository.dart';

/// Shares one parent directory with every parent tab under the scaffold.
class ParentChildScope extends InheritedNotifier<ParentChildRepository> {
  const ParentChildScope({
    super.key,
    required ParentChildRepository repository,
    required super.child,
  }) : super(notifier: repository);

  static ParentChildRepository? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<ParentChildScope>()
        ?.notifier;
  }

  /// Reads the scope without registering a rebuild dependency.
  static ParentChildRepository? readOf(BuildContext context) {
    return context.getInheritedWidgetOfExactType<ParentChildScope>()?.notifier;
  }
}

/// Holds the scaffold's repository for routes pushed onto the root navigator,
/// which sit outside [ParentChildScope].
class ParentChildSessionBinding {
  static ParentChildRepository? _attached;

  static ParentChildRepository? get attached => _attached;

  static void attach(ParentChildRepository repository) {
    _attached = repository;
  }

  static void detach(ParentChildRepository repository) {
    if (identical(_attached, repository)) {
      _attached = null;
    }
  }

  static void debugReset() {
    _attached = null;
  }
}
