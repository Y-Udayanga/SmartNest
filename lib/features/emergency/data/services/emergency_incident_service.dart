// SPDX-License-Identifier: MIT

import 'package:smartnest/features/emergency/data/models/emergency_alert_model.dart';
import 'package:smartnest/features/emergency/data/sources/emergency_security_ports.dart';
import 'package:smartnest/features/emergency/domain/emergency_security.dart';

/// Service responsible for executing incident state transitions with
/// strict role enforcement, immutable audit logging, and simulation labeling.
class EmergencyIncidentService implements EmergencyCommandTransport {
  EmergencyIncidentService({required this.store, required this.directory});

  final EmergencyAlertStorePort store;
  final EmergencyDirectoryPort directory;

  @override
  Future<Map<String, dynamic>> sendCommand({
    required String action,
    required Map<String, dynamic> payload,
  }) async {
    throw UnimplementedError('Remote callable transport not configured.');
  }

  /// Creates a new emergency alert draft or initial incident record.
  Future<EmergencyAlertModel> createAlert({
    required VerifiedCaller caller,
    required EmergencyAlertModel alert,
  }) async {
    final staffClassrooms = caller.role == 'teacher'
        ? await directory.getStaffAssignedClassrooms(caller.uid)
        : <String>[];

    // Guarantee that authorUid matches caller, and nurseryId matches caller
    final securedAlert = alert.copyWith(
      nurseryId: caller.nurseryId,
      createdByUserId: caller.uid,
      isSimulated: true,
      dispatchStatus: 'simulated_no_dispatch',
    );

    EmergencySecurityValidator.validateCreateAlert(
      caller: caller,
      alert: securedAlert,
      staffAssignedClassrooms: staffClassrooms,
    );

    await store.saveAlert(securedAlert);
    return securedAlert;
  }

  /// Activates an emergency incident, logging an immutable audit record.
  Future<EmergencyAlertModel> activateAlert({
    required VerifiedCaller caller,
    required String alertId,
    String? note,
  }) async {
    final currentAlert = await store.getAlertById(alertId);
    if (currentAlert == null) {
      throw EmergencyAlertNotFound(alertId);
    }

    final staffClassrooms = caller.role == 'teacher'
        ? await directory.getStaffAssignedClassrooms(caller.uid)
        : <String>[];

    EmergencySecurityValidator.validateActivateAlert(
      caller: caller,
      currentAlert: currentAlert,
      staffAssignedClassrooms: staffClassrooms,
    );

    final now = DateTime.now();
    final newAuditEntry = EmergencyAlertAuditEntry(
      action: 'activated',
      actorUid: caller.uid,
      actorRole: caller.role,
      timestamp: now,
      note: note,
    );

    final updatedAuditTrail = [...currentAlert.auditTrail, newAuditEntry];

    // Enforce audit immutability
    EmergencySecurityValidator.validateAuditImmutability(
      existingTrail: currentAlert.auditTrail,
      newTrail: updatedAuditTrail,
    );

    final activated = currentAlert.copyWith(
      status: EmergencyStatus.active,
      updatedAt: now,
      auditTrail: updatedAuditTrail,
      dispatchStatus: 'simulated_no_dispatch',
    );

    await store.saveAlert(activated);
    return activated;
  }

  /// Resolves an active emergency incident with an immutable audit entry.
  Future<EmergencyAlertModel> resolveAlert({
    required VerifiedCaller caller,
    required String alertId,
    required String resolutionNote,
  }) async {
    final currentAlert = await store.getAlertById(alertId);
    if (currentAlert == null) {
      throw EmergencyAlertNotFound(alertId);
    }

    final staffClassrooms = caller.role == 'teacher'
        ? await directory.getStaffAssignedClassrooms(caller.uid)
        : <String>[];

    EmergencySecurityValidator.validateResolveAlert(
      caller: caller,
      currentAlert: currentAlert,
      staffAssignedClassrooms: staffClassrooms,
    );

    final now = DateTime.now();
    final newAuditEntry = EmergencyAlertAuditEntry(
      action: 'resolved',
      actorUid: caller.uid,
      actorRole: caller.role,
      timestamp: now,
      note: resolutionNote,
    );

    final updatedAuditTrail = [...currentAlert.auditTrail, newAuditEntry];

    EmergencySecurityValidator.validateAuditImmutability(
      existingTrail: currentAlert.auditTrail,
      newTrail: updatedAuditTrail,
    );

    final resolved = currentAlert.copyWith(
      status: EmergencyStatus.resolved,
      resolvedAt: now,
      resolutionNote: resolutionNote,
      updatedAt: now,
      auditTrail: updatedAuditTrail,
    );

    await store.saveAlert(resolved);
    return resolved;
  }

  /// Cancels an emergency incident with an immutable audit record.
  Future<EmergencyAlertModel> cancelAlert({
    required VerifiedCaller caller,
    required String alertId,
    String? reason,
  }) async {
    final currentAlert = await store.getAlertById(alertId);
    if (currentAlert == null) {
      throw EmergencyAlertNotFound(alertId);
    }

    final staffClassrooms = caller.role == 'teacher'
        ? await directory.getStaffAssignedClassrooms(caller.uid)
        : <String>[];

    EmergencySecurityValidator.validateCancelAlert(
      caller: caller,
      currentAlert: currentAlert,
      staffAssignedClassrooms: staffClassrooms,
    );

    final now = DateTime.now();
    final newAuditEntry = EmergencyAlertAuditEntry(
      action: 'cancelled',
      actorUid: caller.uid,
      actorRole: caller.role,
      timestamp: now,
      note: reason,
    );

    final updatedAuditTrail = [...currentAlert.auditTrail, newAuditEntry];

    EmergencySecurityValidator.validateAuditImmutability(
      existingTrail: currentAlert.auditTrail,
      newTrail: updatedAuditTrail,
    );

    final cancelled = currentAlert.copyWith(
      status: EmergencyStatus.cancelled,
      updatedAt: now,
      auditTrail: updatedAuditTrail,
    );

    await store.saveAlert(cancelled);
    return cancelled;
  }
}
