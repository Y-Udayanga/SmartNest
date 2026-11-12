// SPDX-License-Identifier: MIT

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smartnest/features/communication/data/repositories/firestore_announcement_repository.dart';
import 'package:smartnest/features/communication/data/repositories/firestore_conversation_repository.dart';
import 'package:smartnest/features/communication/data/repositories/firestore_notification_repository.dart';
import 'package:smartnest/features/communication/data/sources/announcement_security_ports.dart';
import 'package:smartnest/features/communication/data/sources/cloud_firestore_announcement_gateway.dart';
import 'package:smartnest/features/communication/data/sources/cloud_firestore_conversation_gateway.dart';
import 'package:smartnest/features/communication/data/sources/cloud_firestore_notification_gateway.dart';
import 'package:smartnest/features/communication/data/sources/conversation_security_ports.dart';
import 'package:smartnest/features/communication/data/sources/notification_security_ports.dart';
import 'package:smartnest/features/about/data/repositories/firestore_support_repository.dart';
import 'package:smartnest/features/emergency/data/repositories/firestore_emergency_repository.dart';
import 'package:smartnest/features/emergency/data/sources/cloud_firestore_emergency_gateway.dart';
import 'package:smartnest/features/emergency/data/sources/emergency_security_ports.dart';
import 'package:smartnest/features/emergency/domain/emergency_security.dart';
import 'package:smartnest/features/pickup/data/repositories/firestore_pickup_repository.dart';
import 'package:smartnest/features/pickup/data/sources/cloud_firestore_pickup_gateway.dart';
import 'package:smartnest/features/pickup/data/sources/pickup_security_ports.dart';
import 'package:smartnest/features/pickup/domain/pickup_security.dart';
import 'package:smartnest/features/settings/data/repositories/firestore_settings_repository.dart';
import 'package:smartnest/features/settings/data/sources/cloud_firestore_settings_gateway.dart';
import 'package:smartnest/features/settings/data/sources/settings_security_ports.dart';

/// Composition root for live communication and safety features.
///
/// Privileged writes (conversations, announcements, notifications fan-out, emergency incidents)
/// use authenticated cloud functions and server validation.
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

  static FirestoreNotificationRepository notifications({
    required Future<Map<String, dynamic>?> Function() readClaims,
    FirebaseFirestore? firestore,
    NotificationStorePort? store,
    FcmTokenRegistrationPort? fcmTokens,
  }) {
    final gateway = (store == null || fcmTokens == null)
        ? CloudFirestoreNotificationGateway(firestore: firestore)
        : null;
    return FirestoreNotificationRepository(
      session: AuthClaimsCallerSession(readClaims),
      store: store ?? gateway!,
      fcmTokens: fcmTokens ?? gateway,
    );
  }

  static FirestoreEmergencyRepository emergencyAlerts({
    required EmergencyDirectoryPort directory,
    required Future<Map<String, dynamic>?> Function() readClaims,
    FirebaseFirestore? firestore,
    EmergencyAlertStorePort? store,
  }) {
    return FirestoreEmergencyRepository(
      session: AuthClaimsCallerSession(readClaims),
      store: store ?? CloudFirestoreEmergencyGateway(firestore: firestore),
      directory: directory,
    );
  }

  static FirestorePickupRepository pickup({
    required PickupDirectoryPort directory,
    required Future<Map<String, dynamic>?> Function() readClaims,
    FirebaseFirestore? firestore,
    PickupStorePort? store,
  }) {
    return FirestorePickupRepository(
      session: AuthClaimsCallerSession(readClaims),
      store: store ?? CloudFirestorePickupGateway(firestore: firestore),
      directory: directory,
    );
  }

  static FirestoreSettingsRepository settings({
    required Future<Map<String, dynamic>?> Function() readClaims,
    FirebaseFirestore? firestore,
    SettingsStorePort? store,
  }) {
    return FirestoreSettingsRepository(
      session: AuthClaimsCallerSession(readClaims),
      store: store ?? CloudFirestoreSettingsGateway(firestore: firestore),
    );
  }

  static FirestoreSupportRepository support({
    required Future<Map<String, dynamic>?> Function() readClaims,
    FirebaseFirestore? firestore,
    SupportStorePort? store,
  }) {
    return FirestoreSupportRepository(
      session: AuthClaimsCallerSession(readClaims),
      store: store ?? CloudFirestoreSettingsGateway(firestore: firestore),
    );
  }
}
