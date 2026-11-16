import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Persistent branding and navigation at the bottom of every dashboard state.
class DashboardFooter extends StatelessWidget {
  const DashboardFooter({super.key, this.navigation});
  final Widget? navigation;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ?navigation,
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'SmartNest • Preschool Management',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    ),
  );
}
