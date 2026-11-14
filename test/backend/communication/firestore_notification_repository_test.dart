// SPDX-License-Identifier: MIT

import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/communication/data/repositories/firestore_notification_repository.dart';
import 'package:smartnest/features/communication/domain/notification_security.dart';
import 'package:smartnest/features/notification/data/models/notification_model.dart';

import 'support/memory_announcement_security.dart' show TestCallerSession;
import 'support/memory_notification_security.dart';

void main() {
  group('FirestoreNotificationRepository', () {
    late MemoryNotificationStore store;
    late MemoryFcmTokenGateway fcmGateway;

    setUp(() {
      store = MemoryNotificationStore();
      fcmGateway = MemoryFcmTokenGateway();
    });

    test(
      'retrieves only caller notifications and accurately counts unread',
      () async {
        final now = DateTime.now();

        // Seed store with notifications for two different users
        await store.saveNotification(
          NotificationModel(
            id: 'n_kasuni_1',
            recipientId: 'parent_kasuni',
            nurseryId: 'nursery_a',
            category: NotificationCategory.messages,
            title: 'Kasuni Msg 1',
            body: 'Hello Kasuni',
            timestamp: now,
            isRead: false,
          ),
        );
        await store.saveNotification(
          NotificationModel(
            id: 'n_kasuni_2',
            recipientId: 'parent_kasuni',
            nurseryId: 'nursery_a',
            category: NotificationCategory.events,
            title: 'Kasuni Event',
            body: 'Meeting tomorrow',
            timestamp: now,
            isRead: true,
            readAt: now,
          ),
        );
        await store.saveNotification(
          NotificationModel(
            id: 'n_nuwan_1',
            recipientId: 'parent_nuwan',
            nurseryId: 'nursery_a',
            category: NotificationCategory.messages,
            title: 'Nuwan Msg',
            body: 'Hello Nuwan',
            timestamp: now,
            isRead: false,
          ),
        );

        final kasuniSession = TestCallerSession(
          const VerifiedCaller(
            uid: 'parent_kasuni',
            role: 'parent',
            nurseryId: 'nursery_a',
          ),
        );
        final repo = FirestoreNotificationRepository(
          session: kasuniSession,
          store: store,
          fcmTokens: fcmGateway,
        );

        // 1. Get all notifications for Kasuni
        final allKasuni = await repo.getNotifications();
        expect(allKasuni.length, 2);
        expect(
          allKasuni.map((n) => n.id),
          containsAll(['n_kasuni_1', 'n_kasuni_2']),
        );
        expect(allKasuni.map((n) => n.id), isNot(contains('n_nuwan_1')));

        // 2. Unread count
        final unreadCount = await repo.getUnreadCount();
        expect(unreadCount, 1);

        // 3. Filter by category
        final events = await repo.getNotifications(
          category: NotificationCategory.events,
        );
        expect(events.length, 1);
        expect(events.first.id, 'n_kasuni_2');
      },
    );

    test(
      'unread transitions: markAsRead and markAllAsRead update timestamps',
      () async {
        final now = DateTime.now();
        await store.saveNotification(
          NotificationModel(
            id: 'n_1',
            recipientId: 'parent_kasuni',
            nurseryId: 'nursery_a',
            category: NotificationCategory.announcements,
            title: 'Announcement 1',
            body: 'Notice',
            timestamp: now,
            isRead: false,
          ),
        );
        await store.saveNotification(
          NotificationModel(
            id: 'n_2',
            recipientId: 'parent_kasuni',
            nurseryId: 'nursery_a',
            category: NotificationCategory.announcements,
            title: 'Announcement 2',
            body: 'Notice 2',
            timestamp: now,
            isRead: false,
          ),
        );

        final kasuniSession = TestCallerSession(
          const VerifiedCaller(
            uid: 'parent_kasuni',
            role: 'parent',
            nurseryId: 'nursery_a',
          ),
        );
        final repo = FirestoreNotificationRepository(
          session: kasuniSession,
          store: store,
          fcmTokens: fcmGateway,
        );

        // Mark single notification as read
        final updated = await repo.markAsRead('n_1');
        expect(updated.isRead, isTrue);
        expect(updated.readAt, isNotNull);

        expect(await repo.getUnreadCount(), 1);

        // Mark all as read
        await repo.markAllAsRead();
        expect(await repo.getUnreadCount(), 0);
      },
    );

    test('dismissing notification deletes it from store', () async {
      await store.saveNotification(
        NotificationModel(
          id: 'n_to_delete',
          recipientId: 'parent_kasuni',
          nurseryId: 'nursery_a',
          category: NotificationCategory.messages,
          title: 'To delete',
          body: 'Delete me',
          timestamp: DateTime.now(),
        ),
      );

      final kasuniSession = TestCallerSession(
        const VerifiedCaller(
          uid: 'parent_kasuni',
          role: 'parent',
          nurseryId: 'nursery_a',
        ),
      );
      final repo = FirestoreNotificationRepository(
        session: kasuniSession,
        store: store,
        fcmTokens: fcmGateway,
      );

      await repo.dismiss('n_to_delete');
      expect(await store.getNotification('n_to_delete'), isNull);
    });

    test('caller cannot mark or dismiss another user notification', () async {
      await store.saveNotification(
        NotificationModel(
          id: 'n_nuwan',
          recipientId: 'parent_nuwan',
          nurseryId: 'nursery_a',
          category: NotificationCategory.messages,
          title: 'Nuwan Note',
          body: 'Secret',
          timestamp: DateTime.now(),
        ),
      );

      final kasuniSession = TestCallerSession(
        const VerifiedCaller(
          uid: 'parent_kasuni',
          role: 'parent',
          nurseryId: 'nursery_a',
        ),
      );
      final repo = FirestoreNotificationRepository(
        session: kasuniSession,
        store: store,
        fcmTokens: fcmGateway,
      );

      expect(
        () => repo.markAsRead('n_nuwan'),
        throwsA(isA<NotificationAccessDenied>()),
      );

      expect(
        () => repo.dismiss('n_nuwan'),
        throwsA(isA<NotificationAccessDenied>()),
      );
    });

    test('registers FCM push token for current user', () async {
      final kasuniSession = TestCallerSession(
        const VerifiedCaller(
          uid: 'parent_kasuni',
          role: 'parent',
          nurseryId: 'nursery_a',
        ),
      );
      final repo = FirestoreNotificationRepository(
        session: kasuniSession,
        store: store,
        fcmTokens: fcmGateway,
      );

      await repo.registerFcmToken(
        tokenId: 'device_token_abc',
        token: 'fcm_mock_token_xyz',
        platform: 'android',
        device: 'Pixel 8 Pro',
      );

      final tokens = await fcmGateway.getTokensForUser(uid: 'parent_kasuni');
      expect(tokens, contains('fcm_mock_token_xyz'));
    });
  });
}
