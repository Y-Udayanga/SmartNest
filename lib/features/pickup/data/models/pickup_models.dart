// SPDX-License-Identifier: MIT

import 'package:equatable/equatable.dart';

enum PickupRelationship {
  mother,
  father,
  grandparent,
  guardian,
  familyMember,
  otherApprovedAdult;

  static PickupRelationship fromString(String? raw) {
    if (raw == null) return PickupRelationship.otherApprovedAdult;
    return PickupRelationship.values.firstWhere(
      (r) => r.name.toLowerCase() == raw.toLowerCase(),
      orElse: () => PickupRelationship.otherApprovedAdult,
    );
  }
}

enum AuthorizationStatus {
  draft,
  pendingReview,
  approved,
  approvedDemo,
  expired,
  revoked;

  static AuthorizationStatus fromString(String? raw) {
    if (raw == null) return AuthorizationStatus.pendingReview;
    return AuthorizationStatus.values.firstWhere(
      (s) => s.name.toLowerCase() == raw.toLowerCase(),
      orElse: () => AuthorizationStatus.pendingReview,
    );
  }

  bool get isApproved =>
      this == AuthorizationStatus.approved ||
      this == AuthorizationStatus.approvedDemo;
  bool get isPending => this == AuthorizationStatus.pendingReview;
  bool get isRevoked => this == AuthorizationStatus.revoked;
  bool get isExpired => this == AuthorizationStatus.expired;
}

enum PickupRequestStatus {
  pending,
  reviewed,
  cancelled,
  expired;

  static PickupRequestStatus fromString(String? raw) {
    if (raw == null) return PickupRequestStatus.pending;
    return PickupRequestStatus.values.firstWhere(
      (s) => s.name.toLowerCase() == raw.toLowerCase(),
      orElse: () => PickupRequestStatus.pending,
    );
  }

  bool get isPending => this == PickupRequestStatus.pending;
  bool get isReviewed => this == PickupRequestStatus.reviewed;
  bool get isCancelled => this == PickupRequestStatus.cancelled;
  bool get isExpired => this == PickupRequestStatus.expired;
}

/// An authorized contact record persisted at `pickup_authorizations/{id}`.
class PickupContactModel extends Equatable {
  final String id;
  final String nurseryId;
  final String childId; // studentId
  final String fullName;
  final PickupRelationship relationship;
  final String phoneNumber;
  final String? avatarUrl;
  final DateTime startDate;
  final DateTime? expirationDate; // expiresAt
  final String? notes;
  final AuthorizationStatus status;
  final String createdByUserId; // guardianUid
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final String? reviewNotes;
  final DateTime? revokedAt;
  final String? revokedBy;
  final String verificationMethod;
  final DateTime? updatedAt;

  const PickupContactModel({
    required this.id,
    this.nurseryId = 'nursery_1',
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
    this.reviewedBy,
    this.reviewedAt,
    this.reviewNotes,
    this.revokedAt,
    this.revokedBy,
    this.verificationMethod = 'offline_in_person_id',
    this.updatedAt,
  });

  DateTime get lastModified => updatedAt ?? startDate;

  String get studentId => childId;
  String get guardianUid => createdByUserId;
  DateTime? get expiresAt => expirationDate;

  bool get isExpired {
    if (status == AuthorizationStatus.expired) return true;
    if (expirationDate == null) return false;
    return DateTime.now().isAfter(expirationDate!);
  }

  bool get isApprovedAndValid => status.isApproved && !isExpired;
  bool get isRevoked => status.isRevoked;

  PickupContactModel copyWith({
    String? id,
    String? nurseryId,
    String? childId,
    String? fullName,
    PickupRelationship? relationship,
    String? phoneNumber,
    String? avatarUrl,
    DateTime? startDate,
    DateTime? expirationDate,
    String? notes,
    AuthorizationStatus? status,
    String? createdByUserId,
    String? reviewedBy,
    DateTime? reviewedAt,
    String? reviewNotes,
    DateTime? revokedAt,
    String? revokedBy,
    String? verificationMethod,
    DateTime? updatedAt,
  }) {
    return PickupContactModel(
      id: id ?? this.id,
      nurseryId: nurseryId ?? this.nurseryId,
      childId: childId ?? this.childId,
      fullName: fullName ?? this.fullName,
      relationship: relationship ?? this.relationship,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      startDate: startDate ?? this.startDate,
      expirationDate: expirationDate ?? this.expirationDate,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      createdByUserId: createdByUserId ?? this.createdByUserId,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewNotes: reviewNotes ?? this.reviewNotes,
      revokedAt: revokedAt ?? this.revokedAt,
      revokedBy: revokedBy ?? this.revokedBy,
      verificationMethod: verificationMethod ?? this.verificationMethod,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nurseryId': nurseryId,
      'studentId': childId,
      'childId': childId,
      'guardianUid': createdByUserId,
      'createdByUserId': createdByUserId,
      'fullName': fullName,
      'relationship': relationship.name,
      'phoneNumber': phoneNumber,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      'startDate': startDate.toIso8601String(),
      if (expirationDate != null)
        'expiresAt': expirationDate!.toIso8601String(),
      if (expirationDate != null)
        'expirationDate': expirationDate!.toIso8601String(),
      if (notes != null) 'notes': notes,
      'status': status.name,
      if (reviewedBy != null) 'reviewedBy': reviewedBy,
      if (reviewedAt != null) 'reviewedAt': reviewedAt!.toIso8601String(),
      if (reviewNotes != null) 'reviewNotes': reviewNotes,
      if (revokedAt != null) 'revokedAt': revokedAt!.toIso8601String(),
      if (revokedBy != null) 'revokedBy': revokedBy,
      'verificationMethod': verificationMethod,
      'updatedAt': lastModified.toIso8601String(),
    };
  }

  factory PickupContactModel.fromMap(
    Map<String, dynamic> map, [
    String? docId,
  ]) {
    final rawStart = map['startDate'] ?? map['createdAt'];
    final startDate = rawStart is DateTime
        ? rawStart
        : DateTime.tryParse(rawStart?.toString() ?? '') ?? DateTime.now();

    final rawExp = map['expiresAt'] ?? map['expirationDate'];
    final expirationDate = rawExp == null
        ? null
        : (rawExp is DateTime ? rawExp : DateTime.tryParse(rawExp.toString()));

    final rawReviewedAt = map['reviewedAt'];
    final reviewedAt = rawReviewedAt == null
        ? null
        : (rawReviewedAt is DateTime
              ? rawReviewedAt
              : DateTime.tryParse(rawReviewedAt.toString()));

    final rawRevokedAt = map['revokedAt'];
    final revokedAt = rawRevokedAt == null
        ? null
        : (rawRevokedAt is DateTime
              ? rawRevokedAt
              : DateTime.tryParse(rawRevokedAt.toString()));

    final rawUpdatedAt = map['updatedAt'];
    final updatedAt = rawUpdatedAt is DateTime
        ? rawUpdatedAt
        : DateTime.tryParse(rawUpdatedAt?.toString() ?? '') ?? startDate;

    final childId = (map['studentId'] ?? map['childId'] ?? '') as String;
    final guardianUid =
        (map['guardianUid'] ?? map['createdByUserId'] ?? '') as String;

    return PickupContactModel(
      id: docId ?? (map['id'] as String? ?? ''),
      nurseryId: (map['nurseryId'] as String?) ?? 'nursery_1',
      childId: childId,
      fullName: (map['fullName'] as String?) ?? '',
      relationship: PickupRelationship.fromString(
        map['relationship'] as String?,
      ),
      phoneNumber: (map['phoneNumber'] as String?) ?? '',
      avatarUrl: map['avatarUrl'] as String?,
      startDate: startDate,
      expirationDate: expirationDate,
      notes: map['notes'] as String?,
      status: AuthorizationStatus.fromString(map['status'] as String?),
      createdByUserId: guardianUid,
      reviewedBy: map['reviewedBy'] as String?,
      reviewedAt: reviewedAt,
      reviewNotes: map['reviewNotes'] as String?,
      revokedAt: revokedAt,
      revokedBy: map['revokedBy'] as String?,
      verificationMethod:
          (map['verificationMethod'] as String?) ?? 'offline_in_person_id',
      updatedAt: updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    nurseryId,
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
    reviewedBy,
    reviewedAt,
    reviewNotes,
    revokedAt,
    revokedBy,
    verificationMethod,
    updatedAt,
  ];
}

/// A specific scheduled pickup request persisted at `pickup_requests/{id}`.
class PickupRequestModel extends Equatable {
  final String id;
  final String nurseryId;
  final String childId; // studentId
  final String contactId;
  final String guardianUid;
  final DateTime plannedPickup;
  final String? note;
  final PickupRequestStatus status;
  final DateTime createdAt;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final String? reviewNotes;
  final DateTime? expiresAt;

  const PickupRequestModel({
    required this.id,
    this.nurseryId = 'nursery_1',
    required this.childId,
    required this.contactId,
    this.guardianUid = '',
    required this.plannedPickup,
    this.note,
    this.status = PickupRequestStatus.pending,
    required this.createdAt,
    this.reviewedBy,
    this.reviewedAt,
    this.reviewNotes,
    this.expiresAt,
  });

  String get studentId => childId;

  bool get isExpired {
    if (status == PickupRequestStatus.expired) return true;
    final cutoff = expiresAt ?? plannedPickup.add(const Duration(hours: 4));
    return DateTime.now().isAfter(cutoff);
  }

  PickupRequestModel copyWith({
    String? id,
    String? nurseryId,
    String? childId,
    String? contactId,
    String? guardianUid,
    DateTime? plannedPickup,
    String? note,
    PickupRequestStatus? status,
    DateTime? createdAt,
    String? reviewedBy,
    DateTime? reviewedAt,
    String? reviewNotes,
    DateTime? expiresAt,
  }) {
    return PickupRequestModel(
      id: id ?? this.id,
      nurseryId: nurseryId ?? this.nurseryId,
      childId: childId ?? this.childId,
      contactId: contactId ?? this.contactId,
      guardianUid: guardianUid ?? this.guardianUid,
      plannedPickup: plannedPickup ?? this.plannedPickup,
      note: note ?? this.note,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewNotes: reviewNotes ?? this.reviewNotes,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nurseryId': nurseryId,
      'studentId': childId,
      'childId': childId,
      'contactId': contactId,
      'guardianUid': guardianUid,
      'plannedPickup': plannedPickup.toIso8601String(),
      if (note != null) 'note': note,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      if (reviewedBy != null) 'reviewedBy': reviewedBy,
      if (reviewedAt != null) 'reviewedAt': reviewedAt!.toIso8601String(),
      if (reviewNotes != null) 'reviewNotes': reviewNotes,
      if (expiresAt != null) 'expiresAt': expiresAt!.toIso8601String(),
    };
  }

  factory PickupRequestModel.fromMap(
    Map<String, dynamic> map, [
    String? docId,
  ]) {
    final rawPlanned = map['plannedPickup'];
    final plannedPickup = rawPlanned is DateTime
        ? rawPlanned
        : DateTime.tryParse(rawPlanned?.toString() ?? '') ?? DateTime.now();

    final rawCreated = map['createdAt'];
    final createdAt = rawCreated is DateTime
        ? rawCreated
        : DateTime.tryParse(rawCreated?.toString() ?? '') ?? DateTime.now();

    final rawReviewedAt = map['reviewedAt'];
    final reviewedAt = rawReviewedAt == null
        ? null
        : (rawReviewedAt is DateTime
              ? rawReviewedAt
              : DateTime.tryParse(rawReviewedAt.toString()));

    final rawExp = map['expiresAt'];
    final expiresAt = rawExp == null
        ? null
        : (rawExp is DateTime ? rawExp : DateTime.tryParse(rawExp.toString()));

    return PickupRequestModel(
      id: docId ?? (map['id'] as String? ?? ''),
      nurseryId: (map['nurseryId'] as String?) ?? 'nursery_1',
      childId: (map['studentId'] ?? map['childId'] ?? '') as String,
      contactId: (map['contactId'] as String?) ?? '',
      guardianUid: (map['guardianUid'] as String?) ?? '',
      plannedPickup: plannedPickup,
      note: map['note'] as String?,
      status: PickupRequestStatus.fromString(map['status'] as String?),
      createdAt: createdAt,
      reviewedBy: map['reviewedBy'] as String?,
      reviewedAt: reviewedAt,
      reviewNotes: map['reviewNotes'] as String?,
      expiresAt: expiresAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    nurseryId,
    childId,
    contactId,
    guardianUid,
    plannedPickup,
    note,
    status,
    createdAt,
    reviewedBy,
    reviewedAt,
    reviewNotes,
    expiresAt,
  ];
}
