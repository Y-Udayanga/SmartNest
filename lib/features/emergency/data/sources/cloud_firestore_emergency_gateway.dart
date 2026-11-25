// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smartnest/features/emergency/data/models/emergency_alert_model.dart';
import 'package:smartnest/features/emergency/data/sources/emergency_security_ports.dart';

/// Firestore implementation of [EmergencyAlertStorePort] operating on `emergency_alerts/{id}`.
class CloudFirestoreEmergencyGateway implements EmergencyAlertStorePort {
  CloudFirestoreEmergencyGateway({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('emergency_alerts');

  @override
  Future<void> saveAlert(EmergencyAlertModel alert) async {
    await _collection.doc(alert.id).set(alert.toMap(), SetOptions(merge: true));
  }

  @override
  Future<EmergencyAlertModel?> getAlertById(String id) async {
    final doc = await _collection.doc(id).get();
    if (!doc.exists || doc.data() == null) {
      return null;
    }
    return EmergencyAlertModel.fromMap(doc.data()!, doc.id);
  }

  @override
  Future<List<EmergencyAlertModel>> queryAlerts({
    required String nurseryId,
    String? classroomId,
    EmergencyStatus? status,
  }) async {
    Query<Map<String, dynamic>> query = _collection.where(
      'nurseryId',
      isEqualTo: nurseryId,
    );

    if (classroomId != null && classroomId.isNotEmpty) {
      query = query.where('classroomId', isEqualTo: classroomId);
    }

    if (status != null) {
      query = query.where('status', isEqualTo: status.name);
    }

    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => EmergencyAlertModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  @override
  Stream<List<EmergencyAlertModel>> watchAlerts({
    required String nurseryId,
    String? classroomId,
  }) {
    Query<Map<String, dynamic>> query = _collection.where(
      'nurseryId',
      isEqualTo: nurseryId,
    );

    if (classroomId != null && classroomId.isNotEmpty) {
      query = query.where('classroomId', isEqualTo: classroomId);
    }

    return query.snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => EmergencyAlertModel.fromMap(doc.data(), doc.id))
          .toList(),
    );
  }
}
