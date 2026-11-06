import 'package:flutter/foundation.dart';
import '../../../auth/data/models/user_role.dart';
import '../models/attachment_model.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';

/// Clean, in-memory communication repository for SmartNest.
/// Implements Requirements 1, 2, 3, 6, 8, 10, 11:
/// - Manages role-aware fictional conversations between parents, teachers, and admins.
/// - In-memory state with stable IDs, timestamps, and reactive ChangeNotifier notifications.
/// - Unread counts strictly derived from message states.
/// - Local simulated message delivery and curated demo responses.
class MockCommunicationRepository extends ChangeNotifier {
  static final MockCommunicationRepository instance =
      MockCommunicationRepository._internal();

  MockCommunicationRepository._internal() {
    _initSeededConversations();
  }

  final List<ConversationModel> _conversations = [];

  List<ConversationModel> get allConversations =>
      List.unmodifiable(_conversations);

  /// Seeds realistic fictional demonstration conversations.
  void _initSeededConversations() {
    _conversations.clear();

    final now = DateTime.now();
    final todayMorning = DateTime(now.year, now.month, now.day, 8, 30);
    final yesterdayAfternoon =
        now.subtract(const Duration(days: 1)).copyWith(hour: 14, minute: 15);
    final twoDaysAgo =
        now.subtract(const Duration(days: 2)).copyWith(hour: 9, minute: 45);

    // Conversation 1: Amaya Perera & Ms. Nethmi Perera (Little Explorers)
    final convAmaya = ConversationModel(
      id: 'conv_amaya_nethmi',
      parentId: 'user_parent_01',
      parentName: 'Kasuni Perera',
      parentAvatarEmoji: '👩‍👧',
      teacherId: 'teacher_1',
      teacherName: 'Ms. Nethmi Perera',
      teacherAvatarEmoji: '👩‍🏫',
      teacherRoleTitle: 'Lead Teacher • Little Explorers',
      childId: 'child_1',
      childName: 'Amaya Perera',
      childAvatarEmoji: '👧',
      classroomName: 'Little Explorers (Room 102)',
      contextDescription:
          'Direct classroom channel between Lead Teacher Ms. Nethmi and Amaya\'s parents for daily activity updates, dietary notes, and early learning milestones.',
      status: ConversationStatus.active,
      createdAt: twoDaysAgo.subtract(const Duration(days: 14)),
      updatedAt: todayMorning.add(const Duration(hours: 2, minutes: 10)),
      messages: [
        ChatMessage(
          id: 'msg_amaya_01',
          conversationId: 'conv_amaya_nethmi',
          senderId: 'user_parent_01',
          senderName: 'Kasuni Perera',
          senderRole: UserRole.parent,
          content:
              'Good morning Ms. Nethmi! Just letting you know Amaya drank her milk well and has her sunhat in her bag for outdoor garden discovery.',
          timestamp: twoDaysAgo,
          status: MessageDeliveryStatus.read,
          isRead: true,
        ),
        ChatMessage(
          id: 'msg_amaya_02',
          conversationId: 'conv_amaya_nethmi',
          senderId: 'teacher_1',
          senderName: 'Ms. Nethmi Perera',
          senderRole: UserRole.teacher,
          content:
              'Good morning Mrs. Perera! Wonderful to hear. We have planned pastel sensory painting first thing after circle time.',
          timestamp: twoDaysAgo.add(const Duration(minutes: 25)),
          status: MessageDeliveryStatus.read,
          isRead: true,
        ),
        ChatMessage(
          id: 'msg_amaya_03',
          conversationId: 'conv_amaya_nethmi',
          senderId: 'teacher_1',
          senderName: 'Ms. Nethmi Perera',
          senderRole: UserRole.teacher,
          content:
              'Amaya had such a happy time mixing colors today! Here is a lovely photo from our fingerpainting corner.',
          timestamp: yesterdayAfternoon,
          status: MessageDeliveryStatus.read,
          isRead: true,
          attachment: AttachmentMetadata.bundledDemoAttachments[0], // Sensory Art Painting
        ),
        ChatMessage(
          id: 'msg_amaya_04',
          conversationId: 'conv_amaya_nethmi',
          senderId: 'user_parent_01',
          senderName: 'Kasuni Perera',
          senderRole: UserRole.parent,
          content:
              'Oh that is wonderful! Thank you so much for sharing. Could you please remind her to wear her cardigan before afternoon nap? The weather seems breezy.',
          timestamp: todayMorning,
          status: MessageDeliveryStatus.delivered,
          isRead: true,
        ),
        ChatMessage(
          id: 'msg_amaya_05',
          conversationId: 'conv_amaya_nethmi',
          senderId: 'teacher_1',
          senderName: 'Ms. Nethmi Perera',
          senderRole: UserRole.teacher,
          content:
              'Will do! She is currently enjoying story time with puppet characters and smiling brightly.',
          timestamp: todayMorning.add(const Duration(minutes: 40)),
          status: MessageDeliveryStatus.delivered,
          isRead: false, // Unread for parent!
        ),
      ],
    );

    // Conversation 2: Kael Perera & Ms. Sarah Fernando (Tiny Sprouts)
    final convKael = ConversationModel(
      id: 'conv_kael_sarah',
      parentId: 'user_parent_01',
      parentName: 'Kasuni Perera',
      parentAvatarEmoji: '👩‍👧',
      teacherId: 'teacher_2',
      teacherName: 'Ms. Sarah Fernando',
      teacherAvatarEmoji: '👩‍🏫',
      teacherRoleTitle: 'Lead Teacher • Tiny Sprouts',
      childId: 'child_2',
      childName: 'Kael Perera',
      childAvatarEmoji: '👦',
      classroomName: 'Tiny Sprouts (Room 101)',
      contextDescription:
          'Toddler care communication channel for Kael\'s sensory exploration, motor milestones, and feeding routines.',
      status: ConversationStatus.active,
      createdAt: twoDaysAgo.subtract(const Duration(days: 7)),
      updatedAt: yesterdayAfternoon.add(const Duration(hours: 1)),
      messages: [
        ChatMessage(
          id: 'msg_kael_01',
          conversationId: 'conv_kael_sarah',
          senderId: 'user_parent_01',
          senderName: 'Kasuni Perera',
          senderRole: UserRole.parent,
          content:
              'Hi Ms. Sarah, Kael woke up a bit early today. He might need an earlier quiet rest around 11:30 AM if possible.',
          timestamp: yesterdayAfternoon.subtract(const Duration(hours: 3)),
          status: MessageDeliveryStatus.read,
          isRead: true,
        ),
        ChatMessage(
          id: 'msg_kael_02',
          conversationId: 'conv_kael_sarah',
          senderId: 'teacher_2',
          senderName: 'Ms. Sarah Fernando',
          senderRole: UserRole.teacher,
          content:
              'Thank you for the heads up, Mrs. Perera! He rested peacefully on his cot with his favorite bear cushion. Also attaching our Water Play schedule for this Friday.',
          timestamp: yesterdayAfternoon,
          status: MessageDeliveryStatus.delivered,
          isRead: true,
          attachment: AttachmentMetadata.bundledDemoAttachments[4], // Water play notice
        ),
      ],
    );

    // Conversation 3: Liam Silva & Ms. Nethmi Perera (Little Explorers)
    final convLiam = ConversationModel(
      id: 'conv_liam_nethmi',
      parentId: 'user_parent_02',
      parentName: 'Nuwan Silva',
      parentAvatarEmoji: '👨',
      teacherId: 'teacher_1',
      teacherName: 'Ms. Nethmi Perera',
      teacherAvatarEmoji: '👩‍🏫',
      teacherRoleTitle: 'Lead Teacher • Little Explorers',
      childId: 'child_3',
      childName: 'Liam Silva',
      childAvatarEmoji: '👦',
      classroomName: 'Little Explorers (Room 102)',
      contextDescription:
          'Direct parent communication for Liam\'s classroom attendance and speech progress.',
      status: ConversationStatus.active,
      createdAt: twoDaysAgo.subtract(const Duration(days: 5)),
      updatedAt: todayMorning.subtract(const Duration(minutes: 30)),
      messages: [
        ChatMessage(
          id: 'msg_liam_01',
          conversationId: 'conv_liam_nethmi',
          senderId: 'user_parent_02',
          senderName: 'Nuwan Silva',
          senderRole: UserRole.parent,
          content:
              'Hello Ms. Nethmi, Liam was coughing slightly last night so we kept him home for safety. Will update you by noon.',
          timestamp: todayMorning.subtract(const Duration(minutes: 30)),
          status: MessageDeliveryStatus.delivered,
          isRead: false, // Unread for teacher!
        ),
      ],
    );

    // Conversation 4: Chloe Fernando & Ms. Nethmi Perera (Little Explorers)
    final convChloe = ConversationModel(
      id: 'conv_chloe_nethmi',
      parentId: 'user_parent_03',
      parentName: 'Dilini Fernando',
      parentAvatarEmoji: '👩',
      teacherId: 'teacher_1',
      teacherName: 'Ms. Nethmi Perera',
      teacherAvatarEmoji: '👩‍🏫',
      teacherRoleTitle: 'Lead Teacher • Little Explorers',
      childId: 'child_4',
      childName: 'Chloe Fernando',
      childAvatarEmoji: '👧',
      classroomName: 'Little Explorers (Room 102)',
      contextDescription:
          'Classroom coordination for Chloe\'s interactive learning activities.',
      status: ConversationStatus.active,
      createdAt: twoDaysAgo.subtract(const Duration(days: 10)),
      updatedAt: twoDaysAgo,
      messages: [
        ChatMessage(
          id: 'msg_chloe_01',
          conversationId: 'conv_chloe_nethmi',
          senderId: 'user_parent_03',
          senderName: 'Dilini Fernando',
          senderRole: UserRole.parent,
          content:
              'Ms. Nethmi, does Chloe need any special apron for tomorrow\'s clay sculpting workshop?',
          timestamp: twoDaysAgo.subtract(const Duration(hours: 2)),
          status: MessageDeliveryStatus.read,
          isRead: true,
        ),
        ChatMessage(
          id: 'msg_chloe_02',
          conversationId: 'conv_chloe_nethmi',
          senderId: 'teacher_1',
          senderName: 'Ms. Nethmi Perera',
          senderRole: UserRole.teacher,
          content:
              'No need, Mrs. Fernando! SmartNest provides wipeable smocks for all students during sensory pottery.',
          timestamp: twoDaysAgo,
          status: MessageDeliveryStatus.read,
          isRead: true,
        ),
      ],
    );

    // Conversation 5: Administrative Notice & Preschool Coordination (Admin Channel)
    final convAdmin = ConversationModel(
      id: 'conv_admin_broadcast',
      parentId: 'user_parent_01',
      parentName: 'SmartNest Administration',
      parentAvatarEmoji: '🏛️',
      teacherId: 'user_admin_01',
      teacherName: 'Dr. Sarah Jenkins',
      teacherAvatarEmoji: '🏛️',
      teacherRoleTitle: 'Preschool Administrator',
      childId: 'all_students',
      childName: 'Whole Preschool Community',
      childAvatarEmoji: '🏫',
      classroomName: 'Preschool Central Office',
      contextDescription:
          'Official administrative announcements, nursery schedules, seasonal closures, and facility updates from SmartNest leadership.',
      status: ConversationStatus.active,
      createdAt: twoDaysAgo.subtract(const Duration(days: 20)),
      updatedAt: twoDaysAgo.add(const Duration(hours: 4)),
      messages: [
        ChatMessage(
          id: 'msg_admin_01',
          conversationId: 'conv_admin_broadcast',
          senderId: 'user_admin_01',
          senderName: 'Dr. Sarah Jenkins',
          senderRole: UserRole.admin,
          content:
              'Reminder: Term break schedule and Botanical Garden visit consent slips have been issued. Please review attached guidelines.',
          timestamp: twoDaysAgo.add(const Duration(hours: 4)),
          status: MessageDeliveryStatus.delivered,
          isRead: true,
          attachment: AttachmentMetadata.bundledDemoAttachments[2], // Field trip permission slip
        ),
      ],
    );

    _conversations.addAll([
      convAmaya,
      convKael,
      convLiam,
      convChloe,
      convAdmin,
    ]);
  }

  /// Resets repository to default seeded mock state (useful for test isolation).
  void resetToDefault() {
    _initSeededConversations();
    notifyListeners();
  }

  /// Returns role-aware conversations strictly following Requirement 2:
  /// - Parent: conversations with teachers assigned to their linked children.
  /// - Teacher: conversations with parents of assigned students.
  /// - Admin: administrative conversations only.
  List<ConversationModel> getConversationsForRole(UserRole role) {
    switch (role) {
      case UserRole.parent:
        // Linked children for demo parent: 'child_1' (Amaya), 'child_2' (Kael)
        // Also allow administrative notices
        return _conversations.where((conv) {
          return conv.childId == 'child_1' ||
              conv.childId == 'child_2' ||
              conv.id == 'conv_admin_broadcast';
        }).toList();

      case UserRole.teacher:
        // Teacher (Ms. Nethmi) is assigned to Little Explorers (child_1, child_3, child_4)
        return _conversations.where((conv) {
          return conv.classroomName.contains('Little Explorers') ||
              conv.teacherId == 'teacher_1';
        }).toList();

      case UserRole.admin:
        // Admin only sees administrative channels or nursery-wide operations
        return _conversations.where((conv) {
          return conv.id == 'conv_admin_broadcast' ||
              conv.teacherId == 'user_admin_01';
        }).toList();
    }
  }

  /// Search and filter conversations according to Requirement 3:
  /// Supports contact name, child name, relevant conversation text, and
  /// filters: All, Unread, Recent.
  List<ConversationModel> searchConversations({
    required UserRole role,
    required String query,
    required ConversationFilter filter,
  }) {
    final roleConversations = getConversationsForRole(role);
    final cleanQuery = query.trim().toLowerCase();

    // 1. Apply search filter
    final searched = roleConversations.where((conv) {
      if (cleanQuery.isEmpty) return true;

      final contactName = conv.getContactName(role).toLowerCase();
      final childName = conv.childName.toLowerCase();
      final classroomName = conv.classroomName.toLowerCase();

      // Check contact and child names
      if (contactName.contains(cleanQuery) ||
          childName.contains(cleanQuery) ||
          classroomName.contains(cleanQuery)) {
        return true;
      }

      // Check relevant message contents
      for (final msg in conv.messages) {
        if (msg.content.toLowerCase().contains(cleanQuery)) {
          return true;
        }
        if (msg.attachment != null &&
            msg.attachment!.title.toLowerCase().contains(cleanQuery)) {
          return true;
        }
      }

      return false;
    }).toList();

    // 2. Apply status filter
    List<ConversationModel> filtered;
    switch (filter) {
      case ConversationFilter.all:
        filtered = searched;
        break;
      case ConversationFilter.unread:
        filtered = searched
            .where((conv) => conv.getUnreadCount(role) > 0)
            .toList();
        break;
      case ConversationFilter.recent:
        filtered = List<ConversationModel>.from(searched);
        filtered.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
        break;
    }

    return filtered;
  }

  /// Retrieves a specific conversation by ID.
  ConversationModel? getConversationById(String id) {
    try {
      return _conversations.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Sends a local message into the conversation (Requirement 6).
  /// Validates input, updates conversation preview and timestamps,
  /// and does NOT transmit messages externally.
  ChatMessage? sendMessage({
    required String conversationId,
    required String content,
    AttachmentMetadata? attachment,
    required UserRole senderRole,
    required String senderName,
    required String senderId,
  }) {
    final trimmed = content.trim();
    if (trimmed.isEmpty && attachment == null) {
      return null; // Input validation
    }

    final convIndex = _conversations.indexWhere((c) => c.id == conversationId);
    if (convIndex == -1) return null;

    final conversation = _conversations[convIndex];
    final now = DateTime.now();
    final messageId = 'msg_local_${now.millisecondsSinceEpoch}';

    final newMessage = ChatMessage(
      id: messageId,
      conversationId: conversationId,
      senderId: senderId,
      senderName: senderName,
      senderRole: senderRole,
      content: trimmed,
      timestamp: now,
      status: MessageDeliveryStatus.sent,
      isRead: false,
      attachment: attachment,
      isLocallyCreated: true,
    );

    final updatedMessages = List<ChatMessage>.from(conversation.messages)
      ..add(newMessage);

    _conversations[convIndex] = conversation.copyWith(
      messages: updatedMessages,
      updatedAt: now,
    );

    notifyListeners();

    // Simulate micro-progression to 'delivered' status locally for realistic demonstration
    Future.delayed(const Duration(milliseconds: 600), () {
      final idx = _conversations.indexWhere((c) => c.id == conversationId);
      if (idx != -1) {
        final currentMsgs = _conversations[idx].messages;
        final msgIdx = currentMsgs.indexWhere((m) => m.id == messageId);
        if (msgIdx != -1) {
          final updatedMsg = currentMsgs[msgIdx]
              .copyWith(status: MessageDeliveryStatus.delivered);
          final msgs = List<ChatMessage>.from(currentMsgs);
          msgs[msgIdx] = updatedMsg;
          _conversations[idx] = _conversations[idx].copyWith(messages: msgs);
          notifyListeners();
        }
      }
    });

    return newMessage;
  }

  /// Simulates a teacher or parent reply in development/demo mode (Requirement 8).
  /// Uses curated sample replies and clearly marks the message as simulated.
  ChatMessage? simulateReply({
    required String conversationId,
    required UserRole receiverRole,
    String? customReply,
  }) {
    final convIndex = _conversations.indexWhere((c) => c.id == conversationId);
    if (convIndex == -1) return null;

    final conversation = _conversations[convIndex];
    final now = DateTime.now();
    final messageId = 'msg_sim_${now.millisecondsSinceEpoch}';

    // Determine who replies
    final bool isTeacherReplying = receiverRole == UserRole.parent;
    final senderRole =
        isTeacherReplying ? UserRole.teacher : UserRole.parent;
    final senderName =
        isTeacherReplying ? conversation.teacherName : conversation.parentName;
    final senderId =
        isTeacherReplying ? conversation.teacherId : conversation.parentId;

    // Curated realistic demo replies (Requirement 8)
    final teacherReplies = [
      'Thank you for the update! Amaya had a delightful afternoon with block building and finished all her snacks.',
      'Noted with thanks! We will ensure her cardigan is kept handy in her labeled cubby.',
      'She was very proud showing her pastel drawing in group circle today! 🎨',
      'Everything went smoothly today! She participated enthusiastically during our singing session.',
      'Thank you for letting us know. The classroom assistant and I will monitor her comfortably.',
    ];

    final parentReplies = [
      'Thank you so much for the helpful update! We really appreciate the care you give.',
      'Wonderful to hear! Amaya was talking all about circle time this morning.',
      'Understood, thank you Ms. Nethmi! We will bring her labeled boots tomorrow.',
    ];

    final replyPool = isTeacherReplying ? teacherReplies : parentReplies;
    final replyIndex = conversation.messages.length % replyPool.length;
    final text = customReply ?? replyPool[replyIndex];

    final simulatedMessage = ChatMessage(
      id: messageId,
      conversationId: conversationId,
      senderId: senderId,
      senderName: senderName,
      senderRole: senderRole,
      content: text,
      timestamp: now,
      status: MessageDeliveryStatus.delivered,
      isRead: false,
      isSimulatedReply: true,
      isLocallyCreated: true,
    );

    final updatedMessages = List<ChatMessage>.from(conversation.messages)
      ..add(simulatedMessage);

    _conversations[convIndex] = conversation.copyWith(
      messages: updatedMessages,
      updatedAt: now,
    );

    notifyListeners();
    return simulatedMessage;
  }

  /// Marks all unread messages in the conversation as read for the viewer (Requirement 10).
  void markConversationAsRead(String conversationId, UserRole viewerRole) {
    final convIndex = _conversations.indexWhere((c) => c.id == conversationId);
    if (convIndex == -1) return;

    final conversation = _conversations[convIndex];
    bool changed = false;

    final updatedMessages = conversation.messages.map((msg) {
      if (msg.senderRole != viewerRole && !msg.isRead) {
        changed = true;
        return msg.copyWith(
          isRead: true,
          status: MessageDeliveryStatus.read,
        );
      }
      return msg;
    }).toList();

    if (changed) {
      _conversations[convIndex] =
          conversation.copyWith(messages: updatedMessages);
      notifyListeners();
    }
  }

  /// Marks the conversation as unread by setting the latest message as unread.
  void markConversationAsUnread(String conversationId, UserRole viewerRole) {
    final convIndex = _conversations.indexWhere((c) => c.id == conversationId);
    if (convIndex == -1) return;

    final conversation = _conversations[convIndex];
    if (conversation.messages.isEmpty) return;

    final updatedMessages = List<ChatMessage>.from(conversation.messages);
    final lastIdx = updatedMessages.length - 1;
    updatedMessages[lastIdx] = updatedMessages[lastIdx].copyWith(isRead: false);

    _conversations[convIndex] =
        conversation.copyWith(messages: updatedMessages);
    notifyListeners();
  }

  /// Deletes a locally created demo message with confirmation (Requirement 10).
  /// Strictly avoids false claims: clarifies deletion is local only.
  bool deleteLocallyCreatedMessage(String conversationId, String messageId) {
    final convIndex = _conversations.indexWhere((c) => c.id == conversationId);
    if (convIndex == -1) return false;

    final conversation = _conversations[convIndex];
    final message =
        conversation.messages.where((m) => m.id == messageId).firstOrNull;

    // Only locally created or demo messages can be removed
    if (message == null || !message.isLocallyCreated) {
      return false;
    }

    final updatedMessages = conversation.messages
        .where((m) => m.id != messageId)
        .toList();

    _conversations[convIndex] =
        conversation.copyWith(messages: updatedMessages);
    notifyListeners();
    return true;
  }

  /// Total unread messages across all relevant conversations for the user's role.
  int getTotalUnreadCount(UserRole role) {
    final convs = getConversationsForRole(role);
    int total = 0;
    for (final c in convs) {
      total += c.getUnreadCount(role);
    }
    return total;
  }
}

