import 'package:cloud_firestore/cloud_firestore.dart';

import 'user_role.dart';

/// Typed User Profile model for SmartNest authentication.
/// Supports role-specific details for Parent, Teacher, and Admin,
/// and complies with the Frozen v1 Schema contract (`users/{uid}`).
class UserProfileModel {
  final String id;
  final String fullName;
  final String email;
  final UserRole role;
  final String phoneNumber;
  final String? profilePicUrl;
  final String avatarEmoji;
  final String
  accountStatus; // 'Active', 'Pending Verification', 'Suspended', 'Disabled'
  final DateTime? createdAt;

  // Frozen v1 schema tenant & authorization fields
  final String? nurseryId;
  final List<String> linkedStudentIds;
  final List<String> assignedClassroomIds;
  final bool isRoleVerified;
  final String? pendingRole;

  // Legacy/UI role-specific convenience fields
  final List<String> linkedChildren; // Parent: child IDs or child names
  final String?
  assignedClassroom; // Teacher: assigned class (e.g. 'Little Explorers')
  final String?
  nurseryInfo; // Admin: nursery branch info (e.g. 'SmartNest Central Branch')

  // Preferences
  final String preferredLanguage;
  final bool pushNotificationsEnabled;
  final bool activityAlertsEnabled;

  const UserProfileModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.phoneNumber = '+94 77 123 4567',
    this.profilePicUrl,
    this.avatarEmoji = '👤',
    this.accountStatus = 'Active',
    this.createdAt,
    this.nurseryId,
    this.linkedStudentIds = const [],
    this.assignedClassroomIds = const [],
    this.isRoleVerified = true,
    this.pendingRole,
    this.linkedChildren = const [],
    this.assignedClassroom,
    this.nurseryInfo,
    this.preferredLanguage = 'English',
    this.pushNotificationsEnabled = true,
    this.activityAlertsEnabled = true,
  });

  DateTime get creationDate => createdAt ?? DateTime(2026, 1, 1);

  /// Whether this account is pending administrator verification or lacks trusted claims
  bool get isPendingApproval =>
      !isRoleVerified ||
      accountStatus.toLowerCase().contains('pending') ||
      pendingRole != null;

  /// Creates a [UserProfileModel] from Firestore document data and decoded custom claims.
  /// Follows rule: custom claims dictate role authority, Firestore role is only a display mirror.
  factory UserProfileModel.fromFirestore({
    required String uid,
    required Map<String, dynamic> data,
    Map<String, dynamic>? claims,
    String? fallbackEmail,
    String? fallbackDisplayName,
  }) {
    // 1. Resolve role exclusively from trusted Custom Claims
    final claimRoleStr = claims?['role'] as String?;
    final verifiedRole = UserRole.tryParse(claimRoleStr);
    final isVerified = verifiedRole != null;

    // Server-maintained mirror role in Firestore
    final firestoreRoleStr = data['role'] as String?;
    final effectiveRole =
        verifiedRole ?? UserRole.tryParse(firestoreRoleStr) ?? UserRole.parent;

    // Date parsing
    DateTime? parsedCreatedAt;
    final createdRaw = data['createdAt'];
    if (createdRaw is Timestamp) {
      parsedCreatedAt = createdRaw.toDate();
    } else if (createdRaw is String) {
      parsedCreatedAt = DateTime.tryParse(createdRaw);
    }

    final nurseryId =
        claims?['nurseryId'] as String? ?? data['nurseryId'] as String?;

    final linkedStudentIds =
        (data['linkedStudentIds'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];

    final assignedClassroomIds =
        (data['assignedClassroomIds'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];

    final linkedChildren =
        (data['linkedChildren'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        linkedStudentIds;

    final accountStatus = isVerified
        ? (data['accountStatus'] as String? ?? 'Active')
        : 'Pending Verification';

    return UserProfileModel(
      id: uid,
      fullName:
          data['fullName'] as String? ??
          fallbackDisplayName ??
          'SmartNest User',
      email: data['email'] as String? ?? fallbackEmail ?? '',
      role: effectiveRole,
      phoneNumber: data['phoneNumber'] as String? ?? '+94 77 123 4567',
      profilePicUrl: data['profilePicUrl'] as String?,
      avatarEmoji: data['avatarEmoji'] as String? ?? '👤',
      accountStatus: accountStatus,
      createdAt: parsedCreatedAt,
      nurseryId: nurseryId,
      linkedStudentIds: linkedStudentIds,
      assignedClassroomIds: assignedClassroomIds,
      isRoleVerified: isVerified,
      pendingRole: isVerified ? null : (firestoreRoleStr ?? 'pending'),
      linkedChildren: linkedChildren,
      assignedClassroom: data['assignedClassroom'] as String?,
      nurseryInfo: data['nurseryInfo'] as String? ?? 'SmartNest Nursery',
      preferredLanguage: data['preferredLanguage'] as String? ?? 'English',
      pushNotificationsEnabled:
          data['pushNotificationsEnabled'] as bool? ?? true,
      activityAlertsEnabled: data['activityAlertsEnabled'] as bool? ?? true,
    );
  }

  /// Converts this profile to a Firestore map matching the frozen v1 schema.
  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'fullName': fullName,
      'email': email.toLowerCase(),
      'role': role.id,
      'phoneNumber': phoneNumber,
      'profilePicUrl': profilePicUrl,
      'avatarEmoji': avatarEmoji,
      'accountStatus': accountStatus,
      'nurseryId': nurseryId,
      'linkedStudentIds': linkedStudentIds.isNotEmpty
          ? linkedStudentIds
          : linkedChildren,
      'assignedClassroomIds': assignedClassroomIds,
      'assignedClassroom': assignedClassroom,
      'nurseryInfo': nurseryInfo,
      'preferredLanguage': preferredLanguage,
      'pushNotificationsEnabled': pushNotificationsEnabled,
      'activityAlertsEnabled': activityAlertsEnabled,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  UserProfileModel copyWith({
    String? id,
    String? fullName,
    String? email,
    UserRole? role,
    String? phoneNumber,
    String? profilePicUrl,
    String? avatarEmoji,
    String? accountStatus,
    DateTime? createdAt,
    String? nurseryId,
    List<String>? linkedStudentIds,
    List<String>? assignedClassroomIds,
    bool? isRoleVerified,
    String? pendingRole,
    List<String>? linkedChildren,
    String? assignedClassroom,
    String? nurseryInfo,
    String? preferredLanguage,
    bool? pushNotificationsEnabled,
    bool? activityAlertsEnabled,
  }) {
    return UserProfileModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role ?? this.role,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profilePicUrl: profilePicUrl ?? this.profilePicUrl,
      avatarEmoji: avatarEmoji ?? this.avatarEmoji,
      accountStatus: accountStatus ?? this.accountStatus,
      createdAt: createdAt ?? this.createdAt,
      nurseryId: nurseryId ?? this.nurseryId,
      linkedStudentIds: linkedStudentIds ?? this.linkedStudentIds,
      assignedClassroomIds: assignedClassroomIds ?? this.assignedClassroomIds,
      isRoleVerified: isRoleVerified ?? this.isRoleVerified,
      pendingRole: pendingRole ?? this.pendingRole,
      linkedChildren: linkedChildren ?? this.linkedChildren,
      assignedClassroom: assignedClassroom ?? this.assignedClassroom,
      nurseryInfo: nurseryInfo ?? this.nurseryInfo,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      pushNotificationsEnabled:
          pushNotificationsEnabled ?? this.pushNotificationsEnabled,
      activityAlertsEnabled:
          activityAlertsEnabled ?? this.activityAlertsEnabled,
    );
  }
}
