// Mock Notification Repository for SmartNest Notification Center
// SPDX-License-Identifier: MIT

import 'dart:async';
import 'package:flutter/foundation.dart';

import '../models/notification_model.dart';
import '../../../auth/data/models/user_profile_model.dart';

class MockNotificationRepository {
  MockNotificationRepository._privateConstructor();
  static final MockNotificationRepository instance = MockNotificationRepository._privateConstructor();

  final List<NotificationModel> _notifications = [];
  final ValueNotifier<List<NotificationModel>> notifier = ValueNotifier([]);

  // Seed mock data based on current mock user role
  void seed(UserProfileModel currentUser) {
    _notifications.clear();
    // Example notifications – adjust timestamps for grouping
    final now = DateTime.now();
    _notifications.addAll([
      NotificationModel(
        id: 'n1',
        recipientId: currentUser.id,
        category: NotificationCategory.messages,
        title: 'New teacher message',
        body: 'Mrs. Lee sent you a message about Lily’s day.',
        timestamp: now.subtract(const Duration(minutes: 5)),
        priority: NotificationPriority.standard,
        targetReference: 'conversation_lily_lee',
      ),
      NotificationModel(
        id: 'n2',
        recipientId: currentUser.id,
        category: NotificationCategory.activities,
        title: 'New classroom activity',
        body: 'Art & craft activity posted for today.',
        timestamp: now.subtract(const Duration(hours: 2)),
        priority: NotificationPriority.standard,
        targetReference: 'activity_art',
      ),
      NotificationModel(
        id: 'n3',
        recipientId: currentUser.id,
        category: NotificationCategory.events,
        title: 'Upcoming nursery event',
        body: 'Parent‑teacher meeting next Friday at 3 pm.',
        timestamp: now.subtract(const Duration(days: 1, hours: 1)),
        priority: NotificationPriority.important,
      ),
      NotificationModel(
        id: 'n4',
        recipientId: currentUser.id,
        category: NotificationCategory.payments,
        title: 'Fee due reminder',
        body: 'September fee of \$120 is due on 10th.',
        timestamp: now.subtract(const Duration(days: 2)),
        priority: NotificationPriority.standard,
      ),
      NotificationModel(
        id: 'n5',
        recipientId: currentUser.id,
        category: NotificationCategory.announcements,
        title: 'Nursery announcement',
        body: 'We are closed on public holidays.',
        timestamp: now.subtract(const Duration(days: 3)),
        priority: NotificationPriority.standard,
      ),
      NotificationModel(
        id: 'n6',
        recipientId: currentUser.id,
        category: NotificationCategory.safety,
        title: 'Safety notice',
        body: 'Fire drill scheduled tomorrow.',
        timestamp: now.subtract(const Duration(days: 1, minutes: 30)),
        priority: NotificationPriority.safety,
      ),
    ]);
    _notify();
  }

  List<NotificationModel> getAll() => List.unmodifiable(_notifications);

  void add(NotificationModel notification) {
    _notifications.add(notification);
    _notify();
  }

  List<NotificationModel> getByCategory(NotificationCategory category) {
    if (category == NotificationCategory.all) return getAll();
    return _notifications.where((n) => n.category == category).toList();
  }

  List<NotificationModel> getUnread() => _notifications.where((n) => !n.isRead).toList();

  int unreadCount() => getUnread().length;

  void markAsRead(String id) {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx != -1) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: true);
      _notify();
    }
  }

  void markAllAsRead() {
    for (var i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
    _notify();
  }

  void dismiss(String id) {
    _notifications.removeWhere((n) => n.id == id);
    _notify();
  }

  void _notify() {
    notifier.value = List.unmodifiable(_notifications);
  }
}

