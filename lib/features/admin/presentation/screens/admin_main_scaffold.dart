import 'package:flutter/material.dart';

import '../../../auth/presentation/widgets/admin_placeholder_screen.dart';

/// Main scaffold for the Administrator Dashboard.
/// Hosts the nursery administration overview and delegates to the unified [AdminAppBar].
class AdminMainScaffold extends StatelessWidget {
  const AdminMainScaffold({super.key});

  @override
  Widget build(BuildContext context) {
    return const AdminPlaceholderScreen();
  }
}

