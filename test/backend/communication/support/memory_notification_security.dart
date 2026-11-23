// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:smartnest/features/communication/data/sources/notification_security_ports.dart';
import 'package:smartnest/features/notification/data/models/notification_model.dart';

class MemoryNotificationStore implements NotificationStorePort {
  final Map<String, NotificationModel> records = {};
  final StreamController<List<NotificationModel>> _controller =
      StreamController<List<NotificationModel>>.broadcast();

  @override
  Future<NotificationModel?> getNotification(String id) async {
    return records[id];
  }

  @override
  Future<void> saveNotification(NotificationModel notification) async {
    records[notification.id] = notification;
    _emit();
  }

  @override
  Future<NotificationModel> updateReadStatus({
    required String id,
    required bool isRead,
    DateTime? readAt,
  }) async {
    final existing = records[id];
    if (existing == null) {
      throw StateError('Notification $id not found');
    }
    final updated = existing.copyWith(
      isRead: isRead,
      readAt: readAt ?? (isRead ? DateTime.now() : null),
    );
    records[id] = updated;
    _emit();
    return updated;
  }

  @override
  Future<void> markAllAsRead({
    required String recipientUid,
    required String nurseryId,
    required DateTime readAt,
  }) async {
    for (final entry in records.entries) {
      if (entry.value.recipientUid == recipientUid &&
          entry.value.nurseryId == nurseryId) {
        records[entry.key] = entry.value.copyWith(isRead: true, readAt: readAt);
      }
    }
    _emit();
  }

  @override
  Future<void> deleteNotification(String id) async {
    records.remove(id);
    _emit();
  }

  @override
  Future<List<NotificationModel>> listForRecipient({
    required String recipientUid,
    required String nurseryId,
    NotificationCategory? category,
    bool? unreadOnly,
  }) async {
    return records.values.where((n) {
      if (n.recipientUid != recipientUid) return false;
      if (n.nurseryId != nurseryId) return false;
      if (category != null &&
          category != NotificationCategory.all &&
          n.category != category) {
        return false;
      }
      if (unreadOnly == true && n.isRead) return false;
      return true;
    }).toList();
  }

  @override
  Stream<List<NotificationModel>> watchForRecipient({
    required String recipientUid,
    required String nurseryId,
    NotificationCategory? category,
    bool? unreadOnly,
  }) {
    late StreamController<List<NotificationModel>> scopedController;
    StreamSubscription? sub;

    List<NotificationModel> currentFiltered() {
      return records.values.where((n) {
        if (n.recipientUid != recipientUid) return false;
        if (n.nurseryId != nurseryId) return false;
        if (category != null &&
            category != NotificationCategory.all &&
            n.category != category) {
          return false;
        }
        if (unreadOnly == true && n.isRead) return false;
        return true;
      }).toList();
    }

    scopedController = StreamController<List<NotificationModel>>.broadcast(
      onListen: () {
        scopedController.add(currentFiltered());
        sub = _controller.stream.listen((_) {
          scopedController.add(currentFiltered());
        });
      },
      onCancel: () {
        sub?.cancel();
      },
    );

    return scopedController.stream;
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(records.values.toList());
    }
  }

  void dispose() {
    _controller.close();
  }
}

class MemoryFcmTokenGateway implements FcmTokenRegistrationPort {
  final Map<String, Map<String, String>> userTokens =
      {}; // uid -> (tokenId -> token)

  @override
  Future<void> registerFcmToken({
    required String uid,
    required String nurseryId,
    required String tokenId,
    required String token,
    required String platform,
    String? device,
  }) async {
    final tokens = userTokens.putIfAbsent(uid, () => {});
    tokens[tokenId] = token;
  }

  @override
  Future<void> unregisterFcmToken({
    required String uid,
    required String tokenId,
  }) async {
    userTokens[uid]?.remove(tokenId);
  }

  @override
  Future<List<String>> getTokensForUser({required String uid}) async {
    return userTokens[uid]?.values.toList() ?? [];
  }
}
