// SPDX-License-Identifier: MIT

import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/communication/data/services/notification_fan_out_service.dart';
import 'package:smartnest/features/communication/domain/notification_security.dart';
import 'package:smartnest/features/notification/data/models/notification_model.dart';

import 'support/memory_notification_security.dart';

void main() {
  group('Notification security and idempotent fan-out', () {
    late MemoryNotificationStore store;
    late NotificationFanOutService fanOutService;

    setUp(() {
      store = MemoryNotificationStore();
      fanOutService = NotificationFanOutService(store: store);
    });

    test(
      'fan-out is idempotent and prevents duplicate notifications',
      () async {
        final notifs1 = await fanOutService.fanOut(
          nurseryId: 'nursery_a',
          sourceType: 'announcement',
          sourceId: 'ann_1',
          category: NotificationCategory.announcements,
          recipientUids: [
            'parent_kasuni',
            'parent_nuwan',
            'parent_kasuni',
          ], // duplicate
          title: 'New Term Starts',
          body: 'Welcome to term 1',
        );

        // Unique recipients count is 2
        expect(notifs1.length, 2);
        expect(store.records.length, 2);

        // Re-running same event
        final notifs2 = await fanOutService.fanOut(
          nurseryId: 'nursery_a',
          sourceType: 'announcement',
          sourceId: 'ann_1',
          category: NotificationCategory.announcements,
          recipientUids: ['parent_kasuni', 'parent_nuwan'],
          title: 'New Term Starts',
          body: 'Welcome to term 1',
        );

        expect(notifs2.length, 2);
        expect(store.records.length, 2); // No extra records added
      },
    );

    test(
      'creating notification never marks alert as delivered externally',
      () async {
        final notifs = await fanOutService.fanOut(
          nurseryId: 'nursery_a',
          sourceType: 'emergency',
          sourceId: 'alert_weather',
          category: NotificationCategory.safety,
          recipientUids: ['parent_kasuni'],
          title: 'Heavy Rain Warning',
          body: 'Pick up students early',
          priority: NotificationPriority.safety,
        );

        expect(notifs.length, 1);
        final n = notifs.first;
        expect(n.deliveryStatus, 'in_app_persisted');
        expect(n.externalDeliveryStatus, 'not_sent');
      },
    );

    test(
      'enforces recipient-only access on read transitions and dismissal',
      () {
        const parentKasuni = VerifiedCaller(
          uid: 'parent_kasuni',
          role: 'parent',
          nurseryId: 'nursery_a',
        );
        const parentNuwan = VerifiedCaller(
          uid: 'parent_nuwan',
          role: 'parent',
          nurseryId: 'nursery_a',
        );

        final kasuniNotif = NotificationModel(
          id: 'notif_1',
          recipientId: 'parent_kasuni',
          nurseryId: 'nursery_a',
          category: NotificationCategory.messages,
          title: 'New Message',
          body: 'Teacher sent a message',
          timestamp: DateTime.now(),
        );

        // Recipient can access
        expect(
          () => NotificationSecurityValidator.validateRecipientAccess(
            caller: parentKasuni,
            notification: kasuniNotif,
          ),
          returnsNormally,
        );

        // Another user is denied
        expect(
          () => NotificationSecurityValidator.validateRecipientAccess(
            caller: parentNuwan,
            notification: kasuniNotif,
          ),
          throwsA(
            isA<NotificationAccessDenied>().having(
              (e) => e.code,
              'code',
              'permission-denied',
            ),
          ),
        );
      },
    );

    test(
      'sanitizes unsafe deep link targets and preserves authorized paths',
      () {
        expect(
          SafeNotificationTarget.isSafeDeepLink('/conversations/conv_123'),
          isTrue,
        );
        expect(
          SafeNotificationTarget.isSafeDeepLink(
            'smartnest:///announcements/ann_1',
          ),
          isTrue,
        );
        expect(
          SafeNotificationTarget.isSafeDeepLink('/safety/alert_1'),
          isTrue,
        );

        // Malicious URLs are rejected
        expect(
          SafeNotificationTarget.isSafeDeepLink('https://phishing.site'),
          isFalse,
        );
        expect(
          SafeNotificationTarget.isSafeDeepLink('javascript:void(0)'),
          isFalse,
        );
        expect(
          SafeNotificationTarget.isSafeDeepLink('/unapproved_route/secret'),
          isFalse,
        );
      },
    );

    test('fcm token access is restricted to owner UID and nursery', () {
      const caller = VerifiedCaller(
        uid: 'parent_kasuni',
        role: 'parent',
        nurseryId: 'nursery_a',
      );

      // Owner registration succeeds
      expect(
        () => NotificationSecurityValidator.validateFcmTokenAccess(
          caller: caller,
          targetUid: 'parent_kasuni',
          targetNurseryId: 'nursery_a',
        ),
        returnsNormally,
      );

      // Mismatched UID throws permission denied
      expect(
        () => NotificationSecurityValidator.validateFcmTokenAccess(
          caller: caller,
          targetUid: 'parent_nuwan',
          targetNurseryId: 'nursery_a',
        ),
        throwsA(isA<NotificationAccessDenied>()),
      );

      // Mismatched nursery throws permission denied
      expect(
        () => NotificationSecurityValidator.validateFcmTokenAccess(
          caller: caller,
          targetUid: 'parent_kasuni',
          targetNurseryId: 'nursery_b',
        ),
        throwsA(isA<NotificationAccessDenied>()),
      );
    });
  });
}
