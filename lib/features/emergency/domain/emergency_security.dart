// SPDX-License-Identifier: MIT

import 'package:smartnest/features/communication/domain/conversation_security.dart'
    show VerifiedCaller;
import 'package:smartnest/features/emergency/data/models/emergency_alert_model.dart';

export 'package:smartnest/features/communication/domain/conversation_security.dart'
    show VerifiedCaller;

class SafetyAccessDenied implements Exception {
  const SafetyAccessDenied(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'SafetyAccessDenied($code): $message';
}

class EmergencyAlertNotFound implements Exception {
  const EmergencyAlertNotFound(this.id);

  final String id;

  @override
  String toString() => 'EmergencyAlertNotFound: Alert "$id" was not found.';
}

class InvalidEmergencyTransitionException implements Exception {
  const InvalidEmergencyTransitionException(this.from, this.to, this.message);

  final EmergencyStatus from;
  final EmergencyStatus to;
  final String message;

  @override
  String toString() =>
      'InvalidEmergencyTransitionException: Cannot transition from ${from.name} to ${to.name}. $message';
}

class ImmutableAuditException implements Exception {
  const ImmutableAuditException(this.message);

  final String message;

  @override
  String toString() => 'ImmutableAuditException: $message';
}

/// Port for resolving staff-assigned classrooms and parent-enrolled classrooms.
abstract class EmergencyDirectoryPort {
  Future<List<String>> getStaffAssignedClassrooms(String staffAuthUid);
  Future<List<String>> getParentLinkedStudentClassrooms(String parentUid);
}

/// Disallowed fields in client mutation payloads to prevent privilege escalation.
const forbiddenEmergencyClientFields = {
  'nurseryId',
  'authorUid',
  'createdByUserId',
  'role',
  'guardianUids',
  'staffUids',
  'assignedClassroomIds',
  'linkedStudentIds',
  'auditTrail',
};

/// Pure domain safety and access validator for emergency alerts.
class EmergencySecurityValidator {
  const EmergencySecurityValidator._();

  /// Validates creation of a new emergency incident record.
  static void validateCreateAlert({
    required VerifiedCaller caller,
    required EmergencyAlertModel alert,
    required List<String> staffAssignedClassrooms,
  }) {
    if (caller.nurseryId != alert.nurseryId) {
      throw const SafetyAccessDenied(
        'permission-denied',
        'Cannot create an emergency alert for a different nursery.',
      );
    }

    if (caller.role == 'parent') {
      throw const SafetyAccessDenied(
        'permission-denied',
        'Ordinary parents cannot create or publish emergency alerts.',
      );
    }

    if (caller.uid != alert.createdByUserId) {
      throw const SafetyAccessDenied(
        'permission-denied',
        'The author UID must match the verified authenticated caller.',
      );
    }

    if (caller.role == 'teacher') {
      if (alert.classroomId == null || alert.classroomId!.isEmpty) {
        throw const SafetyAccessDenied(
          'permission-denied',
          'Teachers may only create emergency alerts for their assigned classrooms.',
        );
      }
      if (!staffAssignedClassrooms.contains(alert.classroomId)) {
        throw const SafetyAccessDenied(
          'permission-denied',
          'Teacher is not assigned to the affected classroom.',
        );
      }
    }
  }

  /// Validates transition to active status (incident activation).
  static void validateActivateAlert({
    required VerifiedCaller caller,
    required EmergencyAlertModel currentAlert,
    required List<String> staffAssignedClassrooms,
  }) {
    if (caller.nurseryId != currentAlert.nurseryId) {
      throw const SafetyAccessDenied(
        'permission-denied',
        'Caller belongs to a different nursery.',
      );
    }

    if (caller.role == 'parent') {
      throw const SafetyAccessDenied(
        'permission-denied',
        'Ordinary parents cannot activate emergency alerts.',
      );
    }

    if (caller.role == 'teacher') {
      if (currentAlert.classroomId == null ||
          !staffAssignedClassrooms.contains(currentAlert.classroomId)) {
        throw const SafetyAccessDenied(
          'permission-denied',
          'Teacher cannot activate alerts outside their assigned classrooms.',
        );
      }
    }

    if (currentAlert.status.isResolved) {
      throw InvalidEmergencyTransitionException(
        currentAlert.status,
        EmergencyStatus.active,
        'Cannot reactivate an already resolved emergency alert without audit justification.',
      );
    }

    if (currentAlert.status.isCancelled) {
      throw InvalidEmergencyTransitionException(
        currentAlert.status,
        EmergencyStatus.active,
        'Cannot activate a cancelled emergency alert.',
      );
    }
  }

  /// Validates transition to resolved status.
  static void validateResolveAlert({
    required VerifiedCaller caller,
    required EmergencyAlertModel currentAlert,
    required List<String> staffAssignedClassrooms,
  }) {
    if (caller.nurseryId != currentAlert.nurseryId) {
      throw const SafetyAccessDenied(
        'permission-denied',
        'Caller belongs to a different nursery.',
      );
    }

    if (caller.role == 'parent') {
      throw const SafetyAccessDenied(
        'permission-denied',
        'Ordinary parents cannot resolve emergency alerts.',
      );
    }

    if (caller.role == 'teacher') {
      if (currentAlert.classroomId == null ||
          !staffAssignedClassrooms.contains(currentAlert.classroomId)) {
        throw const SafetyAccessDenied(
          'permission-denied',
          'Teacher cannot resolve alerts outside their assigned classrooms.',
        );
      }
    }

    if (currentAlert.status.isDraft) {
      throw InvalidEmergencyTransitionException(
        currentAlert.status,
        EmergencyStatus.resolved,
        'Draft alerts must be activated before being resolved.',
      );
    }
  }

  /// Validates transition to cancelled status.
  static void validateCancelAlert({
    required VerifiedCaller caller,
    required EmergencyAlertModel currentAlert,
    required List<String> staffAssignedClassrooms,
  }) {
    if (caller.nurseryId != currentAlert.nurseryId) {
      throw const SafetyAccessDenied(
        'permission-denied',
        'Caller belongs to a different nursery.',
      );
    }

    if (caller.role == 'parent') {
      throw const SafetyAccessDenied(
        'permission-denied',
        'Ordinary parents cannot cancel emergency alerts.',
      );
    }

    if (caller.role == 'teacher') {
      if (currentAlert.classroomId == null ||
          !staffAssignedClassrooms.contains(currentAlert.classroomId)) {
        throw const SafetyAccessDenied(
          'permission-denied',
          'Teacher cannot cancel alerts outside their assigned classrooms.',
        );
      }
    }
  }

  /// Validates that an updated audit trail does not alter, remove, or reorder
  /// historical audit entries.
  static void validateAuditImmutability({
    required List<EmergencyAlertAuditEntry> existingTrail,
    required List<EmergencyAlertAuditEntry> newTrail,
  }) {
    if (newTrail.length < existingTrail.length) {
      throw const ImmutableAuditException(
        'Audit log length cannot decrease; past actions cannot be purged.',
      );
    }

    for (var i = 0; i < existingTrail.length; i++) {
      final existing = existingTrail[i];
      final replacement = newTrail[i];
      if (existing.action != replacement.action ||
          existing.actorUid != replacement.actorUid ||
          existing.actorRole != replacement.actorRole ||
          existing.timestamp != replacement.timestamp) {
        throw const ImmutableAuditException(
          'Historical audit records cannot be mutated or overwritten.',
        );
      }
    }
  }

  /// Pure filtering logic for whether a given caller is permitted to read an alert.
  static bool isAlertVisible({
    required VerifiedCaller caller,
    required EmergencyAlertModel alert,
    required List<String> callerClassrooms,
  }) {
    if (caller.nurseryId != alert.nurseryId) {
      return false;
    }

    if (caller.role == 'admin') {
      return true;
    }

    if (caller.role == 'teacher') {
      if (alert.status.isDraft) {
        return alert.createdByUserId == caller.uid;
      }
      switch (alert.audience) {
        case EmergencyAudience.everyone:
        case EmergencyAudience.allTeachers:
          return true;
        case EmergencyAudience.classroomTeachers:
        case EmergencyAudience.classroomParents:
          return alert.classroomId != null &&
              callerClassrooms.contains(alert.classroomId);
        case EmergencyAudience.allParents:
          return false;
      }
    }

    if (caller.role == 'parent') {
      if (alert.status.isDraft) {
        return false;
      }
      switch (alert.audience) {
        case EmergencyAudience.everyone:
        case EmergencyAudience.allParents:
          return true;
        case EmergencyAudience.classroomParents:
          return alert.classroomId != null &&
              callerClassrooms.contains(alert.classroomId);
        case EmergencyAudience.allTeachers:
        case EmergencyAudience.classroomTeachers:
          return false;
      }
    }

    return false;
  }
}
