// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smartnest/features/pickup/data/models/pickup_models.dart';
import 'package:smartnest/features/pickup/data/sources/pickup_security_ports.dart';

/// Firestore implementation of [PickupStorePort] operating on
/// `pickup_authorizations/{id}` and `pickup_requests/{id}`.
class CloudFirestorePickupGateway implements PickupStorePort {
  CloudFirestorePickupGateway({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _authorizations =>
      _firestore.collection('pickup_authorizations');

  CollectionReference<Map<String, dynamic>> get _requests =>
      _firestore.collection('pickup_requests');

  @override
  Future<void> saveContact(PickupContactModel contact) async {
    await _authorizations
        .doc(contact.id)
        .set(contact.toMap(), SetOptions(merge: true));
  }

  @override
  Future<PickupContactModel?> getContactById(String id) async {
    final doc = await _authorizations.doc(id).get();
    if (!doc.exists || doc.data() == null) {
      return null;
    }
    return PickupContactModel.fromMap(doc.data()!, doc.id);
  }

  @override
  Future<List<PickupContactModel>> queryContacts({
    required String nurseryId,
    String? studentId,
    AuthorizationStatus? status,
  }) async {
    Query<Map<String, dynamic>> query = _authorizations.where(
      'nurseryId',
      isEqualTo: nurseryId,
    );

    if (studentId != null && studentId.isNotEmpty) {
      query = query.where('studentId', isEqualTo: studentId);
    }

    if (status != null) {
      query = query.where('status', isEqualTo: status.name);
    }

    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => PickupContactModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  @override
  Stream<List<PickupContactModel>> watchContacts({
    required String nurseryId,
    String? studentId,
  }) {
    Query<Map<String, dynamic>> query = _authorizations.where(
      'nurseryId',
      isEqualTo: nurseryId,
    );

    if (studentId != null && studentId.isNotEmpty) {
      query = query.where('studentId', isEqualTo: studentId);
    }

    return query.snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => PickupContactModel.fromMap(doc.data(), doc.id))
          .toList(),
    );
  }

  @override
  Future<void> saveRequest(PickupRequestModel request) async {
    await _requests
        .doc(request.id)
        .set(request.toMap(), SetOptions(merge: true));
  }

  @override
  Future<PickupRequestModel?> getRequestById(String id) async {
    final doc = await _requests.doc(id).get();
    if (!doc.exists || doc.data() == null) {
      return null;
    }
    return PickupRequestModel.fromMap(doc.data()!, doc.id);
  }

  @override
  Future<List<PickupRequestModel>> queryRequests({
    required String nurseryId,
    String? studentId,
    PickupRequestStatus? status,
  }) async {
    Query<Map<String, dynamic>> query = _requests.where(
      'nurseryId',
      isEqualTo: nurseryId,
    );

    if (studentId != null && studentId.isNotEmpty) {
      query = query.where('studentId', isEqualTo: studentId);
    }

    if (status != null) {
      query = query.where('status', isEqualTo: status.name);
    }

    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => PickupRequestModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  @override
  Stream<List<PickupRequestModel>> watchRequests({
    required String nurseryId,
    String? studentId,
  }) {
    Query<Map<String, dynamic>> query = _requests.where(
      'nurseryId',
      isEqualTo: nurseryId,
    );

    if (studentId != null && studentId.isNotEmpty) {
      query = query.where('studentId', isEqualTo: studentId);
    }

    return query.snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => PickupRequestModel.fromMap(doc.data(), doc.id))
          .toList(),
    );
  }
}
