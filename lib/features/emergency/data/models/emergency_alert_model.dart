// SPDX-License-Identifier: MIT

import 'package:equatable/equatable.dart';

enum EmergencyCategory {
  medical,
  fireEvacuation,
  severeWeather,
  securityConcern,
  generalSafety,
}

enum EmergencyAudience {
  allParents,
  allTeachers,
  classroomParents,
  classroomTeachers,
  everyone,
}

enum EmergencyStatus { draft, activeDemo, resolvedDemo, cancelledDemo }

enum EmergencyImportance { normal, important }

class EmergencyAlertModel extends Equatable {
  final String id;
  final String title;
  final String description;
  final EmergencyCategory category;
  final EmergencyAudience audience;
  final String? classroomId; // optional, when audience is classroom specific
  final EmergencyStatus status;
  final EmergencyImportance importance;
  final DateTime createdAt;
  final DateTime eventTimestamp; // when the (simulated) incident occurs
  final String createdByUserId; // mock admin/teacher id
  final String? safetyInstructions; // optional extra guidance

  const EmergencyAlertModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.audience,
    this.classroomId,
    required this.status,
    required this.importance,
    required this.createdAt,
    required this.eventTimestamp,
    required this.createdByUserId,
    this.safetyInstructions,
  });

  EmergencyAlertModel copyWith({
    String? title,
    String? description,
    EmergencyCategory? category,
    EmergencyAudience? audience,
    String? classroomId,
    EmergencyStatus? status,
    EmergencyImportance? importance,
    DateTime? createdAt,
    DateTime? eventTimestamp,
    String? safetyInstructions,
  }) {
    return EmergencyAlertModel(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      audience: audience ?? this.audience,
      classroomId: classroomId ?? this.classroomId,
      status: status ?? this.status,
      importance: importance ?? this.importance,
      createdAt: createdAt ?? this.createdAt,
      eventTimestamp: eventTimestamp ?? this.eventTimestamp,
      createdByUserId: createdByUserId,
      safetyInstructions: safetyInstructions ?? this.safetyInstructions,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        category,
        audience,
        classroomId,
        status,
        importance,
        createdAt,
        eventTimestamp,
        createdByUserId,
        safetyInstructions,
      ];
}

