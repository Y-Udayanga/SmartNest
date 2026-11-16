import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth/data/models/user_role.dart';
import 'attachment_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Simulated delivery progress indicators for demonstration.
/// As per Requirement 5: Clearly identified as simulated.
enum MessageDeliveryStatus {
  sending('Sending...'),
  sent('Sent (Simulated)'),
  delivered('Delivered (Simulated)'),
  read('Read (Simulated)');

  final String label;
  const MessageDeliveryStatus(this.label);

  IconData get icon {
    switch (this) {
      case MessageDeliveryStatus.sending:
        return Icons.access_time_rounded;
      case MessageDeliveryStatus.sent:
        return Icons.check_rounded;
      case MessageDeliveryStatus.delivered:
        return Icons.done_all_rounded;
      case MessageDeliveryStatus.read:
        return Icons.done_all_rounded;
    }
  }

  Color get iconColor {
    switch (this) {
      case MessageDeliveryStatus.sending:
        return SmartNestPalette.active.textMuted;
      case MessageDeliveryStatus.sent:
        return SmartNestPalette.active.textMuted;
      case MessageDeliveryStatus.delivered:
        return AppColors.skyBlueDark;
      case MessageDeliveryStatus.read:
        return AppColors.skyBlueAccent;
    }
  }
}

/// A single message entity in the parent–teacher communication system.
/// Adheres to Requirement 5, 10, 11:
/// Stable ID, timestamps, mock delivery indicators, read status, and attachment metadata.
class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final UserRole senderRole;
  final String content;
  final DateTime timestamp;
  final MessageDeliveryStatus status;
  final bool isRead;
  final AttachmentMetadata? attachment;
  final bool isSimulatedReply;
  final bool isLocallyCreated;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.content,
    required this.timestamp,
    this.status = MessageDeliveryStatus.delivered,
    this.isRead = true,
    this.attachment,
    this.isSimulatedReply = false,
    this.isLocallyCreated = false,
  });

  ChatMessage copyWith({
    String? id,
    String? conversationId,
    String? senderId,
    String? senderName,
    UserRole? senderRole,
    String? content,
    DateTime? timestamp,
    MessageDeliveryStatus? status,
    bool? isRead,
    AttachmentMetadata? attachment,
    bool? isSimulatedReply,
    bool? isLocallyCreated,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderRole: senderRole ?? this.senderRole,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      isRead: isRead ?? this.isRead,
      attachment: attachment ?? this.attachment,
      isSimulatedReply: isSimulatedReply ?? this.isSimulatedReply,
      isLocallyCreated: isLocallyCreated ?? this.isLocallyCreated,
    );
  }

  bool isSentBy(String currentUserId, UserRole currentRole) {
    if (senderId == currentUserId) return true;
    return senderRole == currentRole;
  }
}
