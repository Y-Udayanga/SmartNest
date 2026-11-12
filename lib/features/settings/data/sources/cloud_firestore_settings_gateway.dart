// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smartnest/features/about/data/models/support_request_model.dart';
import 'package:smartnest/features/settings/data/models/settings_model.dart';
import 'package:smartnest/features/settings/data/sources/settings_security_ports.dart';

/// Firestore implementation for user settings (`users/{uid}/settings/main`)
/// and nursery support tickets (`support_requests/{id}`).
class CloudFirestoreSettingsGateway
    implements SettingsStorePort, SupportStorePort {
  CloudFirestoreSettingsGateway({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _settingsDoc(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .collection('settings')
      .doc('main');

  CollectionReference<Map<String, dynamic>> get _supportCollection =>
      _firestore.collection('support_requests');

  // ---------- SETTINGS STORE PORT ----------

  @override
  Future<SettingsModel?> getSettings(String uid) async {
    final doc = await _settingsDoc(uid).get();
    if (!doc.exists || doc.data() == null) {
      return null;
    }
    return SettingsModel.fromMap(doc.data()!, uid);
  }

  @override
  Future<void> saveSettings(SettingsModel settings) async {
    await _settingsDoc(settings.userId)
        .set(settings.toMap(), SetOptions(merge: true));
  }

  @override
  Stream<SettingsModel?> watchSettings(String uid) {
    return _settingsDoc(uid).snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        return null;
      }
      return SettingsModel.fromMap(snapshot.data()!, uid);
    });
  }

  // ---------- SUPPORT STORE PORT ----------

  @override
  Future<void> saveSupportRequest(SupportRequestModel request) async {
    await _supportCollection
        .doc(request.id)
        .set(request.toMap(), SetOptions(merge: true));
  }

  @override
  Future<SupportRequestModel?> getSupportRequest(String id) async {
    final doc = await _supportCollection.doc(id).get();
    if (!doc.exists || doc.data() == null) {
      return null;
    }
    return SupportRequestModel.fromMap(doc.data()!, doc.id);
  }

  @override
  Future<List<SupportRequestModel>> listSupportRequests({
    required String nurseryId,
    String? ownerUid,
    SupportStatus? status,
  }) async {
    Query<Map<String, dynamic>> query = _supportCollection.where(
      'nurseryId',
      isEqualTo: nurseryId,
    );

    if (ownerUid != null && ownerUid.isNotEmpty) {
      query = query.where('ownerUid', isEqualTo: ownerUid);
    }

    if (status != null) {
      query = query.where('status', isEqualTo: status.name);
    }

    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => SupportRequestModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  @override
  Stream<List<SupportRequestModel>> watchSupportRequests({
    required String nurseryId,
    String? ownerUid,
  }) {
    Query<Map<String, dynamic>> query = _supportCollection.where(
      'nurseryId',
      isEqualTo: nurseryId,
    );

    if (ownerUid != null && ownerUid.isNotEmpty) {
      query = query.where('ownerUid', isEqualTo: ownerUid);
    }

    return query.snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => SupportRequestModel.fromMap(doc.data(), doc.id))
          .toList(),
    );
  }
}
