import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';
import 'package:smartnest/features/communication/data/models/attachment_model.dart';
import 'package:smartnest/features/communication/data/models/conversation_model.dart';
import 'package:smartnest/features/communication/data/models/message_model.dart';
import 'package:smartnest/features/communication/data/repositories/mock_communication_repository.dart';

void main() {
  late MockCommunicationRepository repo;

  setUp(() {
    repo = MockCommunicationRepository.instance;
    repo.resetToDefault();
  });

  group('MockCommunicationRepository Unit Tests', () {
    test('Initial seeded conversations contain stable IDs and realistic mock data', () {
      final conversations = repo.allConversations;
      expect(conversations.length, greaterThanOrEqualTo(5));

      final amayaConv = repo.getConversationById('conv_amaya_nethmi');
      expect(amayaConv, isNotNull);
      expect(amayaConv!.childName, equals('Amaya Perera'));
      expect(amayaConv.teacherName, equals('Ms. Nethmi Perera'));
      expect(amayaConv.parentName, equals('Kasuni Perera'));
      expect(amayaConv.classroomName, contains('Little Explorers'));
      expect(amayaConv.messages.isNotEmpty, isTrue);

      final lastMsg = amayaConv.lastMessage;
      expect(lastMsg, isNotNull);
      expect(amayaConv.lastMessagePreview, equals(lastMsg!.content));
    });

    test('Role-Aware Filtering strictly enforces Requirement 2', () {
      // 1. Parent role: sees teachers of linked children (Amaya and Kael) + admin broadcasts
      final parentConversations = repo.getConversationsForRole(UserRole.parent);
      expect(parentConversations.length, equals(3));
      for (final conv in parentConversations) {
        final isLinked = conv.childId == 'child_1' ||
            conv.childId == 'child_2' ||
            conv.id == 'conv_admin_broadcast';
        expect(isLinked, isTrue);
      }
      expect(
        parentConversations.any((c) => c.childName == 'Liam Silva'),
        isFalse,
        reason: 'Unrelated student Liam Silva must not be exposed to Parent Kasuni',
      );

      // 2. Teacher role: sees parents of assigned students in Little Explorers (Amaya, Liam, Chloe)
      final teacherConversations = repo.getConversationsForRole(UserRole.teacher);
      expect(teacherConversations.length, equals(3));
      for (final conv in teacherConversations) {
        expect(conv.classroomName, contains('Little Explorers'));
      }
      expect(
        teacherConversations.any((c) => c.childName == 'Kael Perera'),
        isFalse,
        reason: 'Tiny Sprouts student Kael must not be exposed to Teacher Ms. Nethmi',
      );

      // 3. Admin role: only sees administrative announcements and nursery broadcasts
      final adminConversations = repo.getConversationsForRole(UserRole.admin);
      expect(adminConversations.length, equals(1));
      expect(adminConversations.first.id, equals('conv_admin_broadcast'));
    });

    test('Unread counts are strictly derived from message states (Requirement 11)', () {
      final amayaConv = repo.getConversationById('conv_amaya_nethmi')!;
      
      // For Parent viewer: the last message from teacher was unread
      final initialUnread = amayaConv.getUnreadCount(UserRole.parent);
      expect(initialUnread, equals(1));

      // Mark conversation as read
      repo.markConversationAsRead('conv_amaya_nethmi', UserRole.parent);
      final updatedConv = repo.getConversationById('conv_amaya_nethmi')!;
      expect(updatedConv.getUnreadCount(UserRole.parent), equals(0));

      // Mark conversation as unread
      repo.markConversationAsUnread('conv_amaya_nethmi', UserRole.parent);
      final unreadAgain = repo.getConversationById('conv_amaya_nethmi')!;
      expect(unreadAgain.getUnreadCount(UserRole.parent), equals(1));
    });

    test('Conversation Search matches contact name, child name, and message content (Requirement 3)', () {
      // Search by contact name
      final byContact = repo.searchConversations(
        role: UserRole.parent,
        query: 'Nethmi',
        filter: ConversationFilter.all,
      );
      expect(byContact.length, equals(1));
      expect(byContact.first.teacherName, contains('Nethmi'));

      // Search by child name
      final byChild = repo.searchConversations(
        role: UserRole.parent,
        query: 'Kael',
        filter: ConversationFilter.all,
      );
      expect(byChild.length, equals(1));
      expect(byChild.first.childName, equals('Kael Perera'));

      // Search by message content
      final byContent = repo.searchConversations(
        role: UserRole.parent,
        query: 'fingerpainting',
        filter: ConversationFilter.all,
      );
      expect(byContent.length, equals(1));
      expect(byContent.first.id, equals('conv_amaya_nethmi'));

      // Non-existent search query returns empty
      final emptyResults = repo.searchConversations(
        role: UserRole.parent,
        query: 'non_existent_query_xyz',
        filter: ConversationFilter.all,
      );
      expect(emptyResults.isEmpty, isTrue);
    });

    test('Conversation Filters (All, Unread, Recent) function accurately (Requirement 3)', () {
      // 1. All
      final allConvs = repo.searchConversations(
        role: UserRole.parent,
        query: '',
        filter: ConversationFilter.all,
      );
      expect(allConvs.length, equals(3));

      // 2. Unread filter
      final unreadConvs = repo.searchConversations(
        role: UserRole.parent,
        query: '',
        filter: ConversationFilter.unread,
      );
      expect(unreadConvs.length, equals(1));
      expect(unreadConvs.first.id, equals('conv_amaya_nethmi'));

      // 3. Recent filter
      final recentConvs = repo.searchConversations(
        role: UserRole.parent,
        query: '',
        filter: ConversationFilter.recent,
      );
      expect(recentConvs.length, equals(3));
      // First item must have the latest timestamp
      expect(
        recentConvs[0].lastMessageTime.isAfter(recentConvs[1].lastMessageTime) ||
            recentConvs[0].lastMessageTime.isAtSameMomentAs(recentConvs[1].lastMessageTime),
        isTrue,
      );
    });

    test('Sending a message validates input and updates local state (Requirement 6)', () {
      final initialConv = repo.getConversationById('conv_amaya_nethmi')!;
      final initialCount = initialConv.messages.length;

      // Empty message without attachment is rejected
      final failedMsg = repo.sendMessage(
        conversationId: 'conv_amaya_nethmi',
        content: '   ',
        senderRole: UserRole.parent,
        senderName: 'Kasuni Perera',
        senderId: 'user_parent_01',
      );
      expect(failedMsg, isNull);
      expect(repo.getConversationById('conv_amaya_nethmi')!.messages.length, equals(initialCount));

      // Valid message is added to local state
      final validMsg = repo.sendMessage(
        conversationId: 'conv_amaya_nethmi',
        content: 'Hello Ms. Nethmi, this is a local simulated message.',
        senderRole: UserRole.parent,
        senderName: 'Kasuni Perera',
        senderId: 'user_parent_01',
      );
      expect(validMsg, isNotNull);
      expect(validMsg!.content, equals('Hello Ms. Nethmi, this is a local simulated message.'));
      expect(validMsg.status, equals(MessageDeliveryStatus.sent));
      expect(validMsg.isLocallyCreated, isTrue);

      final updatedConv = repo.getConversationById('conv_amaya_nethmi')!;
      expect(updatedConv.messages.length, equals(initialCount + 1));
      expect(updatedConv.lastMessagePreview, equals(validMsg.content));
    });

    test('Sending a message with mock attachment succeeds (Requirement 7)', () {
      final demoAttachment = AttachmentMetadata.bundledDemoAttachments.first;

      final msg = repo.sendMessage(
        conversationId: 'conv_amaya_nethmi',
        content: 'Here is the permission slip.',
        attachment: demoAttachment,
        senderRole: UserRole.parent,
        senderName: 'Kasuni Perera',
        senderId: 'user_parent_01',
      );

      expect(msg, isNotNull);
      expect(msg!.attachment, isNotNull);
      expect(msg.attachment!.fileName, equals(demoAttachment.fileName));
      expect(msg.attachment!.title, equals(demoAttachment.title));
    });

    test('Simulate Teacher Reply adds curated demo response with explicit disclaimer (Requirement 8)', () {
      final conv = repo.getConversationById('conv_amaya_nethmi')!;
      final initialCount = conv.messages.length;

      final simMsg = repo.simulateReply(
        conversationId: 'conv_amaya_nethmi',
        receiverRole: UserRole.parent,
      );

      expect(simMsg, isNotNull);
      expect(simMsg!.isSimulatedReply, isTrue);
      expect(simMsg.isLocallyCreated, isTrue);
      expect(simMsg.senderRole, equals(UserRole.teacher));
      expect(simMsg.senderName, equals('Ms. Nethmi Perera'));

      final updatedConv = repo.getConversationById('conv_amaya_nethmi')!;
      expect(updatedConv.messages.length, equals(initialCount + 1));
      expect(updatedConv.lastMessage!.isSimulatedReply, isTrue);
    });

    test('Locally created messages can be deleted while seeded ones are protected (Requirement 10)', () {
      // 1. Attempt deleting seeded message: fails
      final deletedSeeded = repo.deleteLocallyCreatedMessage('conv_amaya_nethmi', 'msg_amaya_01');
      expect(deletedSeeded, isFalse);

      // 2. Add local demo message
      final newMsg = repo.sendMessage(
        conversationId: 'conv_amaya_nethmi',
        content: 'Demo message to delete',
        senderRole: UserRole.parent,
        senderName: 'Kasuni Perera',
        senderId: 'user_parent_01',
      )!;

      // 3. Delete local demo message: succeeds
      final deleted = repo.deleteLocallyCreatedMessage('conv_amaya_nethmi', newMsg.id);
      expect(deleted, isTrue);

      final convAfter = repo.getConversationById('conv_amaya_nethmi')!;
      expect(convAfter.messages.any((m) => m.id == newMsg.id), isFalse);
    });
  });
}

