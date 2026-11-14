// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:smartnest/features/communication/data/sources/conversation_security_ports.dart'
    show CallerSessionSource;
import 'package:smartnest/features/pickup/data/models/pickup_models.dart';
import 'package:smartnest/features/pickup/data/sources/pickup_security_ports.dart';
import 'package:smartnest/features/pickup/domain/pickup_security.dart';

/// Scoped live repository for authorized pickup contacts and scheduled requests.
class FirestorePickupRepository {
  FirestorePickupRepository({
    required this.session,
    required this.store,
    required this.directory,
  });

  final CallerSessionSource session;
  final PickupStorePort store;
  final PickupDirectoryPort directory;

  Future<VerifiedCaller> _requireCaller() async {
    final caller = await session.currentCaller();
    if (caller == null) {
      throw const PickupAccessDenied(
        'unauthenticated',
        'A verified authentication session is required.',
      );
    }
    return caller;
  }

  /// Registers a new pickup contact request (pending offline staff review).
  Future<PickupContactModel> requestAuthorization({
    required String childId,
    required String fullName,
    required PickupRelationship relationship,
    required String phoneNumber,
    DateTime? expirationDate,
    String? notes,
    String? avatarUrl,
  }) async {
    final caller = await _requireCaller();
    final parentLinkedStudents = caller.role == 'parent'
        ? await directory.getParentLinkedStudentIds(caller.uid)
        : <String>[];

    final now = DateTime.now();
    final contactId =
        'auth_${caller.nurseryId}_${childId}_${now.millisecondsSinceEpoch}';

    final contact = PickupContactModel(
      id: contactId,
      nurseryId: caller.nurseryId,
      childId: childId,
      fullName: fullName,
      relationship: relationship,
      phoneNumber: phoneNumber,
      avatarUrl: avatarUrl,
      startDate: now,
      expirationDate: expirationDate,
      notes: notes,
      status: AuthorizationStatus.pendingReview,
      createdByUserId: caller.uid,
      verificationMethod: 'offline_in_person_id',
    );

    PickupSecurityValidator.validateCreateContactRequest(
      caller: caller,
      contact: contact,
      parentLinkedStudents: parentLinkedStudents,
    );

    await store.saveContact(contact);
    return contact;
  }

  /// Approves a pending pickup contact after an offline verification check.
  Future<PickupContactModel> approveAuthorization({
    required String contactId,
    required String reviewNotes,
    String? verificationMethod,
  }) async {
    final caller = await _requireCaller();
    final contact = await store.getContactById(contactId);
    if (contact == null) {
      throw PickupAuthorizationNotFound(contactId);
    }

    final studentClassroomId = await directory.getStudentClassroomId(
      contact.studentId,
    );
    final staffClassrooms = caller.role == 'teacher'
        ? await directory.getStaffAssignedClassrooms(caller.uid)
        : <String>[];

    PickupSecurityValidator.validateApproveContact(
      caller: caller,
      contact: contact,
      studentClassroomId: studentClassroomId,
      staffAssignedClassrooms: staffClassrooms,
    );

    final now = DateTime.now();
    final approved = contact.copyWith(
      status: AuthorizationStatus.approved,
      reviewedBy: caller.uid,
      reviewedAt: now,
      reviewNotes: reviewNotes,
      verificationMethod: verificationMethod ?? 'offline_in_person_id',
      updatedAt: now,
    );

    await store.saveContact(approved);
    return approved;
  }

  /// Revokes an authorized pickup contact.
  Future<PickupContactModel> revokeAuthorization({
    required String contactId,
    String? reason,
  }) async {
    final caller = await _requireCaller();
    final contact = await store.getContactById(contactId);
    if (contact == null) {
      throw PickupAuthorizationNotFound(contactId);
    }

    final parentLinkedStudents = caller.role == 'parent'
        ? await directory.getParentLinkedStudentIds(caller.uid)
        : <String>[];
    final studentClassroomId = await directory.getStudentClassroomId(
      contact.studentId,
    );
    final staffClassrooms = caller.role == 'teacher'
        ? await directory.getStaffAssignedClassrooms(caller.uid)
        : <String>[];

    PickupSecurityValidator.validateRevokeContact(
      caller: caller,
      contact: contact,
      parentLinkedStudents: parentLinkedStudents,
      studentClassroomId: studentClassroomId,
      staffAssignedClassrooms: staffClassrooms,
    );

    final now = DateTime.now();
    final revoked = contact.copyWith(
      status: AuthorizationStatus.revoked,
      revokedAt: now,
      revokedBy: caller.uid,
      notes: reason != null
          ? '${contact.notes ?? ""}\nRevocation reason: $reason'
          : contact.notes,
      updatedAt: now,
    );

    await store.saveContact(revoked);
    return revoked;
  }

  /// Creates a scheduled pickup request using an approved, unexpired contact.
  Future<PickupRequestModel> createPickupRequest({
    required String childId,
    required String contactId,
    required DateTime plannedPickup,
    String? note,
  }) async {
    final caller = await _requireCaller();
    final contact = await store.getContactById(contactId);
    if (contact == null) {
      throw PickupAuthorizationNotFound(contactId);
    }

    final parentLinkedStudents = caller.role == 'parent'
        ? await directory.getParentLinkedStudentIds(caller.uid)
        : <String>[];

    final now = DateTime.now();
    final requestId =
        'req_${caller.nurseryId}_${childId}_${now.millisecondsSinceEpoch}';

    final request = PickupRequestModel(
      id: requestId,
      nurseryId: caller.nurseryId,
      childId: childId,
      contactId: contactId,
      guardianUid: caller.uid,
      plannedPickup: plannedPickup,
      note: note,
      status: PickupRequestStatus.pending,
      createdAt: now,
    );

    PickupSecurityValidator.validateCreatePickupRequest(
      caller: caller,
      request: request,
      contact: contact,
      parentLinkedStudents: parentLinkedStudents,
    );

    await store.saveRequest(request);
    return request;
  }

  /// Lists contacts for a child if caller is authorized.
  Future<List<PickupContactModel>> getContactsForChild(String childId) async {
    final caller = await _requireCaller();
    await _assertCanReadChild(caller, childId);

    return store.queryContacts(nurseryId: caller.nurseryId, studentId: childId);
  }

  /// Real-time stream of contacts for a child.
  Stream<List<PickupContactModel>> watchContactsForChild(
    String childId,
  ) async* {
    final caller = await _requireCaller();
    await _assertCanReadChild(caller, childId);

    yield* store.watchContacts(nurseryId: caller.nurseryId, studentId: childId);
  }

  /// Lists scheduled requests for a child.
  Future<List<PickupRequestModel>> getRequestsForChild(String childId) async {
    final caller = await _requireCaller();
    await _assertCanReadChild(caller, childId);

    return store.queryRequests(nurseryId: caller.nurseryId, studentId: childId);
  }

  /// Real-time stream of scheduled requests for a child.
  Stream<List<PickupRequestModel>> watchRequestsForChild(
    String childId,
  ) async* {
    final caller = await _requireCaller();
    await _assertCanReadChild(caller, childId);

    yield* store.watchRequests(nurseryId: caller.nurseryId, studentId: childId);
  }

  Future<void> _assertCanReadChild(
    VerifiedCaller caller,
    String childId,
  ) async {
    if (caller.role == 'admin') return;

    if (caller.role == 'parent') {
      final linked = await directory.getParentLinkedStudentIds(caller.uid);
      if (!linked.contains(childId)) {
        throw const PickupAccessDenied(
          'permission-denied',
          'Parent is not authorized to access records for this child.',
        );
      }
      return;
    }

    if (caller.role == 'teacher') {
      final classroomId = await directory.getStudentClassroomId(childId);
      final assigned = await directory.getStaffAssignedClassrooms(caller.uid);
      if (classroomId == null || !assigned.contains(classroomId)) {
        throw const PickupAccessDenied(
          'permission-denied',
          'Teacher is not assigned to this student\'s classroom.',
        );
      }
      return;
    }

    throw const PickupAccessDenied('permission-denied', 'Unauthorized access.');
  }
}
