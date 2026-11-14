// SPDX-License-Identifier: MIT

import 'package:smartnest/features/communication/domain/conversation_security.dart'
    show VerifiedCaller;
import 'package:smartnest/features/pickup/data/models/pickup_models.dart';

export 'package:smartnest/features/communication/domain/conversation_security.dart'
    show VerifiedCaller;

class PickupAccessDenied implements Exception {
  const PickupAccessDenied(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'PickupAccessDenied($code): $message';
}

class PickupAuthorizationNotFound implements Exception {
  const PickupAuthorizationNotFound(this.id);

  final String id;

  @override
  String toString() =>
      'PickupAuthorizationNotFound: Authorization "$id" was not found.';
}

class PickupRequestNotFound implements Exception {
  const PickupRequestNotFound(this.id);

  final String id;

  @override
  String toString() => 'PickupRequestNotFound: Request "$id" was not found.';
}

class ExpiredPickupContactException implements Exception {
  const ExpiredPickupContactException(this.message);

  final String message;

  @override
  String toString() => 'ExpiredPickupContactException: $message';
}

class InvalidPickupOperationException implements Exception {
  const InvalidPickupOperationException(this.message);

  final String message;

  @override
  String toString() => 'InvalidPickupOperationException: $message';
}

/// Directory port for resolving student-guardian relationships and classroom assignments.
abstract class PickupDirectoryPort {
  Future<List<String>> getParentLinkedStudentIds(String parentUid);
  Future<List<String>> getStudentGuardianUids(String studentId);
  Future<String?> getStudentClassroomId(String studentId);
  Future<List<String>> getStaffAssignedClassrooms(String staffAuthUid);
}

/// Pure domain safety and access validator for pickup authorizations and requests.
class PickupSecurityValidator {
  const PickupSecurityValidator._();

  /// Validates creation of a pickup authorization request.
  static void validateCreateContactRequest({
    required VerifiedCaller caller,
    required PickupContactModel contact,
    required List<String> parentLinkedStudents,
  }) {
    if (caller.nurseryId != contact.nurseryId) {
      throw const PickupAccessDenied(
        'permission-denied',
        'Cannot create a pickup authorization for a different nursery.',
      );
    }

    if (caller.role == 'parent') {
      if (caller.uid != contact.guardianUid) {
        throw const PickupAccessDenied(
          'permission-denied',
          'Guardian UID must match the verified authenticated caller.',
        );
      }
      if (!parentLinkedStudents.contains(contact.studentId)) {
        throw const PickupAccessDenied(
          'permission-denied',
          'Parent is not authorized for this student.',
        );
      }
      if (contact.status.isApproved) {
        throw const PickupAccessDenied(
          'permission-denied',
          'Parents cannot self-approve pickup contacts. Staff review is required.',
        );
      }
    } else if (caller.role != 'admin') {
      throw const PickupAccessDenied(
        'permission-denied',
        'Only linked parents and nursery admins may register new pickup contacts.',
      );
    }
  }

  /// Validates staff approval of an authorized pickup contact.
  /// Requires offline identity verification; parents cannot self-approve.
  static void validateApproveContact({
    required VerifiedCaller caller,
    required PickupContactModel contact,
    required String? studentClassroomId,
    required List<String> staffAssignedClassrooms,
  }) {
    if (caller.nurseryId != contact.nurseryId) {
      throw const PickupAccessDenied(
        'permission-denied',
        'Caller belongs to a different nursery.',
      );
    }

    if (caller.role == 'parent') {
      throw const PickupAccessDenied(
        'permission-denied',
        'Ordinary parents cannot approve pickup authorizations. Nursery staff review is mandatory.',
      );
    }

    if (caller.role == 'teacher') {
      if (studentClassroomId == null ||
          !staffAssignedClassrooms.contains(studentClassroomId)) {
        throw const PickupAccessDenied(
          'permission-denied',
          'Teacher is not assigned to the student\'s classroom.',
        );
      }
    }

    if (contact.isExpired) {
      throw const ExpiredPickupContactException(
        'Cannot approve an expired contact authorization.',
      );
    }

    if (contact.isRevoked) {
      throw const InvalidPickupOperationException(
        'Cannot approve a revoked contact authorization.',
      );
    }
  }

  /// Validates revocation of a pickup contact.
  static void validateRevokeContact({
    required VerifiedCaller caller,
    required PickupContactModel contact,
    required List<String> parentLinkedStudents,
    required String? studentClassroomId,
    required List<String> staffAssignedClassrooms,
  }) {
    if (caller.nurseryId != contact.nurseryId) {
      throw const PickupAccessDenied(
        'permission-denied',
        'Caller belongs to a different nursery.',
      );
    }

    if (caller.role == 'parent') {
      if (!parentLinkedStudents.contains(contact.studentId)) {
        throw const PickupAccessDenied(
          'permission-denied',
          'Parent is not authorized for this student.',
        );
      }
    } else if (caller.role == 'teacher') {
      if (studentClassroomId == null ||
          !staffAssignedClassrooms.contains(studentClassroomId)) {
        throw const PickupAccessDenied(
          'permission-denied',
          'Teacher is not assigned to the student\'s classroom.',
        );
      }
    }
  }

  /// Validates creation of a scheduled pickup request using an approved contact.
  static void validateCreatePickupRequest({
    required VerifiedCaller caller,
    required PickupRequestModel request,
    required PickupContactModel contact,
    required List<String> parentLinkedStudents,
  }) {
    if (caller.nurseryId != request.nurseryId) {
      throw const PickupAccessDenied(
        'permission-denied',
        'Cannot create a pickup request for a different nursery.',
      );
    }

    if (caller.role == 'parent') {
      if (!parentLinkedStudents.contains(request.studentId)) {
        throw const PickupAccessDenied(
          'permission-denied',
          'Parent is not authorized for this student.',
        );
      }
    }

    if (request.contactId != contact.id) {
      throw const InvalidPickupOperationException(
        'Pickup request contact ID does not match contact record.',
      );
    }

    if (contact.studentId != request.studentId) {
      throw const InvalidPickupOperationException(
        'Pickup contact belongs to a different student.',
      );
    }

    if (!contact.isApprovedAndValid) {
      if (contact.isExpired) {
        throw const ExpiredPickupContactException(
          'The authorized pickup contact has expired and cannot be scheduled.',
        );
      }
      if (contact.isRevoked) {
        throw const InvalidPickupOperationException(
          'The authorized pickup contact has been revoked and cannot be scheduled.',
        );
      }
      throw const InvalidPickupOperationException(
        'The pickup contact is not yet approved by nursery staff.',
      );
    }
  }

  /// Checks whether [caller] is authorized to view a pickup contact.
  static bool canReadContact({
    required VerifiedCaller caller,
    required PickupContactModel contact,
    required List<String> parentLinkedStudents,
    required String? studentClassroomId,
    required List<String> staffAssignedClassrooms,
  }) {
    if (caller.nurseryId != contact.nurseryId) {
      return false;
    }

    if (caller.role == 'admin') {
      return true;
    }

    if (caller.role == 'teacher') {
      return studentClassroomId != null &&
          staffAssignedClassrooms.contains(studentClassroomId);
    }

    if (caller.role == 'parent') {
      return parentLinkedStudents.contains(contact.studentId);
    }

    return false;
  }
}
