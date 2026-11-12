// SPDX-License-Identifier: MIT

import 'package:smartnest/features/about/data/models/support_request_model.dart';
import 'package:smartnest/features/communication/domain/conversation_security.dart'
    show VerifiedCaller;
import 'package:smartnest/features/settings/data/models/settings_model.dart';

export 'package:smartnest/features/communication/domain/conversation_security.dart'
    show VerifiedCaller;

class SettingsAccessDenied implements Exception {
  const SettingsAccessDenied(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'SettingsAccessDenied($code): $message';
}

class SupportAccessDenied implements Exception {
  const SupportAccessDenied(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'SupportAccessDenied($code): $message';
}

class InvalidSettingsException implements Exception {
  const InvalidSettingsException(this.message);

  final String message;

  @override
  String toString() => 'InvalidSettingsException: $message';
}

class InvalidSupportRequestException implements Exception {
  const InvalidSupportRequestException(this.message);

  final String message;

  @override
  String toString() => 'InvalidSupportRequestException: $message';
}

/// Disallowed fields in client updates to prevent privilege escalation
/// inside user settings documents.
const forbiddenSettingsClientFields = {
  'role',
  'nurseryId',
  'linkedStudentIds',
  'assignedClassroomIds',
  'isEmailVerified',
  'status',
};

/// Pure domain access validator for user settings and preferences.
class SettingsSecurityValidator {
  const SettingsSecurityValidator._();

  /// Validates write access to `users/{uid}/settings/main`.
  /// Enforces strict user isolation: a user can only read or write their own settings.
  static void validateSettingsWrite({
    required VerifiedCaller caller,
    required String targetUid,
    required SettingsModel settings,
  }) {
    if (caller.uid != targetUid) {
      throw const SettingsAccessDenied(
        'permission-denied',
        'User isolation violation: cannot write settings for another user.',
      );
    }

    if (caller.uid != settings.userId) {
      throw const SettingsAccessDenied(
        'permission-denied',
        'Settings userId must match the verified authenticated caller.',
      );
    }

    if (settings.textScaleFactor < 0.8 || settings.textScaleFactor > 2.0) {
      throw const InvalidSettingsException(
        'Text scale factor must be between 0.8 and 2.0.',
      );
    }
  }

  /// Validates read access to `users/{uid}/settings/main`.
  static void validateSettingsRead({
    required VerifiedCaller caller,
    required String targetUid,
  }) {
    if (caller.uid != targetUid) {
      throw const SettingsAccessDenied(
        'permission-denied',
        'User isolation violation: cannot view settings for another user.',
      );
    }
  }
}

/// Pure domain validator for support requests.
class SupportSecurityValidator {
  const SupportSecurityValidator._();

  /// Validates creation of a support request document.
  static void validateSubmitRequest({
    required VerifiedCaller caller,
    required SupportRequestModel request,
  }) {
    if (caller.nurseryId != request.nurseryId) {
      throw const SupportAccessDenied(
        'permission-denied',
        'Cannot submit support request for a different nursery.',
      );
    }

    if (caller.uid != request.ownerUid) {
      throw const SupportAccessDenied(
        'permission-denied',
        'Support request ownerUid must match the verified authenticated caller.',
      );
    }

    if (request.subject.trim().isEmpty) {
      throw const InvalidSupportRequestException(
        'Support request subject cannot be empty.',
      );
    }

    if (request.subject.length > 150) {
      throw const InvalidSupportRequestException(
        'Support request subject cannot exceed 150 characters.',
      );
    }

    if (request.message.trim().isEmpty) {
      throw const InvalidSupportRequestException(
        'Support request message cannot be empty.',
      );
    }

    if (request.message.length > 2000) {
      throw const InvalidSupportRequestException(
        'Support request message cannot exceed 2000 characters.',
      );
    }

    // Unsafe input check: reject script tags and iframes
    final hasMaliciousInput = RegExp(
      r'<script\b|<iframe\b|javascript:',
      caseSensitive: false,
    ).hasMatch('${request.subject} ${request.message}');
    if (hasMaliciousInput) {
      throw const InvalidSupportRequestException(
        'Support request contains unsafe script or iframe tags.',
      );
    }
  }

  /// Checks whether [caller] is permitted to read a support request.
  static bool canReadSupportRequest({
    required VerifiedCaller caller,
    required SupportRequestModel request,
  }) {
    if (caller.nurseryId != request.nurseryId) {
      return false;
    }

    // Owner can read their own support requests
    if (caller.uid == request.ownerUid) {
      return true;
    }

    // Nursery admin can read all support requests for their nursery
    if (caller.role == 'admin') {
      return true;
    }

    return false;
  }
}
