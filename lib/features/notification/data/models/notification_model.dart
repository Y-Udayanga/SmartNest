// SPDX-License-Identifier: MIT

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum NotificationPriority {
  standard,
  important,
  safety;

  static NotificationPriority parse(dynamic value) {
    if (value is NotificationPriority) return value;
    final text = value?.toString().trim() ?? '';
    return NotificationPriority.values.firstWhere(
      (p) => p.name.toLowerCase() == text.toLowerCase(),
      orElse: () => NotificationPriority.standard,
    );
  }
}

enum NotificationCategory {
  all,
  messages,
  activities,
  announcements,
  events,
  payments,
  safety;

  static NotificationCategory parse(dynamic value) {
    if (value is NotificationCategory) return value;
    final text = value?.toString().trim() ?? '';
    return NotificationCategory.values.firstWhere(
      (c) => c.name.toLowerCase() == text.toLowerCase(),
      orElse: () => NotificationCategory.messages,
    );
  }
}

class SafeNotificationTarget extends Equatable {
  final String? type; // e.g. 'conversation', 'announcement', 'event', 'safety'
  final String? id; // target resource ID
  final String? deepLink; // sanitized internal deep link URI

  const SafeNotificationTarget({this.type, this.id, this.deepLink});

  static const List<String> allowedSchemes = ['smartnest'];
  static const List<String> allowedPrefixes = [
    '/conversations',
    '/announcements',
    '/events',
    '/safety',
    '/payments',
  ];

  /// Validates that a deepLink URI only targets authorized internal application routes.
  static bool isSafeDeepLink(String? link) {
    if (link == null || link.trim().isEmpty) return true;
    final trimmed = link.trim();

    // Relative app paths
    if (trimmed.startsWith('/')) {
      return allowedPrefixes.any((prefix) => trimmed.startsWith(prefix));
    }

    // Custom scheme URIs
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return false;
    if (!allowedSchemes.contains(uri.scheme.toLowerCase())) return false;
    final path = uri.path.startsWith('/') ? uri.path : '/${uri.path}';
    return allowedPrefixes.any((prefix) => path.startsWith(prefix));
  }

  static String? sanitize(String? link) {
    if (isSafeDeepLink(link)) return link?.trim();
    return null; // Strip unsafe external or unrecognized targets
  }

  Map<String, dynamic> toMap() => {
    if (type != null) 'type': type,
    if (id != null) 'id': id,
    if (deepLink != null) 'deepLink': deepLink,
  };

  factory SafeNotificationTarget.fromMap(Map<String, dynamic> map) {
    final rawLink = map['deepLink'] as String?;
    return SafeNotificationTarget(
      type: map['type'] as String?,
      id: (map['id'] ?? map['relatedId'] ?? map['targetReference']) as String?,
      deepLink: sanitize(rawLink),
    );
  }

  @override
  List<Object?> get props => [type, id, deepLink];
}

class NotificationModel extends Equatable {
  final String id;
  final String recipientId; // matches recipientUid Auth UID
  final String nurseryId;
  final NotificationCategory category;
  final String title;
  final String body;
  final DateTime timestamp;
  final bool isRead;
  final DateTime? readAt;
  final NotificationPriority priority;
  final String? targetReference; // e.g., conversationId, eventId
  final SafeNotificationTarget? target;
  final String deliveryStatus; // e.g. 'in_app_persisted'
  final String
  externalDeliveryStatus; // 'not_sent', 'pending', 'delivered', 'failed'

  NotificationModel({
    required this.id,
    required this.recipientId,
    this.nurseryId = 'nursery_default',
    required this.category,
    required this.title,
    required this.body,
    required this.timestamp,
    bool isRead = false,
    DateTime? readAt,
    this.priority = NotificationPriority.standard,
    this.targetReference,
    SafeNotificationTarget? target,
    this.deliveryStatus = 'in_app_persisted',
    this.externalDeliveryStatus = 'not_sent',
  }) : readAt = readAt ?? (isRead ? timestamp : null),
       isRead = isRead || readAt != null,
       target =
           target ??
           (targetReference != null
               ? SafeNotificationTarget(
                   id: targetReference,
                   type: category.name,
                   deepLink: SafeNotificationTarget.sanitize(
                     'smartnest:///${category.name}/$targetReference',
                   ),
                 )
               : null);

  String get recipientUid => recipientId;

  NotificationModel copyWith({
    String? id,
    String? recipientId,
    String? nurseryId,
    NotificationCategory? category,
    String? title,
    String? body,
    DateTime? timestamp,
    bool? isRead,
    DateTime? readAt,
    NotificationPriority? priority,
    String? targetReference,
    SafeNotificationTarget? target,
    String? deliveryStatus,
    String? externalDeliveryStatus,
  }) {
    final nextIsRead = isRead ?? this.isRead;
    final nextReadAt =
        readAt ?? (nextIsRead ? (this.readAt ?? DateTime.now()) : null);
    return NotificationModel(
      id: id ?? this.id,
      recipientId: recipientId ?? this.recipientId,
      nurseryId: nurseryId ?? this.nurseryId,
      category: category ?? this.category,
      title: title ?? this.title,
      body: body ?? this.body,
      timestamp: timestamp ?? this.timestamp,
      isRead: nextIsRead,
      readAt: nextReadAt,
      priority: priority ?? this.priority,
      targetReference: targetReference ?? this.targetReference,
      target: target ?? this.target,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      externalDeliveryStatus:
          externalDeliveryStatus ?? this.externalDeliveryStatus,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'recipientUid': recipientId,
      'recipientId': recipientId,
      'nurseryId': nurseryId,
      'type': category.name,
      'category': category.name,
      'title': title,
      'body': body,
      'timestamp': timestamp.toIso8601String(),
      'createdAt': timestamp.toIso8601String(),
      'isRead': isRead,
      'readAt': readAt?.toIso8601String(),
      'priority': priority.name,
      'relatedId': targetReference ?? target?.id,
      'targetReference': targetReference ?? target?.id,
      if (target != null) 'target': target!.toMap(),
      'deliveryStatus': deliveryStatus,
      'externalDeliveryStatus': externalDeliveryStatus,
    };
  }

  factory NotificationModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final docId = id ?? (map['id'] as String? ?? '');
    final recipient =
        (map['recipientUid'] ?? map['recipientId']) as String? ?? '';
    final nursery = map['nurseryId'] as String? ?? 'nursery_default';
    final category = NotificationCategory.parse(map['category'] ?? map['type']);
    final title = map['title'] as String? ?? '';
    final body = map['body'] as String? ?? '';

    DateTime parseDate(dynamic value, DateTime fallback) {
      if (value == null) return fallback;
      if (value is DateTime) return value;
      if (value is Timestamp) return value.toDate();
      if (value is String) {
        return DateTime.tryParse(value) ?? fallback;
      }
      return fallback;
    }

    final now = DateTime.now();
    final timestamp = parseDate(map['timestamp'] ?? map['createdAt'], now);
    final readAt = map['readAt'] != null ? parseDate(map['readAt'], now) : null;
    final isRead = (map['isRead'] as bool?) ?? (readAt != null);
    final priority = NotificationPriority.parse(map['priority']);
    final targetRef = (map['targetReference'] ?? map['relatedId']) as String?;

    SafeNotificationTarget? target;
    if (map['target'] is Map<String, dynamic>) {
      target = SafeNotificationTarget.fromMap(
        map['target'] as Map<String, dynamic>,
      );
    } else if (targetRef != null) {
      target = SafeNotificationTarget(
        id: targetRef,
        type: category.name,
        deepLink: SafeNotificationTarget.sanitize(
          'smartnest:///${category.name}/$targetRef',
        ),
      );
    }

    final deliveryStatus =
        map['deliveryStatus'] as String? ?? 'in_app_persisted';
    final externalDeliveryStatus =
        map['externalDeliveryStatus'] as String? ?? 'not_sent';

    return NotificationModel(
      id: docId,
      recipientId: recipient,
      nurseryId: nursery,
      category: category,
      title: title,
      body: body,
      timestamp: timestamp,
      isRead: isRead,
      readAt: readAt,
      priority: priority,
      targetReference: targetRef,
      target: target,
      deliveryStatus: deliveryStatus,
      externalDeliveryStatus: externalDeliveryStatus,
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory NotificationModel.fromJson(Map<String, dynamic> json) =>
      NotificationModel.fromMap(json);

  @override
  List<Object?> get props => [
    id,
    recipientId,
    nurseryId,
    category,
    title,
    body,
    timestamp,
    isRead,
    readAt,
    priority,
    targetReference,
    target,
    deliveryStatus,
    externalDeliveryStatus,
  ];
}
