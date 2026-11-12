import 'package:flutter/material.dart';

import '../../../auth/data/models/user_role.dart';
import 'message_model.dart';

/// Conversation activity status.
enum ConversationStatus {
  active('Active', Icons.check_circle_outline_rounded),
  archived('Archived', Icons.archive_outlined);

  final String label;
  final IconData icon;
  const ConversationStatus(this.label, this.icon);
}

/// Filter options for the conversation inbox (Requirement 3).
enum ConversationFilter {
  all('All'),
  unread('Unread'),
  recent('Recent');

  final String label;
  const ConversationFilter(this.label);
}

/// Conversation model representing a direct parent-teacher or administrative channel.
/// Adheres to Requirements 1, 2, 9, 11:
/// Stable ID, role-aware participant details, associated child, classroom context,
/// and unread counts derived strictly from message states.
class ConversationModel {
  final String id;
  final String parentId;
  final String parentName;
  final String parentAvatarEmoji;
  final String teacherId;
  final String teacherName;
  final String teacherAvatarEmoji;
  final String teacherRoleTitle;
  final String childId;
  final String childName;
  final String childAvatarEmoji;
  final String classroomName;
  final String contextDescription;
  final ConversationStatus status;
  final List<ChatMessage> messages;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ConversationModel({
    required this.id,
    required this.parentId,
    required this.parentName,
    required this.parentAvatarEmoji,
    required this.teacherId,
    required this.teacherName,
    required this.teacherAvatarEmoji,
    required this.teacherRoleTitle,
    required this.childId,
    required this.childName,
    required this.childAvatarEmoji,
    required this.classroomName,
    required this.contextDescription,
    this.status = ConversationStatus.active,
    required this.messages,
    required this.createdAt,
    required this.updatedAt,
  });

  /// The latest message in chronological sequence.
  ChatMessage? get lastMessage {
    if (messages.isEmpty) return null;
    return messages.last;
  }

  /// Truncated preview text of the most recent message.
  String get lastMessagePreview {
    final last = lastMessage;
    if (last == null) return 'No messages yet';
    if (last.attachment != null && last.content.trim().isEmpty) {
      return '${last.attachment!.thumbnailEmoji} Attachment: ${last.attachment!.title}';
    }
    return last.content;
  }

  /// Timestamp of the last message or conversation update.
  DateTime get lastMessageTime {
    final last = lastMessage;
    return last?.timestamp ?? updatedAt;
  }

  /// Number of unread messages intended for the given viewer role.
  /// Adheres strictly to Requirement 11: Unread counts must be derived from message state.
  int getUnreadCount(UserRole viewerRole) {
    return messages.where((msg) {
      final isFromViewer = msg.senderRole == viewerRole;
      return !isFromViewer && !msg.isRead;
    }).length;
  }

  /// Resolves the contact's display name depending on who is viewing the inbox.
  /// If parent views: contact is the teacher ("Ms. Nethmi Perera").
  /// If teacher views: contact is the parent ("Kasuni Perera").
  /// If admin views: contact is both ("Kasuni Perera & Ms. Nethmi").
  String getContactName(UserRole viewerRole) {
    switch (viewerRole) {
      case UserRole.parent:
        return teacherName;
      case UserRole.teacher:
        return parentName;
      case UserRole.admin:
        return '$parentName & $teacherName';
    }
  }

  /// Resolves the contact's avatar emoji.
  String getContactAvatar(UserRole viewerRole) {
    switch (viewerRole) {
      case UserRole.parent:
        return teacherAvatarEmoji;
      case UserRole.teacher:
        return parentAvatarEmoji;
      case UserRole.admin:
        return '🏛️';
    }
  }

  /// Resolves the contact's role description tag.
  String getContactRoleLabel(UserRole viewerRole) {
    switch (viewerRole) {
      case UserRole.parent:
        return teacherRoleTitle;
      case UserRole.teacher:
        return "Parent • $childName's Guardian";
      case UserRole.admin:
        return 'Preschool Channel';
    }
  }

  ConversationModel copyWith({
    String? id,
    String? parentId,
    String? parentName,
    String? parentAvatarEmoji,
    String? teacherId,
    String? teacherName,
    String? teacherAvatarEmoji,
    String? teacherRoleTitle,
    String? childId,
    String? childName,
    String? childAvatarEmoji,
    String? classroomName,
    String? contextDescription,
    ConversationStatus? status,
    List<ChatMessage>? messages,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ConversationModel(
      id: id ?? this.id,
      parentId: parentId ?? this.parentId,
      parentName: parentName ?? this.parentName,
      parentAvatarEmoji: parentAvatarEmoji ?? this.parentAvatarEmoji,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      teacherAvatarEmoji: teacherAvatarEmoji ?? this.teacherAvatarEmoji,
      teacherRoleTitle: teacherRoleTitle ?? this.teacherRoleTitle,
      childId: childId ?? this.childId,
      childName: childName ?? this.childName,
      childAvatarEmoji: childAvatarEmoji ?? this.childAvatarEmoji,
      classroomName: classroomName ?? this.classroomName,
      contextDescription: contextDescription ?? this.contextDescription,
      status: status ?? this.status,
      messages: messages ?? this.messages,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
