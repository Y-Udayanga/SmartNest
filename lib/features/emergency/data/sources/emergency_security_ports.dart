// SPDX-License-Identifier: MIT

import '../models/emergency_alert_model.dart';

abstract class EmergencyAlertStorePort {
  Future<void> saveAlert(EmergencyAlertModel alert);
  Future<EmergencyAlertModel?> getAlertById(String id);
  Future<List<EmergencyAlertModel>> queryAlerts({
    required String nurseryId,
    String? classroomId,
    EmergencyStatus? status,
  });
  Stream<List<EmergencyAlertModel>> watchAlerts({
    required String nurseryId,
    String? classroomId,
  });
}

abstract class EmergencyCommandTransport {
  Future<Map<String, dynamic>> sendCommand({
    required String action,
    required Map<String, dynamic> payload,
  });
}

