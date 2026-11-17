import 'package:flutter/material.dart';

import '../../../../core/widgets/dashboard_states.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Shown when live mode has no Firestore controller and demo data is hidden.
class ParentLiveDisconnected extends StatelessWidget {
  const ParentLiveDisconnected({
    super.key,
    required this.gateKey,
    required this.title,
  });

  final String gateKey;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      body: AppEmptyState(
        key: Key(gateKey),
        title: title,
        message: 'Sign in to read this child’s nursery records. Demo data is not shown in live mode.',
        icon: Icons.cloud_off_rounded,
      ),
    );
  }
}
