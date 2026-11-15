// SPDX-License-Identifier: MIT

import 'package:smartnest/features/communication/domain/conversation_security.dart'
    show VerifiedCaller;
import 'package:smartnest/features/notification/data/models/notification_model.dart';

export 'package:smartnest/features/communication/domain/conversation_security.dart'
    show VerifiedCaller;

class NotificationAccessDenied implements Exception {
  const NotificationAccessDenied(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'NotificationAccessDenied($code): $message';
}

class NotificationNotFound implements Exception {
  const NotificationNotFound(this.id);

  final String id;

  @override
  String toString() =>
      'NotificationNotFound: Notification "$id" was not found.';
}

class NotificationSecurityValidator {
  const NotificationSecurityValidator._();

  /// Validates that [caller] is authorized to view or mutate [notification].
  /// Enforces recipient-only access and tenant matching.
  static void validateRecipientAccess({
    required VerifiedCaller caller,
    required NotificationModel notification,
  }) {
    if (caller.uid != notification.recipientUid) {
      throw const NotificationAccessDenied(
        'permission-denied',
        'Users are only permitted to access their own notifications.',
      );
    }

    if (caller.nurseryId != notification.nurseryId) {
      throw const NotificationAccessDenied(
        'permission-denied',
        'Notification does not belong to the caller nursery.',
      );
    }
  }

  /// Validates that caller only writes to their own FCM token subcollection.
  static void validateFcmTokenAccess({
    required VerifiedCaller caller,
    required String targetUid,
    required String targetNurseryId,
  }) {
    if (caller.uid != targetUid) {
      throw const NotificationAccessDenied(
        'permission-denied',
        'Users can only register FCM tokens for their own account.',
      );
    }

    if (caller.nurseryId != targetNurseryId) {
      throw const NotificationAccessDenied(
        'permission-denied',
        'FCM token nursery mismatch.',
      );
    }
  }
}
