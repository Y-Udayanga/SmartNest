// SPDX-License-Identifier: MIT

import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/pickup/data/models/pickup_models.dart';
import 'package:smartnest/features/pickup/domain/pickup_security.dart';

void main() {
  group('Pickup authorization, offline review, and expiry access control', () {
    const nurseryA = 'nursery_1';
    const nurseryB = 'nursery_2';

    const parentA = VerifiedCaller(
      uid: 'parent_a',
      role: 'parent',
      nurseryId: nurseryA,
    );

    const parentB = VerifiedCaller(
      uid: 'parent_b',
      role: 'parent',
      nurseryId: nurseryA,
    );

    const teacherA = VerifiedCaller(
      uid: 'teacher_a',
      role: 'teacher',
      nurseryId: nurseryA,
    );

    const adminA = VerifiedCaller(
      uid: 'admin_a',
      role: 'admin',
      nurseryId: nurseryA,
    );

    const adminB = VerifiedCaller(
      uid: 'admin_b',
      role: 'admin',
      nurseryId: nurseryB,
    );

    test('rejects pickup contact creation by wrong guardian', () {
      final contact = PickupContactModel(
        id: 'c_unrelated',
        nurseryId: nurseryA,
        childId: 'student_unrelated',
        fullName: 'Aunt May',
        relationship: PickupRelationship.familyMember,
        phoneNumber: '+1-555-0101',
        startDate: DateTime.now(),
        createdByUserId: parentA.uid,
        status: AuthorizationStatus.pendingReview,
      );

      // parentA only linked to student_1
      expect(
        () => PickupSecurityValidator.validateCreateContactRequest(
          caller: parentA,
          contact: contact,
          parentLinkedStudents: const ['student_1'],
        ),
        throwsA(
          isA<PickupAccessDenied>().having(
            (e) => e.message,
            'message',
            contains('Parent is not authorized for this student'),
          ),
        ),
      );
    });

    test('rejects unauthorized approval by parent or unassigned staff', () {
      final contact = PickupContactModel(
        id: 'c_valid',
        nurseryId: nurseryA,
        childId: 'student_1',
        fullName: 'Uncle Ben',
        relationship: PickupRelationship.familyMember,
        phoneNumber: '+1-555-0102',
        startDate: DateTime.now(),
        createdByUserId: parentA.uid,
        status: AuthorizationStatus.pendingReview,
      );

      // Parent attempts to approve
      expect(
        () => PickupSecurityValidator.validateApproveContact(
          caller: parentA,
          contact: contact,
          studentClassroomId: 'class_1',
          staffAssignedClassrooms: const [],
        ),
        throwsA(
          isA<PickupAccessDenied>().having(
            (e) => e.message,
            'message',
            contains('Ordinary parents cannot approve'),
          ),
        ),
      );

      // Teacher assigned to class_2 attempts to approve student in class_1
      expect(
        () => PickupSecurityValidator.validateApproveContact(
          caller: teacherA,
          contact: contact,
          studentClassroomId: 'class_1',
          staffAssignedClassrooms: const ['class_2'],
        ),
        throwsA(
          isA<PickupAccessDenied>().having(
            (e) => e.message,
            'message',
            contains('Teacher is not assigned'),
          ),
        ),
      );
    });

    test('rejects operation across nurseries (wrong nursery)', () {
      final contact = PickupContactModel(
        id: 'c_nursery_a',
        nurseryId: nurseryA,
        childId: 'student_1',
        fullName: 'Grandpa Joe',
        relationship: PickupRelationship.grandparent,
        phoneNumber: '+1-555-0103',
        startDate: DateTime.now(),
        createdByUserId: parentA.uid,
        status: AuthorizationStatus.pendingReview,
      );

      expect(
        () => PickupSecurityValidator.validateApproveContact(
          caller: adminB,
          contact: contact,
          studentClassroomId: 'class_1',
          staffAssignedClassrooms: const ['class_1'],
        ),
        throwsA(
          isA<PickupAccessDenied>().having(
            (e) => e.message,
            'message',
            contains('different nursery'),
          ),
        ),
      );
    });

    test('enforces contact expiry and rejects scheduling expired contact', () {
      final pastDate = DateTime.now().subtract(const Duration(days: 2));
      final expiredContact = PickupContactModel(
        id: 'c_expired',
        nurseryId: nurseryA,
        childId: 'student_1',
        fullName: 'Temporary Sitter',
        relationship: PickupRelationship.otherApprovedAdult,
        phoneNumber: '+1-555-0104',
        startDate: DateTime.now().subtract(const Duration(days: 30)),
        expirationDate: pastDate,
        status: AuthorizationStatus.pendingReview,
        createdByUserId: parentA.uid,
      );

      expect(expiredContact.isExpired, isTrue);

      // Cannot approve expired contact
      expect(
        () => PickupSecurityValidator.validateApproveContact(
          caller: adminA,
          contact: expiredContact,
          studentClassroomId: 'class_1',
          staffAssignedClassrooms: const ['class_1'],
        ),
        throwsA(isA<ExpiredPickupContactException>()),
      );

      // Cannot schedule request using expired contact
      final approvedExpired = expiredContact.copyWith(
        status: AuthorizationStatus.approved,
      );

      final request = PickupRequestModel(
        id: 'req_1',
        nurseryId: nurseryA,
        childId: 'student_1',
        contactId: approvedExpired.id,
        guardianUid: parentA.uid,
        plannedPickup: DateTime.now().add(const Duration(hours: 3)),
        createdAt: DateTime.now(),
      );

      expect(
        () => PickupSecurityValidator.validateCreatePickupRequest(
          caller: parentA,
          request: request,
          contact: approvedExpired,
          parentLinkedStudents: const ['student_1'],
        ),
        throwsA(isA<ExpiredPickupContactException>()),
      );
    });

    test(
      'guardian can revoke contact and blocks scheduling revoked contact',
      () {
        final approvedContact = PickupContactModel(
          id: 'c_approved',
          nurseryId: nurseryA,
          childId: 'student_1',
          fullName: 'Driver Dan',
          relationship: PickupRelationship.otherApprovedAdult,
          phoneNumber: '+1-555-0105',
          startDate: DateTime.now(),
          expirationDate: DateTime.now().add(const Duration(days: 90)),
          status: AuthorizationStatus.approved,
          createdByUserId: parentA.uid,
        );

        // Wrong guardian cannot revoke
        expect(
          () => PickupSecurityValidator.validateRevokeContact(
            caller: parentB,
            contact: approvedContact,
            parentLinkedStudents: const ['student_2'],
            studentClassroomId: 'class_1',
            staffAssignedClassrooms: const [],
          ),
          throwsA(
            isA<PickupAccessDenied>().having(
              (e) => e.message,
              'message',
              contains('Parent is not authorized for this student'),
            ),
          ),
        );

        // Valid guardian can revoke
        expect(
          () => PickupSecurityValidator.validateRevokeContact(
            caller: parentA,
            contact: approvedContact,
            parentLinkedStudents: const ['student_1'],
            studentClassroomId: 'class_1',
            staffAssignedClassrooms: const [],
          ),
          returnsNormally,
        );

        // Revoked contact cannot be scheduled
        final revokedContact = approvedContact.copyWith(
          status: AuthorizationStatus.revoked,
        );

        final request = PickupRequestModel(
          id: 'req_2',
          nurseryId: nurseryA,
          childId: 'student_1',
          contactId: revokedContact.id,
          guardianUid: parentA.uid,
          plannedPickup: DateTime.now().add(const Duration(hours: 4)),
          createdAt: DateTime.now(),
        );

        expect(
          () => PickupSecurityValidator.validateCreatePickupRequest(
            caller: parentA,
            request: request,
            contact: revokedContact,
            parentLinkedStudents: const ['student_1'],
          ),
          throwsA(
            isA<InvalidPickupOperationException>().having(
              (e) => e.message,
              'message',
              contains('revoked and cannot be scheduled'),
            ),
          ),
        );
      },
    );
  });
}
