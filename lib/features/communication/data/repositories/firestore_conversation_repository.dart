import '../../domain/conversation_security.dart';
import '../sources/conversation_security_ports.dart';

/// Live conversation repository.
///
/// Reads are constrained Firestore queries (`nurseryId` plus `participantUids`).
/// Creates and messages go through [ConversationCommandTransport], which must
/// be the authenticated callable. The repository never accepts a caller-supplied
/// role, nursery, participant list, or author id.
class FirestoreConversationRepository {
  FirestoreConversationRepository({
    required this._session,
    required this._conversations,
    required this._commands,
  });

  final CallerSessionSource _session;
  final ConversationQueryGateway _conversations;
  final ConversationCommandTransport _commands;

  Future<List<ScopedConversation>> listConversations({String? childId}) async {
    final caller = await _requireCaller();
    if (childId != null && !stableSecurityId.hasMatch(childId)) {
      throw const ConversationAccessDenied(
        'invalid-argument',
        'childId must be a stable identifier.',
      );
    }
    final rows = await _conversations.queryConversations(
      nurseryId: caller.nurseryId,
      participantUid: caller.uid,
      childId: childId,
    );
    return rows
        .map(ScopedConversation.fromMap)
        .where(
          (conversation) =>
              conversation.nurseryId == caller.nurseryId &&
              conversation.participantUids.contains(caller.uid),
        )
        .toList();
  }

  Future<ScopedConversation> getConversation(String conversationId) async {
    final caller = await _requireCaller();
    final data = await _conversations.getConversation(conversationId);
    if (data == null) {
      throw const ConversationAccessDenied(
        'not-found',
        'The conversation does not exist.',
      );
    }
    final conversation = ScopedConversation.fromMap(data);
    if (conversation.nurseryId != caller.nurseryId ||
        !conversation.participantUids.contains(caller.uid)) {
      throw const ConversationAccessDenied(
        'not-participant',
        'Only a permitted participant can read this thread.',
      );
    }
    return conversation;
  }

  Future<List<ScopedMessage>> listMessages(String conversationId) async {
    final caller = await _requireCaller();
    await getConversation(conversationId);
    final rows = await _conversations.queryMessages(
      conversationId: conversationId,
      nurseryId: caller.nurseryId,
      participantUid: caller.uid,
    );
    return rows
        .map(ScopedMessage.fromMap)
        .where(
          (message) =>
              message.conversationId == conversationId &&
              message.nurseryId == caller.nurseryId,
        )
        .toList();
  }

  Future<ScopedConversation> createConversation({
    required String childId,
    required String counterpartUid,
  }) async {
    final caller = await _requireCaller();
    final raw = await _commands.call('communicationCreateConversation', {
      'childId': childId,
      'counterpartUid': counterpartUid,
    });
    final conversation = ScopedConversation.fromMap(raw);
    if (conversation.nurseryId != caller.nurseryId ||
        !conversation.participantUids.contains(caller.uid) ||
        conversation.childId != childId) {
      throw const ConversationAccessDenied(
        'forbidden',
        'The created thread does not match the signed-in caller.',
      );
    }
    return conversation;
  }

  Future<ScopedMessage> sendMessage({
    required String conversationId,
    required String content,
  }) async {
    final caller = await _requireCaller();
    final raw = await _commands.call('communicationSendMessage', {
      'conversationId': conversationId,
      'content': content,
    });
    final message = ScopedMessage.fromMap(raw);
    if (message.senderUid != caller.uid ||
        message.nurseryId != caller.nurseryId ||
        message.conversationId != conversationId) {
      throw const ConversationAccessDenied(
        'forbidden',
        'The stored message identity does not match the signed-in caller.',
      );
    }
    return message;
  }

  Future<VerifiedCaller> _requireCaller() async {
    final caller = await _session.currentCaller();
    if (caller == null) {
      throw const ConversationAccessDenied(
        'unauthenticated',
        'Sign in is required before opening conversations.',
      );
    }
    return caller;
  }
}
