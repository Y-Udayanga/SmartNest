import 'package:flutter/widgets.dart';

import '../../data/repositories/parent_child_repository.dart';
import 'parent_child_scope.dart';

/// Rebuilds a parent screen when the shared selected child changes.
///
/// Tabs under [ParentChildScope] rebuild through the inherited notifier.
/// Pushed routes listen to [ParentChildSessionBinding] directly.
mixin ParentChildViewSync<T extends StatefulWidget> on State<T> {
  ParentChildRepository? _childRepository;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next =
        ParentChildScope.maybeOf(context) ?? ParentChildSessionBinding.attached;
    if (identical(next, _childRepository)) return;
    _childRepository?.removeListener(_onSelectedChildChanged);
    _childRepository = next;
    _childRepository?.addListener(_onSelectedChildChanged);
  }

  void _onSelectedChildChanged() => onParentChildChanged();

  /// Called when the shared selected child changes.
  ///
  /// Screens that listen to scoped data should rebind here, then call super
  /// so the view rebuilds.
  void onParentChildChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _childRepository?.removeListener(_onSelectedChildChanged);
    super.dispose();
  }
}
