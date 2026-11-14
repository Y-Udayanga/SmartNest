// SPDX-License-Identifier: MIT

import 'package:flutter/material.dart';

import '../../data/models/emergency_alert_model.dart';

/// A prominent banner or badge for emergency incident screens and cards
/// clearly labeling simulated/drill events and explicitly indicating
/// that external emergency services/dispatch channels have not been invoked.
class SimulatedAlertBanner extends StatelessWidget {
  const SimulatedAlertBanner({super.key, required this.alert});

  final EmergencyAlertModel alert;

  @override
  Widget build(BuildContext context) {
    if (!alert.isSimulated) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber.shade600, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: Colors.amber.shade900,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SIMULATED INCIDENT / DRILL',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    letterSpacing: 0.5,
                    color: Colors.amber.shade900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'This is a development/simulation safety record. No external emergency services or automated guardian dispatches have been broadcast.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.brown.shade800,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
