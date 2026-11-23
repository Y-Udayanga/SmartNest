// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:smartnest/features/notification/data/models/notification_model.dart';

/// Storage port for recipient-owned `notifications/{id}`.
abstract class NotificationStorePort {
  /// Retrieves a notification by its document ID.
  Future<NotificationModel?> getNotification(String id);

  /// Saves or upserts a notification document.
  Future<void> saveNotification(NotificationModel notification);

  /// Transitions notification read state with timestamp.
  Future<NotificationModel> updateReadStatus({
    required String id,
    required bool isRead,
    DateTime? readAt,
  });

  /// Marks all unread notifications as read for a given recipient.
  Future<void> markAllAsRead({
    required String recipientUid,
    required String nurseryId,
    required DateTime readAt,
  });

  /// Deletes or dismisses a notification.
  Future<void> deleteNotification(String id);

  /// Lists notifications for a recipient, filtered by nursery, category, and read status.
  Future<List<NotificationModel>> listForRecipient({
    required String recipientUid,
    required String nurseryId,
    NotificationCategory? category,
    bool? unreadOnly,
  });

  /// Real-time stream of notifications for a recipient.
  Stream<List<NotificationModel>> watchForRecipient({
    required String recipientUid,
    required String nurseryId,
    NotificationCategory? category,
    bool? unreadOnly,
  });
}

/// Port for managing private per-user FCM push tokens under `users/{uid}/fcm_tokens/{tokenId}`.
abstract class FcmTokenRegistrationPort {
  Future<void> registerFcmToken({
    required String uid,
    required String nurseryId,
    required String tokenId,
    required String token,
    required String platform,
    String? device,
  });

  Future<void> unregisterFcmToken({
    required String uid,
    required String tokenId,
  });

  Future<List<String>> getTokensForUser({required String uid});
}
