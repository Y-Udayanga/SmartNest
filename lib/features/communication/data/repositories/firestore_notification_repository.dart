// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:smartnest/features/communication/data/sources/conversation_security_ports.dart'
    show CallerSessionSource;
import 'package:smartnest/features/communication/domain/notification_security.dart';
import 'package:smartnest/features/notification/data/models/notification_model.dart';

import '../sources/notification_security_ports.dart';

/// Scoped live repository for recipient-owned in-app notifications and FCM registration.
class FirestoreNotificationRepository {
  FirestoreNotificationRepository({
    required this.session,
    required this.store,
    this.fcmTokens,
  });

  final CallerSessionSource session;
  final NotificationStorePort store;
  final FcmTokenRegistrationPort? fcmTokens;

  Future<VerifiedCaller> _requireCaller() async {
    final caller = await session.currentCaller();
    if (caller == null) {
      throw const NotificationAccessDenied(
        'unauthenticated',
        'A verified authentication session is required.',
      );
    }
    return caller;
  }

  /// Lists in-app notifications scoped strictly to the current user.
  Future<List<NotificationModel>> getNotifications({
    NotificationCategory? category,
    bool? unreadOnly,
  }) async {
    final caller = await _requireCaller();
    return store.listForRecipient(
      recipientUid: caller.uid,
      nurseryId: caller.nurseryId,
      category: category,
      unreadOnly: unreadOnly,
    );
  }

  /// Real-time stream of notifications scoped to the current user.
  Stream<List<NotificationModel>> watchNotifications({
    NotificationCategory? category,
    bool? unreadOnly,
  }) async* {
    final caller = await _requireCaller();
    yield* store.watchForRecipient(
      recipientUid: caller.uid,
      nurseryId: caller.nurseryId,
      category: category,
      unreadOnly: unreadOnly,
    );
  }

  /// Returns the current count of unread notifications for the user.
  Future<int> getUnreadCount() async {
    final unread = await getNotifications(unreadOnly: true);
    return unread.length;
  }

  /// Real-time stream of unread count for badge indicators.
  Stream<int> watchUnreadCount() {
    return watchNotifications(unreadOnly: true).map((list) => list.length);
  }

  /// Marks a specific notification as read, enforcing recipient ownership.
  Future<NotificationModel> markAsRead(String id) async {
    final caller = await _requireCaller();
    final existing = await store.getNotification(id);
    if (existing == null) {
      throw NotificationNotFound(id);
    }

    NotificationSecurityValidator.validateRecipientAccess(
      caller: caller,
      notification: existing,
    );

    if (existing.isRead && existing.readAt != null) {
      return existing;
    }

    return store.updateReadStatus(id: id, isRead: true, readAt: DateTime.now());
  }

  /// Marks all notifications for the current recipient as read.
  Future<void> markAllAsRead() async {
    final caller = await _requireCaller();
    await store.markAllAsRead(
      recipientUid: caller.uid,
      nurseryId: caller.nurseryId,
      readAt: DateTime.now(),
    );
  }

  /// Dismisses/deletes a notification, enforcing recipient ownership.
  Future<void> dismiss(String id) async {
    final caller = await _requireCaller();
    final existing = await store.getNotification(id);
    if (existing == null) {
      throw NotificationNotFound(id);
    }

    NotificationSecurityValidator.validateRecipientAccess(
      caller: caller,
      notification: existing,
    );

    await store.deleteNotification(id);
  }

  /// Registers a device FCM push token in the private per-user subcollection.
  Future<void> registerFcmToken({
    required String tokenId,
    required String token,
    required String platform,
    String? device,
  }) async {
    final caller = await _requireCaller();
    if (fcmTokens == null) {
      throw UnsupportedError('FCM token registration port is not configured.');
    }

    NotificationSecurityValidator.validateFcmTokenAccess(
      caller: caller,
      targetUid: caller.uid,
      targetNurseryId: caller.nurseryId,
    );

    await fcmTokens!.registerFcmToken(
      uid: caller.uid,
      nurseryId: caller.nurseryId,
      tokenId: tokenId,
      token: token,
      platform: platform,
      device: device,
    );
  }
}
