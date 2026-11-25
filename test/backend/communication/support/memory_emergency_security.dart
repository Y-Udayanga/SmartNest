// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:smartnest/features/emergency/data/models/emergency_alert_model.dart';
import 'package:smartnest/features/emergency/data/sources/emergency_security_ports.dart';
import 'package:smartnest/features/emergency/domain/emergency_security.dart';

class MemoryEmergencyAlertStore implements EmergencyAlertStorePort {
  final Map<String, EmergencyAlertModel> _store = {};
  final StreamController<List<EmergencyAlertModel>> _controller =
      StreamController<List<EmergencyAlertModel>>.broadcast();

  @override
  Future<void> saveAlert(EmergencyAlertModel alert) async {
    _store[alert.id] = alert;
    _emit();
  }

  @override
  Future<EmergencyAlertModel?> getAlertById(String id) async {
    return _store[id];
  }

  @override
  Future<List<EmergencyAlertModel>> queryAlerts({
    required String nurseryId,
    String? classroomId,
    EmergencyStatus? status,
  }) async {
    return _store.values.where((a) {
      if (a.nurseryId != nurseryId) return false;
      if (classroomId != null &&
          classroomId.isNotEmpty &&
          a.classroomId != classroomId) {
        return false;
      }
      if (status != null && a.status != status) return false;
      return true;
    }).toList();
  }

  @override
  Stream<List<EmergencyAlertModel>> watchAlerts({
    required String nurseryId,
    String? classroomId,
  }) {
    late StreamController<List<EmergencyAlertModel>> scopedController;
    scopedController = StreamController<List<EmergencyAlertModel>>.broadcast(
      onListen: () async {
        final initial = await queryAlerts(
          nurseryId: nurseryId,
          classroomId: classroomId,
        );
        if (!scopedController.isClosed) {
          scopedController.add(initial);
        }
      },
    );

    _controller.stream.listen((_) async {
      if (!scopedController.isClosed) {
        final updated = await queryAlerts(
          nurseryId: nurseryId,
          classroomId: classroomId,
        );
        scopedController.add(updated);
      }
    });

    return scopedController.stream;
  }

  void _emit() {
    _controller.add(List.unmodifiable(_store.values));
  }
}

class MemoryEmergencyDirectory implements EmergencyDirectoryPort {
  final Map<String, List<String>> staffClassrooms = {};
  final Map<String, List<String>> parentClassrooms = {};

  @override
  Future<List<String>> getStaffAssignedClassrooms(String staffAuthUid) async {
    return staffClassrooms[staffAuthUid] ?? [];
  }

  @override
  Future<List<String>> getParentLinkedStudentClassrooms(
    String parentUid,
  ) async {
    return parentClassrooms[parentUid] ?? [];
  }
}
