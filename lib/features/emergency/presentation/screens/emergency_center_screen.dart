// SPDX-License-Identifier: MIT

import 'package:flutter/material.dart';

import '../../data/models/emergency_alert_model.dart';
import '../../data/repositories/firestore_emergency_repository.dart';
import '../../data/repositories/mock_emergency_alert_repository.dart';
import '../widgets/simulated_alert_banner.dart';
import '../../../auth/data/models/user_profile_model.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/data/repositories/mock_auth_repository.dart';

import '../../../../core/localization/app_strings.dart';
/// Emergency Center Screen managing incidents and drills with verified safety states.
class EmergencyCenterScreen extends StatefulWidget {
  final FirestoreEmergencyRepository? liveRepository;
  final UserRole? forcedRole;

  const EmergencyCenterScreen({
    super.key,
    this.liveRepository,
    this.forcedRole,
  });

  @override
  State<EmergencyCenterScreen> createState() => _EmergencyCenterScreenState();
}

class _EmergencyCenterScreenState extends State<EmergencyCenterScreen> {
  UserProfileModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  List<EmergencyAlertModel> _liveAlerts = [];

  @override
  void initState() {
    super.initState();
    _currentUser = MockAuthRepository.instance.currentUser;
    if (widget.liveRepository != null) {
      _loadLiveAlerts();
    } else if (_currentUser != null) {
      MockEmergencyAlertRepository.instance.seed(_currentUser!);
    }
  }

  UserRole get _effectiveRole =>
      widget.forcedRole ?? _currentUser?.role ?? UserRole.parent;

  Future<void> _loadLiveAlerts() async {
    if (widget.liveRepository == null) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await widget.liveRepository!.getVisibleAlerts();
      if (mounted) {
        setState(() {
          _liveAlerts = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Emergency & Drills'),
        leading: const BackButton(),
        actions: [
          if (widget.liveRepository != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadLiveAlerts,
            ),
        ],
      ),
      body: Column(
        children: [
          _buildCriticalDisclaimer(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildCriticalDisclaimer() {
    return Container(
      width: double.infinity,
      color: Colors.red.shade50,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Icon(
            Icons.health_and_safety_outlined,
            color: Colors.red.shade900,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'No 911 Dispatch: In-app incident records do NOT dial external emergency responders. Immediate threats require contacting emergency services directly.',
              style: TextStyle(
                fontSize: 11,
                color: Colors.red.shade900,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (widget.liveRepository != null) {
      if (_isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (_errorMessage != null) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 40, color: Colors.red),
                const SizedBox(height: 12),
                Text(
                  'Error: $_errorMessage',
                  style: const TextStyle(color: Colors.red),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _loadLiveAlerts,
                  child: Text('Retry'.tr()),
                ),
              ],
            ),
          ),
        );
      }
      if (_liveAlerts.isEmpty) {
        return const Center(
          child: Text('No active emergency incidents or drills.'),
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _liveAlerts.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final alert = _liveAlerts[index];
          return Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SimulatedAlertBanner(alert: alert),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Chip(
                        label: Text(
                          alert.status.name.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        backgroundColor: alert.status == EmergencyStatus.active
                            ? Colors.red.shade100
                            : Colors.grey.shade200,
                      ),
                      Text(
                        'Severity: ${alert.severity.name}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: alert.severity == EmergencySeverity.critical
                              ? Colors.red
                              : Colors.orange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    alert.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    alert.description,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
                  ),
                  if ((_effectiveRole == UserRole.admin ||
                          _effectiveRole == UserRole.teacher) &&
                      alert.status == EmergencyStatus.active) ...[
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () async {
                        await widget.liveRepository!.resolveAlert(
                          alert.id,
                          resolutionNote: 'Incident resolved safely on site',
                        );
                        _loadLiveAlerts();
                      },
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Resolve Incident'),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    }

    final repo = MockEmergencyAlertRepository.instance;
    final alerts = _currentUser != null
        ? repo.getVisibleForUser(_currentUser!)
        : repo.getAll();

    if (alerts.isEmpty) {
      return const Center(
        child: Text('No active emergency incidents or drills.'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: alerts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final alert = alerts[index];
        return Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SimulatedAlertBanner(alert: alert),
                Text(
                  alert.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(alert.description),
              ],
            ),
          ),
        );
      },
    );
  }
}
