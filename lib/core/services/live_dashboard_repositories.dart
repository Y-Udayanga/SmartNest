import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../features/auth/data/repositories/auth_repository.dart';
import '../../features/communication/data/repositories/firestore_conversation_repository.dart';
import '../../features/communication/data/repositories/firestore_notification_repository.dart';
import '../../features/communication/data/sources/cloud_firestore_conversation_gateway.dart';
import '../../features/communication/data/sources/cloud_firestore_notification_gateway.dart';
import '../../features/communication/data/sources/conversation_security_ports.dart';
import '../../features/communication/data/services/conversation_message_feed.dart';
import '../../features/communication/data/sources/firestore_conversation_message_store.dart';

CallerSessionSource firebaseDashboardCaller() =>
    AuthClaimsCallerSession(() async {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return null;
      final token = await user.getIdTokenResult();
      final claims = Map<String, dynamic>.from(token.claims ?? const {});
      claims['uid'] = user.uid;

      final profile = AuthRepositoryProvider.instance.currentUser;
      if ((claims['role'] == null || claims['role'] == '') && profile != null) {
        claims['role'] = profile.role.id;
      }
      if ((claims['nurseryId'] == null || claims['nurseryId'] == '') &&
          profile != null) {
        claims['nurseryId'] = profile.nurseryId;
      }

      if (claims['role'] == null ||
          claims['role'] == '' ||
          claims['nurseryId'] == null ||
          claims['nurseryId'] == '') {
        try {
          final doc = await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();
          final data = doc.data();
          if (data != null) {
            claims['role'] ??= data['role'];
            claims['nurseryId'] ??= data['nurseryId'];
          }
        } catch (_) {}
      }

      claims['role'] ??= 'parent';
      claims['nurseryId'] ??= 'nursery_001';

      return claims;
    });

FirestoreNotificationRepository liveDashboardNotifications() =>
    FirestoreNotificationRepository(
      session: firebaseDashboardCaller(),
      store: CloudFirestoreNotificationGateway(),
    );

FirestoreConversationRepository liveDashboardConversations() =>
    FirestoreConversationRepository(
      session: firebaseDashboardCaller(),
      conversations: CloudFirestoreConversationGateway(),
      commands: _FirebaseConversationCommands(),
    );

ConversationMessageFeed liveDashboardMessageFeed() => ConversationMessageFeed(
  session: firebaseDashboardCaller(),
  messages: FirestoreConversationMessageStore(),
  commands: _FirebaseConversationCommands(),
);

class _FirebaseConversationCommands implements ConversationCommandTransport {
  @override
  Future<Map<String, dynamic>> call(
    String name,
    Map<String, dynamic> data,
  ) async {
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser;
    if (user == null) throw StateError('Sign in to send messages.');
    if (!const {
      'communicationCreateConversation',
      'communicationSendMessage',
      'communicationGetConversation',
      'communicationMarkRead',
    }.contains(name)) {
      throw ArgumentError.value(name, 'name');
    }
    final token = await user.getIdToken();
    final uri = Uri.https(
      'us-central1-${auth.app.options.projectId}.cloudfunctions.net',
      '/$name',
    );
    final response = await http
        .post(
          uri,
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'data': data}),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw StateError('Messaging is unavailable. Please retry.');
    }
    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    if (payload['error'] != null) {
      throw StateError('The message could not be sent.');
    }
    final result = payload['result'] ?? payload['data'];
    if (result is! Map) {
      throw StateError('Messaging returned an invalid response.');
    }
    return Map<String, dynamic>.from(result);
  }
}
