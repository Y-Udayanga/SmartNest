// SPDX-License-Identifier: MIT

import 'package:equatable/equatable.dart';

enum NotificationPriority { standard, important, safety }

enum NotificationCategory {
  all,
  messages,
  activities,
  announcements,
  events,
  payments,
  safety,
}

class NotificationModel extends Equatable {
  final String id;
  final String recipientId; // mock user id
  final NotificationCategory category;
  final String title;
  final String body;
  final DateTime timestamp;
  final bool isRead;
  final NotificationPriority priority;
  final String? targetReference; // e.g., conversationId, eventId

  const NotificationModel({
    required this.id,
    required this.recipientId,
    required this.category,
    required this.title,
    required this.body,
    required this.timestamp,
    this.isRead = false,
    this.priority = NotificationPriority.standard,
    this.targetReference,
  });

  NotificationModel copyWith({
    bool? isRead,
    String? title,
    String? body,
    DateTime? timestamp,
    NotificationPriority? priority,
    String? targetReference,
  }) {
    return NotificationModel(
      id: id,
      recipientId: recipientId,
      category: category,
      title: title ?? this.title,
      body: body ?? this.body,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      priority: priority ?? this.priority,
      targetReference: targetReference ?? this.targetReference,
    );
  }

  @override
  List<Object?> get props => [id, recipientId, category, title, body, timestamp, isRead, priority, targetReference];
}

