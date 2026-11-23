// SPDX-License-Identifier: MIT

import 'package:equatable/equatable.dart';

enum SupportCategory {
  account,
  technical,
  feedback,
  other;

  static SupportCategory fromString(String? raw) {
    if (raw == null) return SupportCategory.other;
    return SupportCategory.values.firstWhere(
      (c) => c.name.toLowerCase() == raw.toLowerCase(),
      orElse: () => SupportCategory.other,
    );
  }
}

enum SupportStatus {
  submitted,
  underReview,
  closed,
  submittedDemo,
  underReviewDemo,
  closedDemo;

  static SupportStatus fromString(String? raw) {
    if (raw == null) return SupportStatus.submitted;
    return SupportStatus.values.firstWhere(
      (s) => s.name.toLowerCase() == raw.toLowerCase(),
      orElse: () => SupportStatus.submitted,
    );
  }

  bool get isClosed =>
      this == SupportStatus.closed || this == SupportStatus.closedDemo;
}

class SupportRequestModel extends Equatable {
  final String id;
  final String nurseryId;
  final String userId; // ownerUid
  final String userName;
  final String email;
  final SupportCategory category;
  final String subject;
  final String message;
  final String? screenshotUrl;
  final SupportStatus status;
  final String deliveryStatus; // e.g. 'persisted_no_email_dispatch'
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? resolutionNotes;

  const SupportRequestModel({
    required this.id,
    this.nurseryId = 'nursery_1',
    required this.userId,
    required this.userName,
    required this.email,
    required this.category,
    required this.subject,
    required this.message,
    this.screenshotUrl,
    this.status = SupportStatus.submittedDemo,
    this.deliveryStatus = 'persisted_no_email_dispatch',
    required this.createdAt,
    this.updatedAt,
    this.resolutionNotes,
  });

  String get ownerUid => userId;

  static String sanitizeContent(String text, {int maxLength = 2000}) {
    var sanitized = text
        .replaceAll(
          RegExp(
            r'<script\b[^<]*(?:(?!<\/script>)<[^<]*)*<\/script>',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r'<iframe\b[^<]*(?:(?!<\/iframe>)<[^<]*)*<\/iframe>',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'javascript:', caseSensitive: false), '')
        .trim();
    if (sanitized.length > maxLength) {
      sanitized = sanitized.substring(0, maxLength);
    }
    return sanitized;
  }

  SupportRequestModel copyWith({
    String? nurseryId,
    SupportStatus? status,
    String? subject,
    String? message,
    String? screenshotUrl,
    String? deliveryStatus,
    DateTime? updatedAt,
    String? resolutionNotes,
  }) {
    return SupportRequestModel(
      id: id,
      nurseryId: nurseryId ?? this.nurseryId,
      userId: userId,
      userName: userName,
      email: email,
      category: category,
      subject: subject ?? this.subject,
      message: message ?? this.message,
      screenshotUrl: screenshotUrl ?? this.screenshotUrl,
      status: status ?? this.status,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      resolutionNotes: resolutionNotes ?? this.resolutionNotes,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nurseryId': nurseryId,
      'userId': userId,
      'ownerUid': userId,
      'userName': userName,
      'email': email,
      'category': category.name,
      'subject': subject,
      'message': message,
      if (screenshotUrl != null) 'screenshotUrl': screenshotUrl,
      'status': status.name,
      'deliveryStatus': deliveryStatus,
      'createdAt': createdAt.toIso8601String(),
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
      if (resolutionNotes != null) 'resolutionNotes': resolutionNotes,
    };
  }

  factory SupportRequestModel.fromMap(
    Map<String, dynamic> map, [
    String? docId,
  ]) {
    final rawCreated = map['createdAt'];
    final createdAt = rawCreated is DateTime
        ? rawCreated
        : DateTime.tryParse(rawCreated?.toString() ?? '') ?? DateTime.now();

    final rawUpdated = map['updatedAt'];
    final updatedAt = rawUpdated is DateTime
        ? rawUpdated
        : DateTime.tryParse(rawUpdated?.toString() ?? '');

    final ownerUid = (map['ownerUid'] ?? map['userId'] ?? '') as String;

    return SupportRequestModel(
      id: docId ?? (map['id'] as String? ?? ''),
      nurseryId: (map['nurseryId'] as String?) ?? 'nursery_1',
      userId: ownerUid,
      userName: (map['userName'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      category: SupportCategory.fromString(map['category'] as String?),
      subject: (map['subject'] as String?) ?? '',
      message: (map['message'] as String?) ?? '',
      screenshotUrl: map['screenshotUrl'] as String?,
      status: SupportStatus.fromString(map['status'] as String?),
      deliveryStatus:
          (map['deliveryStatus'] as String?) ?? 'persisted_no_email_dispatch',
      createdAt: createdAt,
      updatedAt: updatedAt,
      resolutionNotes: map['resolutionNotes'] as String?,
    );
  }

  @override
  List<Object?> get props => [
    id,
    nurseryId,
    userId,
    userName,
    email,
    category,
    subject,
    message,
    screenshotUrl,
    status,
    deliveryStatus,
    createdAt,
    updatedAt,
    resolutionNotes,
  ];
}
