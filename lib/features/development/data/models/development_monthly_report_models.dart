import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../data/models/child_observation_model.dart';
import 'development_models.dart';

/// The review and publication lifecycle for child development monthly reports.
enum DevelopmentReportStatus {
  draft,
  approved,
  published;

  static DevelopmentReportStatus fromString(String? value) {
    switch (value?.toLowerCase().trim()) {
      case 'approved':
      case 'ready for review':
      case 'readyforreview':
        return DevelopmentReportStatus.approved;
      case 'published':
      case 'parent-visible':
      case 'parentvisible':
        return DevelopmentReportStatus.published;
      case 'draft':
      default:
        return DevelopmentReportStatus.draft;
    }
  }

  String get displayName {
    switch (this) {
      case DevelopmentReportStatus.draft:
        return 'Draft';
      case DevelopmentReportStatus.approved:
        return 'Approved';
      case DevelopmentReportStatus.published:
        return 'Published';
    }
  }

  bool get isParentVisible => this == DevelopmentReportStatus.published;
}

/// Identifies a child, year, and month reporting scope with deterministic bounds.
class DevelopmentMonthScope {
  final String studentId;
  final int year;
  final int month;
  final Duration timeZoneOffset;

  DevelopmentMonthScope({
    required this.studentId,
    required this.year,
    required this.month,
    this.timeZoneOffset = Duration.zero,
  }) {
    if (studentId.trim().isEmpty) {
      throw ArgumentError.value(studentId, 'studentId', 'must not be empty');
    }
    if (year < 2000 || year > 2100) {
      throw ArgumentError.value(year, 'year', 'must be between 2000 and 2100');
    }
    if (month < 1 || month > 12) {
      throw ArgumentError.value(month, 'month', 'must be between 1 and 12');
    }
  }

  /// Canonical document ID format: `{studentId_yyyyMM}`
  String get reportId =>
      '${studentId.trim()}_$year${month.toString().padLeft(2, '0')}';

  String get monthKey => '$year${month.toString().padLeft(2, '0')}';

  /// Inclusive start of the month in UTC, adjusted by the nursery timezone offset.
  DateTime get fromUtc {
    final localStart = DateTime.utc(year, month, 1);
    return localStart.subtract(timeZoneOffset);
  }

  /// Inclusive end of the month in UTC, adjusted by the nursery timezone offset.
  DateTime get toUtc {
    final nextMonthLocal = month == 12
        ? DateTime.utc(year + 1, 1, 1)
        : DateTime.utc(year, month + 1, 1);
    final localEnd = nextMonthLocal.subtract(const Duration(milliseconds: 1));
    return localEnd.subtract(timeZoneOffset);
  }

  String get monthLabel {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[month - 1]} $year';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DevelopmentMonthScope &&
          runtimeType == other.runtimeType &&
          studentId == other.studentId &&
          year == other.year &&
          month == other.month &&
          timeZoneOffset == other.timeZoneOffset;

  @override
  int get hashCode => Object.hash(studentId, year, month, timeZoneOffset);

  @override
  String toString() => 'DevelopmentMonthScope($reportId)';
}

/// Category metadata and computed child-specific monthly statistics.
class MonthlyCategorySummary {
  final DevelopmentCategoryType type;
  final int observationCount;
  final LearningObservationIndicator latestIndicator;
  final String latestObservationSnippet;
  final DateTime? latestDate;
  final List<String> observationIds;

  const MonthlyCategorySummary({
    required this.type,
    required this.observationCount,
    required this.latestIndicator,
    this.latestObservationSnippet = '',
    this.latestDate,
    this.observationIds = const [],
  });

  Map<String, dynamic> toMap() => {
    'category': type.name,
    'categoryDisplayName': type.displayName,
    'observationCount': observationCount,
    'latestIndicator': latestIndicator.name,
    'latestObservationSnippet': latestObservationSnippet,
    'latestDate': latestDate?.toIso8601String(),
    'observationIds': observationIds,
  };

  factory MonthlyCategorySummary.fromMap(Map<String, dynamic> map) {
    return MonthlyCategorySummary(
      type: DevelopmentCategoryType.fromString(
        map['category']?.toString() ?? '',
      ),
      observationCount: (map['observationCount'] as num?)?.toInt() ?? 0,
      latestIndicator: _parseIndicator(map['latestIndicator']),
      latestObservationSnippet:
          map['latestObservationSnippet']?.toString() ?? '',
      latestDate: _parseDateTime(map['latestDate']),
      observationIds:
          (map['observationIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}

/// Summary of school activity participation records for the month.
class MonthlyActivitySummary {
  final int totalCount;
  final Map<String, int> categoryCounts;
  final List<String> activityIds;

  const MonthlyActivitySummary({
    required this.totalCount,
    this.categoryCounts = const {},
    this.activityIds = const [],
  });

  Map<String, dynamic> toMap() => {
    'totalCount': totalCount,
    'categoryCounts': categoryCounts,
    'activityIds': activityIds,
  };

  factory MonthlyActivitySummary.fromMap(Map<String, dynamic> map) {
    final rawCounts = map['categoryCounts'];
    final categoryCounts = <String, int>{};
    if (rawCounts is Map) {
      for (final entry in rawCounts.entries) {
        categoryCounts[entry.key.toString()] =
            (entry.value as num?)?.toInt() ?? 0;
      }
    }
    return MonthlyActivitySummary(
      totalCount: (map['totalCount'] as num?)?.toInt() ?? 0,
      categoryCounts: categoryCounts,
      activityIds:
          (map['activityIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}

/// Growth passport highlight included in the monthly report.
class MonthlyPassportHighlight {
  final String id;
  final String sourceObservationId;
  final DevelopmentCategoryType category;
  final String caption;
  final String assetRef;
  final String stampEmoji;
  final DateTime updatedAt;

  const MonthlyPassportHighlight({
    required this.id,
    required this.sourceObservationId,
    required this.category,
    required this.caption,
    required this.assetRef,
    this.stampEmoji = '🌟',
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'sourceObservationId': sourceObservationId,
    'category': category.name,
    'caption': caption,
    'assetRef': assetRef,
    'stampEmoji': stampEmoji,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory MonthlyPassportHighlight.fromMap(Map<String, dynamic> map) {
    return MonthlyPassportHighlight(
      id: map['id']?.toString() ?? '',
      sourceObservationId: map['sourceObservationId']?.toString() ?? '',
      category: DevelopmentCategoryType.fromString(
        map['category']?.toString() ?? '',
      ),
      caption: map['caption']?.toString() ?? '',
      assetRef: map['assetRef']?.toString() ?? '',
      stampEmoji: map['stampEmoji']?.toString() ?? '🌟',
      updatedAt:
          _parseDateTime(map['updatedAt']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

/// Canonical monthly development report record stored at
/// `development_reports/{studentId_yyyyMM}`.
class DevelopmentMonthlyReportRecord {
  final String id;
  final String studentId;
  final String nurseryId;
  final String classroomId;
  final int year;
  final int month;
  final DevelopmentReportStatus status;
  final int version;
  final String teacherReflection;
  final String authorUid;
  final String? reviewedBy;
  final List<MonthlyCategorySummary> categorySummaries;
  final MonthlyActivitySummary activitySummary;
  final List<MonthlyPassportHighlight> passportHighlights;
  final List<String> evidenceObservationIds;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? publishedAt;

  const DevelopmentMonthlyReportRecord({
    required this.id,
    required this.studentId,
    required this.nurseryId,
    required this.classroomId,
    required this.year,
    required this.month,
    required this.status,
    required this.version,
    required this.teacherReflection,
    required this.authorUid,
    this.reviewedBy,
    required this.categorySummaries,
    required this.activitySummary,
    required this.passportHighlights,
    required this.evidenceObservationIds,
    required this.createdAt,
    required this.updatedAt,
    this.publishedAt,
  });

  bool get isParentVisible => status == DevelopmentReportStatus.published;

  int get totalObservations =>
      categorySummaries.fold<int>(0, (total, c) => total + c.observationCount);

  int get categoriesExploredCount =>
      categorySummaries.where((c) => c.observationCount > 0).length;

  DevelopmentMonthlyReportRecord copyWith({
    DevelopmentReportStatus? status,
    int? version,
    String? teacherReflection,
    String? reviewedBy,
    List<MonthlyCategorySummary>? categorySummaries,
    MonthlyActivitySummary? activitySummary,
    List<MonthlyPassportHighlight>? passportHighlights,
    List<String>? evidenceObservationIds,
    DateTime? updatedAt,
    DateTime? publishedAt,
  }) {
    return DevelopmentMonthlyReportRecord(
      id: id,
      studentId: studentId,
      nurseryId: nurseryId,
      classroomId: classroomId,
      year: year,
      month: month,
      status: status ?? this.status,
      version: version ?? this.version,
      teacherReflection: teacherReflection ?? this.teacherReflection,
      authorUid: authorUid,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      categorySummaries: categorySummaries ?? this.categorySummaries,
      activitySummary: activitySummary ?? this.activitySummary,
      passportHighlights: passportHighlights ?? this.passportHighlights,
      evidenceObservationIds:
          evidenceObservationIds ?? this.evidenceObservationIds,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      publishedAt: publishedAt ?? this.publishedAt,
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'id': id,
      'studentId': studentId,
      'nurseryId': nurseryId,
      'classroomId': classroomId,
      'year': year,
      'month': month,
      'reportingStatus': status.name,
      'version': version,
      'teacherReflection': teacherReflection,
      'authorUid': authorUid,
      if (reviewedBy != null) 'reviewedBy': reviewedBy,
      'categorySummaries': categorySummaries.map((c) => c.toMap()).toList(),
      'activitySummary': activitySummary.toMap(),
      'passportHighlights': passportHighlights.map((p) => p.toMap()).toList(),
      'evidenceObservationIds': evidenceObservationIds,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      if (publishedAt != null) 'publishedAt': Timestamp.fromDate(publishedAt!),
    };
  }

  factory DevelopmentMonthlyReportRecord.fromMap(Map<String, dynamic> data) {
    final rawCategories = data['categorySummaries'];
    final categorySummaries = <MonthlyCategorySummary>[];
    if (rawCategories is List) {
      for (final item in rawCategories) {
        if (item is Map) {
          categorySummaries.add(
            MonthlyCategorySummary.fromMap(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final rawActivity = data['activitySummary'];
    final activitySummary = rawActivity is Map
        ? MonthlyActivitySummary.fromMap(Map<String, dynamic>.from(rawActivity))
        : const MonthlyActivitySummary(totalCount: 0);

    final rawPassports = data['passportHighlights'];
    final passportHighlights = <MonthlyPassportHighlight>[];
    if (rawPassports is List) {
      for (final item in rawPassports) {
        if (item is Map) {
          passportHighlights.add(
            MonthlyPassportHighlight.fromMap(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final rawObservationIds = data['evidenceObservationIds'];
    final evidenceObservationIds = rawObservationIds is List
        ? rawObservationIds.map((e) => e.toString()).toList()
        : <String>[];

    final statusString =
        data['reportingStatus']?.toString() ?? data['status']?.toString();

    return DevelopmentMonthlyReportRecord(
      id: data['id']?.toString() ?? '',
      studentId: data['studentId']?.toString() ?? '',
      nurseryId: data['nurseryId']?.toString() ?? '',
      classroomId:
          data['classroomId']?.toString() ?? data['classId']?.toString() ?? '',
      year: (data['year'] as num?)?.toInt() ?? 2026,
      month: (data['month'] as num?)?.toInt() ?? 1,
      status: DevelopmentReportStatus.fromString(statusString),
      version: (data['version'] as num?)?.toInt() ?? 1,
      teacherReflection: data['teacherReflection']?.toString() ?? '',
      authorUid: data['authorUid']?.toString() ?? '',
      reviewedBy: data['reviewedBy']?.toString(),
      categorySummaries: categorySummaries,
      activitySummary: activitySummary,
      passportHighlights: passportHighlights,
      evidenceObservationIds: evidenceObservationIds,
      createdAt: _parseDateTime(data['createdAt']) ?? DateTime.now(),
      updatedAt: _parseDateTime(data['updatedAt']) ?? DateTime.now(),
      publishedAt: _parseDateTime(data['publishedAt']),
    );
  }
}

DateTime? _parseDateTime(Object? value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

LearningObservationIndicator _parseIndicator(Object? value) {
  final clean = value
      ?.toString()
      .toLowerCase()
      .replaceAll('-', '')
      .replaceAll('_', '');
  switch (clean) {
    case 'exploring':
      return LearningObservationIndicator.exploring;
    case 'practicing':
      return LearningObservationIndicator.practicing;
    case 'showingconfidence':
      return LearningObservationIndicator.showingConfidence;
    default:
      return LearningObservationIndicator.notObserved;
  }
}
