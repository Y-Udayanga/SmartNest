// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:smartnest/features/communication/data/sources/conversation_security_ports.dart'
    show CallerSessionSource;
import 'package:smartnest/features/emergency/data/models/emergency_alert_model.dart';
import 'package:smartnest/features/emergency/data/services/emergency_incident_service.dart';
import 'package:smartnest/features/emergency/data/sources/emergency_security_ports.dart';
import 'package:smartnest/features/emergency/domain/emergency_security.dart';

/// Scoped live repository for controlled nursery incident records with unambiguous safety states.
class FirestoreEmergencyRepository {
  FirestoreEmergencyRepository({
    required this.session,
    required this.store,
    required this.directory,
    EmergencyIncidentService? incidentService,
  }) : _incidentService =
           incidentService ??
           EmergencyIncidentService(store: store, directory: directory);

  final CallerSessionSource session;
  final EmergencyAlertStorePort store;
  final EmergencyDirectoryPort directory;
  final EmergencyIncidentService _incidentService;

  Future<VerifiedCaller> _requireCaller() async {
    final caller = await session.currentCaller();
    if (caller == null) {
      throw const SafetyAccessDenied(
        'unauthenticated',
        'A verified authentication session is required.',
      );
    }
    return caller;
  }

  /// Creates a draft or new incident record.
  Future<EmergencyAlertModel> createAlert(EmergencyAlertModel alert) async {
    final caller = await _requireCaller();
    return _incidentService.createAlert(caller: caller, alert: alert);
  }

  /// Activates an incident, transitioning status to active and appending an audit record.
  Future<EmergencyAlertModel> activateAlert(
    String alertId, {
    String? note,
  }) async {
    final caller = await _requireCaller();
    return _incidentService.activateAlert(
      caller: caller,
      alertId: alertId,
      note: note,
    );
  }

  /// Resolves an incident, transitioning status to resolved and appending an audit record.
  Future<EmergencyAlertModel> resolveAlert(
    String alertId, {
    required String resolutionNote,
  }) async {
    final caller = await _requireCaller();
    return _incidentService.resolveAlert(
      caller: caller,
      alertId: alertId,
      resolutionNote: resolutionNote,
    );
  }

  /// Cancels an incident, transitioning status to cancelled and appending an audit record.
  Future<EmergencyAlertModel> cancelAlert(
    String alertId, {
    String? reason,
  }) async {
    final caller = await _requireCaller();
    return _incidentService.cancelAlert(
      caller: caller,
      alertId: alertId,
      reason: reason,
    );
  }

  /// Retrieves an alert by ID, enforcing role- and classroom-based visibility.
  Future<EmergencyAlertModel?> getAlert(String id) async {
    final caller = await _requireCaller();
    final alert = await store.getAlertById(id);
    if (alert == null) return null;

    final callerClassrooms = await _resolveCallerClassrooms(caller);
    if (!EmergencySecurityValidator.isAlertVisible(
      caller: caller,
      alert: alert,
      callerClassrooms: callerClassrooms,
    )) {
      throw const SafetyAccessDenied(
        'permission-denied',
        'You do not have permission to view this emergency alert.',
      );
    }
    return alert;
  }

  /// Lists all emergency alerts visible to the caller within their nursery.
  Future<List<EmergencyAlertModel>> getVisibleAlerts() async {
    final caller = await _requireCaller();
    final alerts = await store.queryAlerts(nurseryId: caller.nurseryId);
    return _filterScoped(caller, alerts);
  }

  /// Real-time stream of emergency alerts visible to the caller.
  Stream<List<EmergencyAlertModel>> watchVisibleAlerts() async* {
    final caller = await _requireCaller();
    yield* store
        .watchAlerts(nurseryId: caller.nurseryId)
        .asyncMap((list) => _filterScoped(caller, list));
  }

  Future<List<String>> _resolveCallerClassrooms(VerifiedCaller caller) async {
    if (caller.role == 'teacher') {
      return directory.getStaffAssignedClassrooms(caller.uid);
    } else if (caller.role == 'parent') {
      return directory.getParentLinkedStudentClassrooms(caller.uid);
    }
    return const [];
  }

  Future<List<EmergencyAlertModel>> _filterScoped(
    VerifiedCaller caller,
    List<EmergencyAlertModel> alerts,
  ) async {
    final classrooms = await _resolveCallerClassrooms(caller);
    return alerts
        .where(
          (a) => EmergencySecurityValidator.isAlertVisible(
            caller: caller,
            alert: a,
            callerClassrooms: classrooms,
          ),
        )
        .toList();
  }
}
