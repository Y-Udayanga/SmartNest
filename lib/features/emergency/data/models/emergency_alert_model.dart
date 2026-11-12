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

enum EmergencyStatus {
  draft,
  activeDemo,
  resolvedDemo,
  cancelledDemo,
  active,
  resolved,
  cancelled;

  bool get isDraft => this == EmergencyStatus.draft;
  bool get isActive =>
      this == EmergencyStatus.active || this == EmergencyStatus.activeDemo;
  bool get isResolved =>
      this == EmergencyStatus.resolved || this == EmergencyStatus.resolvedDemo;
  bool get isCancelled =>
      this == EmergencyStatus.cancelled ||
      this == EmergencyStatus.cancelledDemo;
}

enum EmergencyImportance { normal, important }

enum EmergencySeverity {
  low,
  medium,
  high,
  critical;

  static EmergencySeverity fromString(String? raw) {
    switch (raw?.toLowerCase()) {
      case 'low':
        return EmergencySeverity.low;
      case 'high':
        return EmergencySeverity.high;
      case 'critical':
        return EmergencySeverity.critical;
      case 'medium':
      default:
        return EmergencySeverity.medium;
    }
  }
}

/// An immutable record of an administrative or staff action taken on an incident.
class EmergencyAlertAuditEntry extends Equatable {
  final String action; // 'created', 'activated', 'resolved', 'cancelled'
  final String actorUid;
  final String actorRole;
  final DateTime timestamp;
  final String? note;

  const EmergencyAlertAuditEntry({
    required this.action,
    required this.actorUid,
    required this.actorRole,
    required this.timestamp,
    this.note,
  });

  Map<String, dynamic> toMap() => {
    'action': action,
    'actorUid': actorUid,
    'actorRole': actorRole,
    'timestamp': timestamp.toIso8601String(),
    if (note != null) 'note': note,
  };

  factory EmergencyAlertAuditEntry.fromMap(Map<String, dynamic> map) {
    final rawTs = map['timestamp'];
    final dt = rawTs is DateTime
        ? rawTs
        : DateTime.tryParse(rawTs?.toString() ?? '') ?? DateTime.now();
    return EmergencyAlertAuditEntry(
      action: map['action'] as String? ?? 'unknown',
      actorUid: map['actorUid'] as String? ?? '',
      actorRole: map['actorRole'] as String? ?? '',
      timestamp: dt,
      note: map['note'] as String?,
    );
  }

  @override
  List<Object?> get props => [action, actorUid, actorRole, timestamp, note];
}

class EmergencyAlertModel extends Equatable {
  final String id;
  final String nurseryId;
  final String title;
  final String description;
  final EmergencyCategory category;
  final EmergencyAudience audience;
  final String? classroomId; // optional, when audience is classroom specific
  final EmergencyStatus status;
  final EmergencyImportance importance;
  final EmergencySeverity severity;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime eventTimestamp; // when the (simulated) incident occurs
  final String createdByUserId; // verified admin/teacher auth uid
  final String? safetyInstructions; // optional extra guidance
  final bool
  isSimulated; // Requirement 3: development UI label simulated events
  final String dispatchStatus; // e.g. 'simulated_no_dispatch'
  final DateTime? resolvedAt;
  final String? resolutionNote;
  final List<EmergencyAlertAuditEntry> auditTrail;

  EmergencyAlertModel({
    required this.id,
    this.nurseryId = 'nursery_1',
    required this.title,
    required this.description,
    required this.category,
    required this.audience,
    this.classroomId,
    required this.status,
    required this.importance,
    this.severity = EmergencySeverity.medium,
    required this.createdAt,
    DateTime? updatedAt,
    required this.eventTimestamp,
    required this.createdByUserId,
    this.safetyInstructions,
    this.isSimulated = true,
    this.dispatchStatus = 'simulated_no_dispatch',
    this.resolvedAt,
    this.resolutionNote,
    List<EmergencyAlertAuditEntry>? auditTrail,
  }) : updatedAt = updatedAt ?? createdAt,
       auditTrail = List.unmodifiable(
         auditTrail ??
             [
               EmergencyAlertAuditEntry(
                 action: 'created',
                 actorUid: createdByUserId,
                 actorRole: 'staff',
                 timestamp: createdAt,
               ),
             ],
       );

  String get simulationLabel => isSimulated ? '[SIMULATED] $title' : title;

  EmergencyAlertModel copyWith({
    String? id,
    String? nurseryId,
    String? title,
    String? description,
    EmergencyCategory? category,
    EmergencyAudience? audience,
    String? classroomId,
    EmergencyStatus? status,
    EmergencyImportance? importance,
    EmergencySeverity? severity,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? eventTimestamp,
    String? createdByUserId,
    String? safetyInstructions,
    bool? isSimulated,
    String? dispatchStatus,
    DateTime? resolvedAt,
    String? resolutionNote,
    List<EmergencyAlertAuditEntry>? auditTrail,
  }) {
    return EmergencyAlertModel(
      id: id ?? this.id,
      nurseryId: nurseryId ?? this.nurseryId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      audience: audience ?? this.audience,
      classroomId: classroomId ?? this.classroomId,
      status: status ?? this.status,
      importance: importance ?? this.importance,
      severity: severity ?? this.severity,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      eventTimestamp: eventTimestamp ?? this.eventTimestamp,
      createdByUserId: createdByUserId ?? this.createdByUserId,
      safetyInstructions: safetyInstructions ?? this.safetyInstructions,
      isSimulated: isSimulated ?? this.isSimulated,
      dispatchStatus: dispatchStatus ?? this.dispatchStatus,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      resolutionNote: resolutionNote ?? this.resolutionNote,
      auditTrail: auditTrail ?? this.auditTrail,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nurseryId': nurseryId,
      'title': title,
      'description': description,
      'category': category.name,
      'audience': audience.name,
      if (classroomId != null) 'classroomId': classroomId,
      'status': status.name,
      'importance': importance.name,
      'severity': severity.name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'eventTimestamp': eventTimestamp.toIso8601String(),
      'createdByUserId': createdByUserId,
      if (safetyInstructions != null) 'safetyInstructions': safetyInstructions,
      'isSimulated': isSimulated,
      'dispatchStatus': dispatchStatus,
      if (resolvedAt != null) 'resolvedAt': resolvedAt!.toIso8601String(),
      if (resolutionNote != null) 'resolutionNote': resolutionNote,
      'auditTrail': auditTrail.map((e) => e.toMap()).toList(),
    };
  }

  factory EmergencyAlertModel.fromMap(
    Map<String, dynamic> map, [
    String? docId,
  ]) {
    final rawCreatedAt = map['createdAt'];
    final createdAt = rawCreatedAt is DateTime
        ? rawCreatedAt
        : DateTime.tryParse(rawCreatedAt?.toString() ?? '') ?? DateTime.now();

    final rawUpdatedAt = map['updatedAt'];
    final updatedAt = rawUpdatedAt is DateTime
        ? rawUpdatedAt
        : DateTime.tryParse(rawUpdatedAt?.toString() ?? '') ?? createdAt;

    final rawEventTs = map['eventTimestamp'];
    final eventTimestamp = rawEventTs is DateTime
        ? rawEventTs
        : DateTime.tryParse(rawEventTs?.toString() ?? '') ?? createdAt;

    final rawResolvedAt = map['resolvedAt'];
    final resolvedAt = rawResolvedAt == null
        ? null
        : (rawResolvedAt is DateTime
              ? rawResolvedAt
              : DateTime.tryParse(rawResolvedAt.toString()));

    final categoryName = map['category'] as String?;
    final category = EmergencyCategory.values.firstWhere(
      (c) => c.name.toLowerCase() == categoryName?.toLowerCase(),
      orElse: () => EmergencyCategory.generalSafety,
    );

    final audienceName = map['audience'] as String?;
    final audience = EmergencyAudience.values.firstWhere(
      (a) => a.name.toLowerCase() == audienceName?.toLowerCase(),
      orElse: () => EmergencyAudience.everyone,
    );

    final statusName = map['status'] as String?;
    final status = EmergencyStatus.values.firstWhere(
      (s) => s.name.toLowerCase() == statusName?.toLowerCase(),
      orElse: () => EmergencyStatus.active,
    );

    final importanceName = map['importance'] as String?;
    final importance = EmergencyImportance.values.firstWhere(
      (i) => i.name.toLowerCase() == importanceName?.toLowerCase(),
      orElse: () => EmergencyImportance.important,
    );

    final severityName = map['severity'] as String?;
    final severity = EmergencySeverity.fromString(severityName);

    final rawAudit = map['auditTrail'];
    List<EmergencyAlertAuditEntry> auditList = [];
    if (rawAudit is List) {
      auditList = rawAudit
          .whereType<Map<String, dynamic>>()
          .map((m) => EmergencyAlertAuditEntry.fromMap(m))
          .toList();
    }

    final authorUid =
        (map['createdByUserId'] ?? map['authorUid'] ?? '') as String;

    return EmergencyAlertModel(
      id: docId ?? (map['id'] as String? ?? ''),
      nurseryId: (map['nurseryId'] as String?) ?? 'nursery_1',
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      category: category,
      audience: audience,
      classroomId: map['classroomId'] as String?,
      status: status,
      importance: importance,
      severity: severity,
      createdAt: createdAt,
      updatedAt: updatedAt,
      eventTimestamp: eventTimestamp,
      createdByUserId: authorUid,
      safetyInstructions: map['safetyInstructions'] as String?,
      isSimulated: (map['isSimulated'] as bool?) ?? true,
      dispatchStatus:
          (map['dispatchStatus'] as String?) ?? 'simulated_no_dispatch',
      resolvedAt: resolvedAt,
      resolutionNote: map['resolutionNote'] as String?,
      auditTrail: auditList.isEmpty ? null : auditList,
    );
  }

  @override
  List<Object?> get props => [
    id,
    nurseryId,
    title,
    description,
    category,
    audience,
    classroomId,
    status,
    importance,
    severity,
    createdAt,
    updatedAt,
    eventTimestamp,
    createdByUserId,
    safetyInstructions,
    isSimulated,
    dispatchStatus,
    resolvedAt,
    resolutionNote,
    auditTrail,
  ];
}
