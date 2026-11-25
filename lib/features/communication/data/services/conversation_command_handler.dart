import '../../domain/conversation_security.dart';
import '../sources/conversation_security_ports.dart';

/// Application service shared by the callable module and local security tests.
///
/// Identity is the [VerifiedCaller] taken from the ID token. Client maps are
/// rejected when they contain a role, nursery, participant list, or sender.
class ConversationCommandHandler {
  ConversationCommandHandler({
    required this._directory,
    required this._store,
    this._policy = const ConversationAccessPolicy(),
    DateTime Function()? clock,
    String Function()? nextMessageId,
  }) : _clock = clock ?? DateTime.now,
       _nextMessageId = nextMessageId ?? _defaultMessageId;

  final ConversationSecurityDirectory _directory;
  final ConversationSecurityStore _store;
  final ConversationAccessPolicy _policy;
  final DateTime Function() _clock;
  final String Function() _nextMessageId;

  Future<ScopedConversation> create({
    required VerifiedCaller caller,
    required Map<String, dynamic> clientData,
  }) async {
    rejectUntrustedConversationFields(
      clientData,
      allowed: conversationClientCreateFields,
    );
    final childId = requiredClientId(clientData, 'childId');
    final counterpartUid = requiredClientId(clientData, 'counterpartUid');
    final context = await _loadContext(caller, childId);
    final counterpart = await _directory.getUser(counterpartUid);
    if (counterpart == null) {
      throw const ConversationAccessDenied(
        'not-found',
        'The other participant has no server user record.',
      );
    }
    final callerStaff = caller.role == 'teacher'
        ? await _directory.getStaffByAuthUid(caller.uid)
        : null;
    final counterpartStaff = caller.role == 'parent'
        ? await _directory.getStaffByAuthUid(counterpartUid)
        : null;
    final authorized = _policy.authorizeCreate(
      caller: caller,
      childId: childId,
      counterpartUid: counterpartUid,
      student: context.student,
      callerUser: context.callerUser,
      counterpartUser: counterpart,
      classroom: context.classroom,
      callerStaff: callerStaff,
      counterpartStaff: counterpartStaff,
      now: _clock().toUtc(),
    );
    final existing = await _store.getConversation(authorized.id);
    if (existing != null) {
      if (existing.nurseryId != authorized.nurseryId ||
          !_sameMembers(existing.participantUids, authorized.participantUids)) {
        throw const ConversationAccessDenied(
          'conflict',
          'A different thread already uses this conversation id.',
        );
      }
      return existing;
    }
    await _store.saveConversation(authorized);
    return authorized;
  }

  Future<List<ScopedConversation>> listConversations({
    required VerifiedCaller caller,
    String? childId,
  }) async {
    if (childId != null && !stableSecurityId.hasMatch(childId)) {
      throw const ConversationAccessDenied(
        'invalid-argument',
        'childId must be a stable identifier.',
      );
    }
    final rows = await _store.listByParticipant(
      nurseryId: caller.nurseryId,
      participantUid: caller.uid,
      childId: childId,
    );
    final visible = <ScopedConversation>[];
    for (final row in rows) {
      if (childId != null && row.childId != childId) continue;
      if (row.nurseryId != caller.nurseryId ||
          !row.participantUids.contains(caller.uid)) {
        continue;
      }
      try {
        await _authorizeStored(caller, row);
        visible.add(row);
      } on ConversationAccessDenied {
        continue;
      }
    }
    return visible;
  }

  Future<ScopedConversation> getConversation({
    required VerifiedCaller caller,
    required String conversationId,
  }) async {
    if (!stableSecurityId.hasMatch(conversationId)) {
      throw const ConversationAccessDenied(
        'invalid-argument',
        'conversationId must be a stable identifier.',
      );
    }
    final conversation = await _store.getConversation(conversationId);
    if (conversation == null) {
      throw const ConversationAccessDenied(
        'not-found',
        'The conversation does not exist.',
      );
    }
    await _authorizeStored(caller, conversation);
    return conversation;
  }

  Future<List<ScopedMessage>> listMessages({
    required VerifiedCaller caller,
    required String conversationId,
  }) async {
    await getConversation(caller: caller, conversationId: conversationId);
    return _store.listMessages(conversationId);
  }

  Future<ScopedMessage> send({
    required VerifiedCaller caller,
    required Map<String, dynamic> clientData,
  }) async {
    rejectUntrustedConversationFields(
      clientData,
      allowed: conversationClientMessageFields,
    );
    final conversationId = requiredClientId(clientData, 'conversationId');
    final content = _messageBody(clientData);
    final conversation = await getConversation(
      caller: caller,
      conversationId: conversationId,
    );
    final attachment = parseSafeAttachment(
      clientData['attachment'],
      conversationId: conversation.id,
    );
    final clientMessageId = clientData['clientMessageId'];
    final messageId = clientMessageId == null
        ? _nextMessageId()
        : _messageIdFor(caller.uid, clientMessageId);
    final existing = await _store.getMessage(conversation.id, messageId);
    if (existing != null) {
      if (existing.senderUid != caller.uid ||
          existing.body != content.trim() ||
          existing.attachment?.storagePath != attachment?.storagePath) {
        throw const ConversationAccessDenied(
          'conflict',
          'This clientMessageId was already used for a different message.',
        );
      }
      return existing;
    }
    final context = await _loadContext(caller, conversation.childId);
    final staff = caller.role == 'teacher'
        ? await _directory.getStaffByAuthUid(caller.uid)
        : null;
    final message = _policy.authorizeSend(
      caller: caller,
      conversation: conversation,
      student: context.student,
      callerUser: context.callerUser,
      classroom: context.classroom,
      callerStaff: staff,
      content: content,
      messageId: messageId,
      now: _clock().toUtc(),
      clientMessageId: clientMessageId is String ? clientMessageId : null,
      attachment: attachment,
    );
    if (message.senderUid != caller.uid) {
      throw const ConversationAccessDenied(
        'forbidden',
        'Message author must be the signed-in participant.',
      );
    }
    await _store.appendMessage(message);
    final preview = message.body.length <= 80
        ? message.body
        : message.body.substring(0, 80);
    await _store.saveConversation(
      conversation.copyWith(
        updatedAt: message.createdAt,
        lastMessagePreview: preview,
      ),
    );
    return message;
  }

  Future<MessageReadCursor> markRead({
    required VerifiedCaller caller,
    required Map<String, dynamic> clientData,
  }) async {
    rejectUntrustedConversationFields(
      clientData,
      allowed: conversationClientReadFields,
    );
    final conversationId = requiredClientId(clientData, 'conversationId');
    final messageId = requiredClientId(clientData, 'messageId');
    final conversation = await getConversation(
      caller: caller,
      conversationId: conversationId,
    );
    final message = await _store.getMessage(conversation.id, messageId);
    if (message == null || message.conversationId != conversation.id) {
      throw const ConversationAccessDenied(
        'not-found',
        'The message is not in this conversation.',
      );
    }
    final cursor = MessageReadCursor(
      conversationId: conversation.id,
      uid: caller.uid,
      lastReadMessageId: message.id,
      lastReadAt: message.createdAt,
      nurseryId: conversation.nurseryId,
    );
    await _store.saveReadCursor(cursor);
    return cursor;
  }

  Future<void> _authorizeStored(
    VerifiedCaller caller,
    ScopedConversation conversation,
  ) async {
    final context = await _loadContext(caller, conversation.childId);
    final staff = caller.role == 'teacher'
        ? await _directory.getStaffByAuthUid(caller.uid)
        : null;
    _policy.authorizeRead(
      caller: caller,
      conversation: conversation,
      student: context.student,
      callerUser: context.callerUser,
      classroom: context.classroom,
      callerStaff: staff,
    );
  }

  Future<_AccessContext> _loadContext(
    VerifiedCaller caller,
    String childId,
  ) async {
    final student = await _directory.getStudent(childId);
    if (student == null) {
      throw const ConversationAccessDenied(
        'not-found',
        'The student record was not found.',
      );
    }
    final classroom = await _directory.getClassroom(student.classroomId);
    if (classroom == null) {
      throw const ConversationAccessDenied(
        'not-found',
        'The student classroom was not found.',
      );
    }
    final callerUser = await _directory.getUser(caller.uid);
    if (callerUser == null) {
      throw const ConversationAccessDenied(
        'forbidden',
        'The signed-in user has no server profile.',
      );
    }
    return _AccessContext(
      student: student,
      classroom: classroom,
      callerUser: callerUser,
    );
  }
}

class _AccessContext {
  const _AccessContext({
    required this.student,
    required this.classroom,
    required this.callerUser,
  });

  final StudentSecurityRecord student;
  final ClassroomSecurityRecord classroom;
  final UserSecurityRecord callerUser;
}

String _messageBody(Map<String, dynamic> data) {
  final body = data['body'];
  final content = data['content'];
  if (body != null && content != null && body != content) {
    throw const ConversationAccessDenied(
      'invalid-argument',
      'body and content must match.',
    );
  }
  final value = body ?? content;
  if (value is! String) {
    throw const ConversationAccessDenied(
      'invalid-argument',
      'body must be text.',
    );
  }
  return value;
}

String _messageIdFor(String senderUid, Object? clientMessageId) {
  if (clientMessageId is! String ||
      !stableSecurityId.hasMatch(clientMessageId)) {
    throw const ConversationAccessDenied(
      'invalid-argument',
      'clientMessageId must be a stable identifier.',
    );
  }
  return 'm_${senderUid}_$clientMessageId';
}

bool _sameMembers(List<String> left, List<String> right) {
  if (left.length != right.length) return false;
  final a = [...left]..sort();
  final b = [...right]..sort();
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

int _messageSequence = 0;

String _defaultMessageId() {
  _messageSequence += 1;
  return 'msg_${DateTime.now().toUtc().microsecondsSinceEpoch}_$_messageSequence';
}
