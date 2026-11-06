import 'user_role.dart';

/// Typed User Profile model for SmartNest mock authentication.
/// Supports role-specific details for Parent, Teacher, and Admin.
class UserProfileModel {
  final String id;
  final String fullName;
  final String email;
  final UserRole role;
  final String phoneNumber;
  final String? profilePicUrl;
  final String avatarEmoji;
  final String accountStatus; // 'Active', 'Pending Verification', etc.
  final DateTime? createdAt;

  // Role-specific fields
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
    this.linkedChildren = const [],
    this.assignedClassroom,
    this.nurseryInfo,
    this.preferredLanguage = 'English',
    this.pushNotificationsEnabled = true,
    this.activityAlertsEnabled = true,
  });

  DateTime get creationDate => createdAt ?? DateTime(2026, 1, 1);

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
