// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smartnest/features/notification/data/models/notification_model.dart';

import 'notification_security_ports.dart';

/// Firestore implementation for in-app `notifications/{id}` and `users/{uid}/fcm_tokens/{tokenId}`.
class CloudFirestoreNotificationGateway
    implements NotificationStorePort, FcmTokenRegistrationPort {
  CloudFirestoreNotificationGateway({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('notifications');

  @override
  Future<NotificationModel?> getNotification(String id) async {
    final doc = await _collection.doc(id).get();
    if (!doc.exists || doc.data() == null) {
      return null;
    }
    return NotificationModel.fromMap(doc.data()!, id: doc.id);
  }

  @override
  Future<void> saveNotification(NotificationModel notification) async {
    await _collection
        .doc(notification.id)
        .set(notification.toMap(), SetOptions(merge: true));
  }

  @override
  Future<NotificationModel> updateReadStatus({
    required String id,
    required bool isRead,
    DateTime? readAt,
  }) async {
    final updates = <String, dynamic>{
      'isRead': isRead,
      'readAt': readAt?.toIso8601String(),
    };
    await _collection.doc(id).update(updates);
    final doc = await _collection.doc(id).get();
    return NotificationModel.fromMap(doc.data()!, id: id);
  }

  @override
  Future<void> markAllAsRead({
    required String recipientUid,
    required String nurseryId,
    required DateTime readAt,
  }) async {
    final query = await _collection
        .where('recipientUid', isEqualTo: recipientUid)
        .where('nurseryId', isEqualTo: nurseryId)
        .where('isRead', isEqualTo: false)
        .get();

    if (query.docs.isEmpty) return;

    final batch = _firestore.batch();
    for (final doc in query.docs) {
      batch.update(doc.reference, {
        'isRead': true,
        'readAt': readAt.toIso8601String(),
      });
    }
    await batch.commit();
  }

  @override
  Future<void> deleteNotification(String id) async {
    await _collection.doc(id).delete();
  }

  @override
  Future<List<NotificationModel>> listForRecipient({
    required String recipientUid,
    required String nurseryId,
    NotificationCategory? category,
    bool? unreadOnly,
  }) async {
    Query<Map<String, dynamic>> query = _collection
        .where('recipientUid', isEqualTo: recipientUid)
        .where('nurseryId', isEqualTo: nurseryId);

    if (category != null && category != NotificationCategory.all) {
      query = query.where('category', isEqualTo: category.name);
    }
    if (unreadOnly == true) {
      query = query.where('isRead', isEqualTo: false);
    }

    final snapshot = await query.get();
    return snapshot.docs
        .map((d) => NotificationModel.fromMap(d.data(), id: d.id))
        .toList();
  }

  @override
  Stream<List<NotificationModel>> watchForRecipient({
    required String recipientUid,
    required String nurseryId,
    NotificationCategory? category,
    bool? unreadOnly,
  }) {
    Query<Map<String, dynamic>> query = _collection
        .where('recipientUid', isEqualTo: recipientUid)
        .where('nurseryId', isEqualTo: nurseryId);

    if (category != null && category != NotificationCategory.all) {
      query = query.where('category', isEqualTo: category.name);
    }
    if (unreadOnly == true) {
      query = query.where('isRead', isEqualTo: false);
    }

    return query.snapshots().map(
      (s) => s.docs
          .map((d) => NotificationModel.fromMap(d.data(), id: d.id))
          .toList(),
    );
  }

  // --- FCM Token Management ---

  CollectionReference<Map<String, dynamic>> _fcmTokens(String uid) =>
      _firestore.collection('users').doc(uid).collection('fcm_tokens');

  @override
  Future<void> registerFcmToken({
    required String uid,
    required String nurseryId,
    required String tokenId,
    required String token,
    required String platform,
    String? device,
  }) async {
    await _fcmTokens(uid).doc(tokenId).set({
      'token': token,
      'nurseryId': nurseryId,
      'platform': platform,
      'device': device,
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> unregisterFcmToken({
    required String uid,
    required String tokenId,
  }) async {
    await _fcmTokens(uid).doc(tokenId).delete();
  }

  @override
  Future<List<String>> getTokensForUser({required String uid}) async {
    final snapshot = await _fcmTokens(uid).get();
    return snapshot.docs
        .map((d) => d.data()['token'] as String?)
        .where((t) => t != null && t.isNotEmpty)
        .cast<String>()
        .toList();
  }
}
