import 'package:flutter/material.dart';

/// A consistent reading width and breathing room for parent records.
class ParentPageScrollView extends StatelessWidget {
  const ParentPageScrollView({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    this.physics = const AlwaysScrollableScrollPhysics(),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final ScrollPhysics physics;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: physics,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: Padding(
            padding: padding.add(const EdgeInsets.only(bottom: 88)),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      ),
    );
  }
}
