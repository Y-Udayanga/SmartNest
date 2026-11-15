// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:smartnest/features/notification/data/models/notification_model.dart';

import '../sources/notification_security_ports.dart';

/// Service responsible for idempotent fan-out of in-app notifications.
class NotificationFanOutService {
  NotificationFanOutService({required this.store});

  final NotificationStorePort store;

  /// Idempotently fans out in-app notifications to targeted recipients.
  ///
  /// Prevents duplicates by computing deterministic document identifiers:
  /// `notif_${sourceType}_${sourceId}_${recipientUid}`.
  ///
  /// Sets `deliveryStatus: 'in_app_persisted'` and `externalDeliveryStatus: 'not_sent'`,
  /// strictly decoupling in-app persistence from external FCM delivery.
  Future<List<NotificationModel>> fanOut({
    required String nurseryId,
    required String sourceType,
    required String sourceId,
    required NotificationCategory category,
    required List<String> recipientUids,
    required String title,
    required String body,
    NotificationPriority priority = NotificationPriority.standard,
    String? relatedId,
    String? deepLink,
  }) async {
    if (nurseryId.trim().isEmpty) {
      throw ArgumentError('nurseryId is required for notification fan-out.');
    }

    // Deduplicate recipient list to prevent duplicate notifications
    final uniqueRecipients = recipientUids
        .where((u) => u.trim().isNotEmpty)
        .toSet()
        .toList();
    final now = DateTime.now();
    final sanitizedLink = SafeNotificationTarget.sanitize(deepLink);

    final List<NotificationModel> results = [];

    for (final recipientUid in uniqueRecipients) {
      final deterministicId = 'notif_${sourceType}_${sourceId}_$recipientUid';

      final existing = await store.getNotification(deterministicId);
      if (existing != null) {
        // Idempotent: already exists, preserve existing read state
        results.add(existing);
        continue;
      }

      final notification = NotificationModel(
        id: deterministicId,
        recipientId: recipientUid,
        nurseryId: nurseryId,
        category: category,
        title: title.trim(),
        body: body.trim(),
        timestamp: now,
        priority: priority,
        isRead: false,
        readAt: null,
        targetReference: relatedId ?? sourceId,
        target: SafeNotificationTarget(
          type: category.name,
          id: relatedId ?? sourceId,
          deepLink: sanitizedLink,
        ),
        deliveryStatus: 'in_app_persisted',
        externalDeliveryStatus: 'not_sent',
      );

      await store.saveNotification(notification);
      results.add(notification);
    }

    return results;
  }
}
