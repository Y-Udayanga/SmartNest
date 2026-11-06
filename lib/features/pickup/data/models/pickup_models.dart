// SPDX-License-Identifier: MIT

import 'package:equatable/equatable.dart';

enum PickupRelationship {
  mother,
  father,
  grandparent,
  guardian,
  familyMember,
  otherApprovedAdult,
}

enum AuthorizationStatus { draft, pendingReview, approvedDemo, expired, revoked }

enum PickupRequestStatus { pending, reviewed, cancelled }

class PickupContactModel extends Equatable {
  final String id;
  final String childId; // associated mock child
  final String fullName;
  final PickupRelationship relationship;
  final String phoneNumber;
  final String? avatarUrl; // optional photo / preset avatar
  final DateTime startDate;
  final DateTime? expirationDate;
  final String? notes;
  final AuthorizationStatus status;
  final String createdByUserId; // mock user who created the record

  const PickupContactModel({
    required this.id,
    required this.childId,
    required this.fullName,
    required this.relationship,
    required this.phoneNumber,
    this.avatarUrl,
    required this.startDate,
    this.expirationDate,
    this.notes,
    this.status = AuthorizationStatus.draft,
    required this.createdByUserId,
  });

  PickupContactModel copyWith({
    String? fullName,
    PickupRelationship? relationship,
    String? phoneNumber,
    String? avatarUrl,
    DateTime? startDate,
    DateTime? expirationDate,
    String? notes,
    AuthorizationStatus? status,
  }) {
    return PickupContactModel(
      id: id,
      childId: childId,
      fullName: fullName ?? this.fullName,
      relationship: relationship ?? this.relationship,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      startDate: startDate ?? this.startDate,
      expirationDate: expirationDate ?? this.expirationDate,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      createdByUserId: createdByUserId,
    );
  }

  @override
  List<Object?> get props => [
        id,
        childId,
        fullName,
        relationship,
        phoneNumber,
        avatarUrl,
        startDate,
        expirationDate,
        notes,
        status,
        createdByUserId,
      ];
}

class PickupRequestModel extends Equatable {
  final String id;
  final String childId;
  final String contactId;
  final DateTime plannedPickup;
  final String? note;
  final PickupRequestStatus status;
  final DateTime createdAt;

  const PickupRequestModel({
    required this.id,
    required this.childId,
    required this.contactId,
    required this.plannedPickup,
    this.note,
    this.status = PickupRequestStatus.pending,
    required this.createdAt,
  });

  PickupRequestModel copyWith({
    DateTime? plannedPickup,
    String? note,
    PickupRequestStatus? status,
  }) {
    return PickupRequestModel(
      id: id,
      childId: childId,
      contactId: contactId,
      plannedPickup: plannedPickup ?? this.plannedPickup,
      note: note ?? this.note,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [id, childId, contactId, plannedPickup, note, status, createdAt];
}

