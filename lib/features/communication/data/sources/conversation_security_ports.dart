import '../../domain/conversation_security.dart';

/// Server-owned student, user, staff, and classroom records.
///
/// There is no contacts directory. Callers address a child and one
/// counterpart; membership is resolved from these records.
abstract class ConversationSecurityDirectory {
  Future<StudentSecurityRecord?> getStudent(String studentId);

  Future<UserSecurityRecord?> getUser(String uid);

  Future<StaffSecurityRecord?> getStaffByAuthUid(String authUid);

  Future<ClassroomSecurityRecord?> getClassroom(String classroomId);
}

abstract class ConversationSecurityStore {
  Future<ScopedConversation?> getConversation(String id);

  Future<void> saveConversation(ScopedConversation conversation);

  Future<List<ScopedConversation>> listByParticipant({
    required String nurseryId,
    required String participantUid,
    String? childId,
  });

  Future<void> appendMessage(ScopedMessage message);

  Future<ScopedMessage?> getMessage(String conversationId, String messageId);

  Future<List<ScopedMessage>> listMessages(String conversationId);

  Future<List<ScopedMessage>> olderMessages({
    required String conversationId,
    required int limit,
    required DateTime createdAt,
    required String messageId,
  });

  Stream<List<ScopedMessage>> watchLatest({
    required String conversationId,
    required int limit,
  });

  Future<MessageReadCursor?> getReadCursor(String conversationId, String uid);

  Future<void> saveReadCursor(MessageReadCursor cursor);
}

/// Authenticated callable boundary used by the Flutter repository.
///
/// The client payload must not carry role, nursery, or author identity.
/// The implementation reads the caller from the verified ID token.
abstract class ConversationCommandTransport {
  Future<Map<String, dynamic>> call(String name, Map<String, dynamic> data);
}

abstract class CallerSessionSource {
  Future<VerifiedCaller?> currentCaller();
}

class AuthClaimsCallerSession implements CallerSessionSource {
  AuthClaimsCallerSession(this.readClaims);

  final Future<Map<String, dynamic>?> Function() readClaims;

  @override
  Future<VerifiedCaller?> currentCaller() async {
    final claims = await readClaims();
    if (claims == null) return null;
    return VerifiedCaller.fromTokenClaims(claims);
  }
}

/// Read API for `conversations/{id}`. Implementations must scope every query
/// by nursery and participant. They do not expose an unfiltered collection read.
abstract class ConversationQueryGateway {
  Future<List<Map<String, dynamic>>> queryConversations({
    required String nurseryId,
    required String participantUid,
    String? childId,
  });

  Future<Map<String, dynamic>?> getConversation(String id);

  Future<List<Map<String, dynamic>>> queryMessages({
    required String conversationId,
    required String nurseryId,
    required String participantUid,
  });
}
