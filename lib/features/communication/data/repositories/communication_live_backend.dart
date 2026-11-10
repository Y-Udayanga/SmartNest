import 'package:cloud_firestore/cloud_firestore.dart';

import '../sources/cloud_firestore_conversation_gateway.dart';
import '../sources/conversation_security_ports.dart';
import 'firestore_conversation_repository.dart';

/// Composition root for live conversation access.
///
/// [commands] must call the authenticated `communicationCreateConversation`
/// and `communicationSendMessage` functions. This module does not write
/// conversation documents with the client SDK.
class CommunicationLiveBackend {
  static FirestoreConversationRepository firebase({
    required ConversationCommandTransport commands,
    required Future<Map<String, dynamic>?> Function() readClaims,
    FirebaseFirestore? firestore,
  }) {
    return FirestoreConversationRepository(
      session: AuthClaimsCallerSession(readClaims),
      conversations: CloudFirestoreConversationGateway(firestore: firestore),
      commands: commands,
    );
  }
}
