import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/conversation_security.dart';
import 'conversation_security_ports.dart';

/// Live Firestore reads for `conversations/{id}/messages` and read cursors.
///
/// Writes are rejected here. Membership-checked callables own message and
/// cursor documents so the client cannot choose `senderUid`.
class FirestoreConversationMessageStore implements ConversationSecurityStore {
  FirestoreConversationMessageStore({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  UnsupportedError get _writeBlocked => UnsupportedError(
    'Message writes must use the authenticated communication callable.',
  );

  @override
  Future<void> appendMessage(ScopedMessage message) {
    throw _writeBlocked;
  }

  @override
  Future<ScopedConversation?> getConversation(String id) async {
    final doc = await _firestore.collection('conversations').doc(id).get();
    if (!doc.exists || doc.data() == null) return null;
    return ScopedConversation.fromMap({'id': doc.id, ...doc.data()!});
  }

  @override
  Future<ScopedMessage?> getMessage(
    String conversationId,
    String messageId,
  ) async {
    final doc = await _messages(conversationId).doc(messageId).get();
    if (!doc.exists || doc.data() == null) return null;
    return ScopedMessage.fromMap({'id': doc.id, ...doc.data()!});
  }

  @override
  Future<MessageReadCursor?> getReadCursor(
    String conversationId,
    String uid,
  ) async {
    final doc = await _firestore
        .collection('conversations')
        .doc(conversationId)
        .collection('read_cursors')
        .doc(uid)
        .get();
    if (!doc.exists || doc.data() == null) return null;
    final data = doc.data()!;
    return MessageReadCursor(
      conversationId: conversationId,
      uid: uid,
      lastReadMessageId: data['lastReadMessageId'] as String? ?? '',
      lastReadAt: readSecurityTimestamp(data['lastReadAt']),
      nurseryId: data['nurseryId'] as String? ?? '',
    );
  }

  @override
  Future<List<ScopedConversation>> listByParticipant({
    required String nurseryId,
    required String participantUid,
    String? childId,
  }) {
    throw _writeBlocked;
  }

  @override
  Future<List<ScopedMessage>> listMessages(String conversationId) async {
    final snapshot = await _messages(conversationId)
        .orderBy('createdAt')
        .orderBy(FieldPath.documentId)
        .get();
    return snapshot.docs
        .map((doc) => ScopedMessage.fromMap({'id': doc.id, ...doc.data()}))
        .toList();
  }

  @override
  Future<List<ScopedMessage>> olderMessages({
    required String conversationId,
    required int limit,
    required DateTime createdAt,
    required String messageId,
  }) async {
    final snapshot = await _messages(conversationId)
        .orderBy('createdAt', descending: true)
        .orderBy(FieldPath.documentId, descending: true)
        .startAfter([Timestamp.fromDate(createdAt.toUtc()), messageId])
        .limit(limit)
        .get();
    final page = snapshot.docs
        .map((doc) => ScopedMessage.fromMap({'id': doc.id, ...doc.data()}))
        .toList();
    page.sort(compareMessageDocs);
    return page;
  }

  @override
  Future<void> saveConversation(ScopedConversation conversation) {
    throw _writeBlocked;
  }

  @override
  Future<void> saveReadCursor(MessageReadCursor cursor) {
    throw _writeBlocked;
  }

  @override
  Stream<List<ScopedMessage>> watchLatest({
    required String conversationId,
    required int limit,
  }) {
    return _messages(conversationId)
        .orderBy('createdAt', descending: true)
        .orderBy(FieldPath.documentId, descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
          final page = snapshot.docs
              .map(
                (doc) => ScopedMessage.fromMap({'id': doc.id, ...doc.data()}),
              )
              .toList();
          page.sort(compareMessageDocs);
          return page;
        });
  }

  CollectionReference<Map<String, dynamic>> _messages(String conversationId) {
    return _firestore
        .collection('conversations')
        .doc(conversationId)
        .collection('messages');
  }
}

int compareMessageDocs(ScopedMessage a, ScopedMessage b) {
  final time = a.createdAt.compareTo(b.createdAt);
  if (time != 0) return time;
  return a.id.compareTo(b.id);
}
