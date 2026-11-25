// SPDX-License-Identifier: MIT

import 'package:equatable/equatable.dart';

enum SupportCategory {
  account,
  technical,
  feedback,
  other,
}

enum SupportStatus { submittedDemo, underReviewDemo, closedDemo }

class SupportRequestModel extends Equatable {
  final String id;
  final String userId;
  final String userName;
  final String email;
  final SupportCategory category;
  final String subject;
  final String message;
  final String? screenshotUrl;
  final SupportStatus status;
  final DateTime createdAt;

  const SupportRequestModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.email,
    required this.category,
    required this.subject,
    required this.message,
    this.screenshotUrl,
    this.status = SupportStatus.submittedDemo,
    required this.createdAt,
  });

  SupportRequestModel copyWith({
    SupportStatus? status,
    String? subject,
    String? message,
    String? screenshotUrl,
  }) {
    return SupportRequestModel(
      id: id,
      userId: userId,
      userName: userName,
      email: email,
      category: category,
      subject: subject ?? this.subject,
      message: message ?? this.message,
      screenshotUrl: screenshotUrl ?? this.screenshotUrl,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        userName,
        email,
        category,
        subject,
        message,
        screenshotUrl,
        status,
        createdAt,
      ];
}

