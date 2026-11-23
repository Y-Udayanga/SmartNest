// SPDX-License-Identifier: MIT

import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/communication/data/sources/conversation_security_ports.dart';
import 'package:smartnest/features/pickup/data/models/pickup_models.dart';
import 'package:smartnest/features/pickup/data/repositories/firestore_pickup_repository.dart';
import 'package:smartnest/features/pickup/domain/pickup_security.dart';

import 'support/memory_pickup_security.dart';

void main() {
  group('FirestorePickupRepository live implementation', () {
    const nurseryId = 'nursery_1';

    late MemoryPickupStore store;
    late MemoryPickupDirectory directory;

    Map<String, dynamic>? activeClaims;

    Future<Map<String, dynamic>?> readActiveClaims() async => activeClaims;

    FirestorePickupRepository createRepo() {
      return FirestorePickupRepository(
        session: AuthClaimsCallerSession(readActiveClaims),
        store: store,
        directory: directory,
      );
    }

    setUp(() {
      store = MemoryPickupStore();
      directory = MemoryPickupDirectory();
      directory.parentStudents['parent_1'] = ['student_1'];
      directory.studentClassrooms['student_1'] = 'class_1';
      directory.staffClassrooms['teacher_1'] = ['class_1'];
    });

    test(
      'parent requests authorization and it starts in pendingReview state',
      () async {
        activeClaims = {
          'uid': 'parent_1',
          'role': 'parent',
          'nurseryId': nurseryId,
        };

        final repo = createRepo();
        final contact = await repo.requestAuthorization(
          childId: 'student_1',
          fullName: 'Grandma Susan',
          relationship: PickupRelationship.grandparent,
          phoneNumber: '+1-555-0201',
          notes: 'Available on Fridays',
        );

        expect(contact.studentId, equals('student_1'));
        expect(contact.guardianUid, equals('parent_1'));
        expect(contact.nurseryId, equals(nurseryId));
        expect(contact.status, equals(AuthorizationStatus.pendingReview));
        expect(contact.reviewedBy, isNull);
      },
    );

    test('teacher approves authorization with offline verification notes', () async {
      // Create contact as parent
      activeClaims = {
        'uid': 'parent_1',
        'role': 'parent',
        'nurseryId': nurseryId,
      };
      final repoParent = createRepo();
      final contact = await repoParent.requestAuthorization(
        childId: 'student_1',
        fullName: 'Grandma Susan',
        relationship: PickupRelationship.grandparent,
        phoneNumber: '+1-555-0201',
      );

      // Now approve as assigned teacher
      activeClaims = {
        'uid': 'teacher_1',
        'role': 'teacher',
        'nurseryId': nurseryId,
      };
      final repoTeacher = createRepo();
      final approved = await repoTeacher.approveAuthorization(
        contactId: contact.id,
        reviewNotes:
            'Verified ID document and signed physical consent form in office.',
        verificationMethod: 'offline_in_person_id',
      );

      expect(approved.status, equals(AuthorizationStatus.approved));
      expect(approved.reviewedBy, equals('teacher_1'));
      expect(approved.reviewedAt, isNotNull);
      expect(approved.verificationMethod, equals('offline_in_person_id'));
    });

    test('parent revokes authorized contact', () async {
      activeClaims = {
        'uid': 'parent_1',
        'role': 'parent',
        'nurseryId': nurseryId,
      };
      final repo = createRepo();
      final contact = await repo.requestAuthorization(
        childId: 'student_1',
        fullName: 'Neighbor Ned',
        relationship: PickupRelationship.otherApprovedAdult,
        phoneNumber: '+1-555-0202',
      );

      // Approve as admin
      activeClaims = {
        'uid': 'admin_1',
        'role': 'admin',
        'nurseryId': nurseryId,
      };
      await createRepo().approveAuthorization(
        contactId: contact.id,
        reviewNotes: 'Verified',
      );

      // Revoke as parent
      activeClaims = {
        'uid': 'parent_1',
        'role': 'parent',
        'nurseryId': nurseryId,
      };
      final revoked = await repo.revokeAuthorization(
        contactId: contact.id,
        reason: 'Moved away',
      );

      expect(revoked.status, equals(AuthorizationStatus.revoked));
      expect(revoked.revokedBy, equals('parent_1'));
      expect(revoked.revokedAt, isNotNull);
    });

    test(
      'parent creates pickup schedule request with approved contact',
      () async {
        activeClaims = {
          'uid': 'parent_1',
          'role': 'parent',
          'nurseryId': nurseryId,
        };
        final repoParent = createRepo();
        final contact = await repoParent.requestAuthorization(
          childId: 'student_1',
          fullName: 'Grandpa Joe',
          relationship: PickupRelationship.grandparent,
          phoneNumber: '+1-555-0203',
        );

        // Approve as admin
        activeClaims = {
          'uid': 'admin_1',
          'role': 'admin',
          'nurseryId': nurseryId,
        };
        await createRepo().approveAuthorization(
          contactId: contact.id,
          reviewNotes: 'In person verified',
        );

        // Create request as parent
        activeClaims = {
          'uid': 'parent_1',
          'role': 'parent',
          'nurseryId': nurseryId,
        };
        final pickupTime = DateTime.now().add(const Duration(hours: 2));
        final request = await repoParent.createPickupRequest(
          childId: 'student_1',
          contactId: contact.id,
          plannedPickup: pickupTime,
          note: 'Dentist appointment pickup',
        );

        expect(request.studentId, equals('student_1'));
        expect(request.contactId, equals(contact.id));
        expect(request.guardianUid, equals('parent_1'));
        expect(request.status, equals(PickupRequestStatus.pending));
      },
    );

    test('ordinary parent cannot approve pickup contact', () async {
      activeClaims = {
        'uid': 'parent_1',
        'role': 'parent',
        'nurseryId': nurseryId,
      };
      final repo = createRepo();
      final contact = await repo.requestAuthorization(
        childId: 'student_1',
        fullName: 'Friend Frank',
        relationship: PickupRelationship.otherApprovedAdult,
        phoneNumber: '+1-555-0204',
      );

      expect(
        () => repo.approveAuthorization(
          contactId: contact.id,
          reviewNotes: 'Parent trying to approve',
        ),
        throwsA(isA<PickupAccessDenied>()),
      );
    });
  });
}
