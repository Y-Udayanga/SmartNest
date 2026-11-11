// SPDX-License-Identifier: MIT

import 'package:smartnest/features/announcement/data/models/announcement_model.dart';
import 'package:smartnest/features/communication/domain/conversation_security.dart'
    show VerifiedCaller;

export 'package:smartnest/features/communication/domain/conversation_security.dart'
    show VerifiedCaller;

class AnnouncementAccessDenied implements Exception {
  const AnnouncementAccessDenied(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'AnnouncementAccessDenied($code): $message';
}

class AnnouncementNotFound implements Exception {
  const AnnouncementNotFound(this.id);

  final String id;

  @override
  String toString() => 'AnnouncementNotFound: Announcement "$id" was not found.';
}

/// Disallowed fields in client mutation/publish payloads to prevent privilege escalation
/// and audience expansion.
const forbiddenAnnouncementClientFields = {
  'nurseryId',
  'authorUid',
  'publisherId',
  'role',
  'guardianUids',
  'staffUids',
  'assignedClassroomIds',
  'linkedStudentIds',
};

/// Pure domain access validator for announcements.
class AnnouncementSecurityValidator {
  const AnnouncementSecurityValidator._();

  /// Validates whether [caller] is authorized to create a draft announcement.
  static void validateCreateDraft({
    required VerifiedCaller caller,
    required AnnouncementModel draft,
    required List<String> staffAssignedClassrooms,
  }) {
    if (caller.nurseryId != draft.nurseryId) {
      throw const AnnouncementAccessDenied(
        'permission-denied',
        'Cannot create an announcement for a different nursery.',
      );
    }

    if (caller.role == 'admin') {
      return; // Admins can draft for any audience in their nursery.
    }

    if (caller.role == 'teacher') {
      // Teachers can only draft for classroom audiences they teach.
      final isClassroomAudience =
          draft.audience == AnnouncementAudience.classroomParents ||
              draft.audience == AnnouncementAudience.classroomTeachers;
      if (!isClassroomAudience) {
        throw const AnnouncementAccessDenied(
          'permission-denied',
          'Teachers can only create classroom-targeted announcements.',
        );
      }

      if (draft.classroomIds.isEmpty) {
        throw const AnnouncementAccessDenied(
          'invalid-argument',
          'Classroom audience requires at least one classroom ID.',
        );
      }

      final isAssigned = draft.classroomIds.every(
        (cid) => staffAssignedClassrooms.contains(cid),
      );
      if (!isAssigned) {
        throw const AnnouncementAccessDenied(
          'permission-denied',
          'Teachers cannot target classrooms they are not assigned to.',
        );
      }
      return;
    }

    throw const AnnouncementAccessDenied(
      'permission-denied',
      'Parents are not permitted to create announcements.',
    );
  }

  /// Validates whether [caller] is authorized to publish the target [announcement].
  static void validatePublish({
    required VerifiedCaller caller,
    required AnnouncementModel announcement,
    required List<String> staffAssignedClassrooms,
  }) {
    if (caller.nurseryId != announcement.nurseryId) {
      throw const AnnouncementAccessDenied(
        'permission-denied',
        'Cannot publish an announcement belonging to a different nursery.',
      );
    }

    if (announcement.state == AnnouncementState.archived) {
      throw const AnnouncementAccessDenied(
        'failed-precondition',
        'Archived announcements cannot be republished.',
      );
    }

    if (caller.role == 'admin') {
      return; // Admins may publish any announcement in their nursery.
    }

    if (caller.role == 'teacher') {
      // Teachers can only publish classroom-specific announcements for assigned classrooms.
      final isClassroomAudience =
          announcement.audience == AnnouncementAudience.classroomParents ||
              announcement.audience == AnnouncementAudience.classroomTeachers;
      if (!isClassroomAudience) {
        throw const AnnouncementAccessDenied(
          'permission-denied',
          'Teachers are not permitted to publish nursery-wide announcements.',
        );
      }

      if (announcement.classroomIds.isEmpty) {
        throw const AnnouncementAccessDenied(
          'invalid-argument',
          'Classroom audience requires at least one valid classroom ID.',
        );
      }

      final isAssigned = announcement.classroomIds.every(
        (cid) => staffAssignedClassrooms.contains(cid),
      );
      if (!isAssigned) {
        throw const AnnouncementAccessDenied(
          'permission-denied',
          'Teacher is not assigned to the targeted classroom.',
        );
      }
      return;
    }

    throw const AnnouncementAccessDenied(
      'permission-denied',
      'Caller is not authorized to publish announcements.',
    );
  }

  /// Validates whether [caller] is authorized to archive [announcement].
  static void validateArchive({
    required VerifiedCaller caller,
    required AnnouncementModel announcement,
  }) {
    if (caller.nurseryId != announcement.nurseryId) {
      throw const AnnouncementAccessDenied(
        'permission-denied',
        'Cannot archive an announcement belonging to a different nursery.',
      );
    }

    // Only admin can archive nursery announcements.
    if (caller.role == 'admin') {
      return;
    }

    throw const AnnouncementAccessDenied(
      'permission-denied',
      'Only nursery administrators can archive announcements.',
    );
  }

  /// Evaluates whether [announcement] is visible to [caller].
  static bool isVisible({
    required VerifiedCaller caller,
    required AnnouncementModel announcement,
    required List<String> userLinkedStudentClassroomIds,
    required List<String> staffAssignedClassroomIds,
  }) {
    // Tenant isolation: cross-nursery records are never visible.
    if (caller.nurseryId != announcement.nurseryId) {
      return false;
    }

    // Admins see all announcements in their nursery regardless of state.
    if (caller.role == 'admin') {
      return true;
    }

    // Parents only see published announcements.
    if (caller.role == 'parent') {
      if (announcement.state != AnnouncementState.published) {
        return false;
      }

      switch (announcement.audience) {
        case AnnouncementAudience.everyone:
        case AnnouncementAudience.allParents:
          return true;
        case AnnouncementAudience.classroomParents:
          // Check if parent has a child enrolled in any of the targeted classrooms.
          return announcement.classroomIds.any(
            (cid) => userLinkedStudentClassroomIds.contains(cid),
          );
        case AnnouncementAudience.allTeachers:
        case AnnouncementAudience.classroomTeachers:
          return false; // Strictly hidden from parents
      }
    }

    // Teachers:
    if (caller.role == 'teacher') {
      // Teachers can see their own drafts, but not other people's drafts.
      if (announcement.state == AnnouncementState.draft) {
        return announcement.authorUid == caller.uid;
      }

      // Teachers only see published announcements for others (archived hidden).
      if (announcement.state != AnnouncementState.published) {
        return false;
      }

      switch (announcement.audience) {
        case AnnouncementAudience.everyone:
        case AnnouncementAudience.allTeachers:
          return true;
        case AnnouncementAudience.classroomTeachers:
        case AnnouncementAudience.classroomParents:
          // Must teach at least one targeted classroom
          return announcement.classroomIds.any(
            (cid) => staffAssignedClassroomIds.contains(cid),
          );
        case AnnouncementAudience.allParents:
          return false;
      }
    }

    return false;
  }
}
