import 'package:flutter/material.dart';

import '../../../admin/presentation/screens/admin_main_scaffold.dart';

/// Admin destination screen for role navigation and backward compatibility with auth tests.
/// Hosts the full SmartNest Nursery Administration Module.
class AdminPlaceholderScreen extends StatelessWidget {
  const AdminPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AdminMainScaffold();
  }
}
