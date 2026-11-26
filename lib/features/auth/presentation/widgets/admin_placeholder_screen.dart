import 'package:flutter/material.dart';

import '../../../admin/presentation/screens/admin_main_scaffold.dart';
import '../../services/auth_session_controller.dart';

/// Compatibility entry point for older admin routes and active sessions.
/// Every administrator entry opens the complete nursery dashboard.
class AdminPlaceholderScreen extends StatefulWidget {
  const AdminPlaceholderScreen({super.key});

  @override
  State<AdminPlaceholderScreen> createState() => _AdminPlaceholderScreenState();
}

class _AdminPlaceholderScreenState extends State<AdminPlaceholderScreen> {
  @override
  void initState() {
    super.initState();
    AuthSessionController.instance.addListener(_onAuthRepoChanged);
  }

  @override
  void dispose() {
    AuthSessionController.instance.removeListener(_onAuthRepoChanged);
    super.dispose();
  }

  void _onAuthRepoChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => const AdminMainScaffold();
}
