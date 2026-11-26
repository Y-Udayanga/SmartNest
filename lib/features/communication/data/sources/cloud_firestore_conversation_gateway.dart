import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/conversation_security.dart';
import 'conversation_security_ports.dart';

/// Firestore adapter for scoped conversation reads.
///
/// Security rules remain the enforcement point for direct client access.
/// This gateway still refuses to issue a collection read that is not limited
/// to one nursery and one participant UID.
class CloudFirestoreConversationGateway implements ConversationQueryGateway {
  CloudFirestoreConversationGateway({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Future<List<Map<String, dynamic>>> queryConversations({
    required String nurseryId,
    required String participantUid,
    String? childId,
  }) async {
    Query<Map<String, dynamic>> query = _firestore
        .collection('conversations')
        .where('nurseryId', isEqualTo: nurseryId)
        .where('participantUids', arrayContains: participantUid);
    if (childId != null && childId.isNotEmpty) {
      query = query.where('childId', isEqualTo: childId);
    }
    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => <String, dynamic>{'id': doc.id, ...doc.data()})
        .toList();
  }

  @override
  Future<Map<String, dynamic>?> getConversation(String id) async {
    final doc = await _firestore.collection('conversations').doc(id).get();
    if (!doc.exists) return null;
    return <String, dynamic>{'id': doc.id, ...?doc.data()};
  }

  @override
  Future<List<Map<String, dynamic>>> queryMessages({
    required String conversationId,
    required String nurseryId,
    required String participantUid,
  }) async {
    final conversation = await getConversation(conversationId);
    final participants = conversation?['participantUids'];
    final allowed =
        participants is List &&
        participants.map((item) => item.toString()).contains(participantUid);
    if (conversation == null ||
        conversation['nurseryId'] != nurseryId ||
        !allowed) {
      throw const ConversationAccessDenied(
        'not-participant',
        'Messages are available only to participants in this nursery.',
      );
    }
    final snapshot = await _firestore
        .collection('conversations')
        .doc(conversationId)
        .collection('messages')
        .orderBy('createdAt')
        .get();
    return snapshot.docs
        .map((doc) => <String, dynamic>{'id': doc.id, ...doc.data()})
        .toList();
  }
}
