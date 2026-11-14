// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smartnest/features/announcement/data/models/announcement_model.dart';
import 'package:smartnest/features/communication/data/sources/announcement_security_ports.dart';

/// Firestore implementation of [AnnouncementStorePort] using `announcements/{id}`.
class CloudFirestoreAnnouncementGateway implements AnnouncementStorePort {
  CloudFirestoreAnnouncementGateway({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('announcements');

  @override
  Future<AnnouncementModel?> getAnnouncement(String id) async {
    final doc = await _collection.doc(id).get();
    if (!doc.exists || doc.data() == null) {
      return null;
    }
    return AnnouncementModel.fromMap(doc.data()!, id: doc.id);
  }

  @override
  Future<void> saveAnnouncement(AnnouncementModel announcement) async {
    await _collection
        .doc(announcement.id)
        .set(announcement.toMap(), SetOptions(merge: true));
  }

  @override
  Future<AnnouncementModel> updatePublicationStatus({
    required String id,
    required AnnouncementState state,
    required DateTime updatedAt,
    DateTime? publishedAt,
    String? publisherId,
  }) async {
    final updates = <String, dynamic>{
      'publicationStatus': state.name,
      'state': state.name,
      'updatedAt': updatedAt.toIso8601String(),
    };
    if (publishedAt != null) {
      updates['publishedAt'] = publishedAt.toIso8601String();
      updates['publicationDate'] = publishedAt.toIso8601String();
    }
    if (publisherId != null && publisherId.isNotEmpty) {
      updates['publisherId'] = publisherId;
    }

    await _collection.doc(id).update(updates);
    final updatedDoc = await _collection.doc(id).get();
    return AnnouncementModel.fromMap(updatedDoc.data()!, id: id);
  }

  @override
  Future<List<AnnouncementModel>> listByNursery({
    required String nurseryId,
    AnnouncementState? state,
  }) async {
    Query<Map<String, dynamic>> query = _collection.where(
      'nurseryId',
      isEqualTo: nurseryId,
    );

    if (state != null) {
      query = query.where('publicationStatus', isEqualTo: state.name);
    }

    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => AnnouncementModel.fromMap(doc.data(), id: doc.id))
        .toList();
  }

  @override
  Stream<List<AnnouncementModel>> watchByNursery({
    required String nurseryId,
    AnnouncementState? state,
  }) {
    Query<Map<String, dynamic>> query = _collection.where(
      'nurseryId',
      isEqualTo: nurseryId,
    );

    if (state != null) {
      query = query.where('publicationStatus', isEqualTo: state.name);
    }

    return query.snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => AnnouncementModel.fromMap(doc.data(), id: doc.id))
          .toList(),
    );
  }
}
