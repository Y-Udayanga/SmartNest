// SPDX-License-Identifier: MIT

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smartnest/features/communication/data/repositories/firestore_announcement_repository.dart';
import 'package:smartnest/features/communication/data/repositories/firestore_conversation_repository.dart';
import 'package:smartnest/features/communication/data/sources/announcement_security_ports.dart';
import 'package:smartnest/features/communication/data/sources/cloud_firestore_announcement_gateway.dart';
import 'package:smartnest/features/communication/data/sources/cloud_firestore_conversation_gateway.dart';
import 'package:smartnest/features/communication/data/sources/conversation_security_ports.dart';

/// Composition root for live communication features.
///
/// [commands] must call the authenticated cloud functions or publication service.
/// This module does not write privileged documents directly with the client SDK.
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

  static FirestoreAnnouncementRepository announcements({
    required AnnouncementCommandTransport commands,
    required AnnouncementDirectoryPort directory,
    required Future<Map<String, dynamic>?> Function() readClaims,
    FirebaseFirestore? firestore,
  }) {
    return FirestoreAnnouncementRepository(
      session: AuthClaimsCallerSession(readClaims),
      store: CloudFirestoreAnnouncementGateway(firestore: firestore),
      directory: directory,
      commands: commands,
    );
  }
}
