import 'package:cloud_firestore/cloud_firestore.dart';

import 'development_models.dart';

/// Prohibited clinical, behavioral, or developmental diagnostic terms.
///
/// SmartNest strictly enforces that AI recommendations and educator reflections
/// remain positive, supportive, play-based invitations and NEVER provide
/// medical, behavioral, or developmental diagnoses.
class RecommendationSafetyValidator {
  static const List<String> prohibitedDiagnosticTerms = [
    'autism',
    'autistic',
    'adhd',
    'add',
    'deficit',
    'disorder',
    'delayed',
    'delay',
    'abnormal',
    'retarded',
    'pathology',
    'pathological',
    'syndrome',
    'clinical',
    'diagnose',
    'diagnosis',
    'diagnostic',
    'dyspraxia',
    'dyslexia',
    'sensory processing disorder',
    'mental age',
    'iq',
    'deficiency',
    'handicap',
    'impairment',
    'atypical development',
    'behavioral issue',
    'behavior problem',
    'maladjusted',
  ];

  /// Checks whether [text] contains any prohibited diagnostic terminology.
  static bool isSafe(String text) {
    final lower = text.toLowerCase();
    for (final term in prohibitedDiagnosticTerms) {
      // Word boundary match check
      final regex = RegExp(r'\b' + RegExp.escape(term) + r'\b');
      if (regex.hasMatch(lower)) {
        return false;
      }
    }
    return true;
  }

  /// Throws [RecommendationSafetyException] if [text] violates diagnostic safety guidelines.
  static void ensureSafe(String text, {String fieldName = 'content'}) {
    final lower = text.toLowerCase();
    for (final term in prohibitedDiagnosticTerms) {
      final regex = RegExp(r'\b' + RegExp.escape(term) + r'\b');
      if (regex.hasMatch(lower)) {
        throw RecommendationSafetyException(
          'Recommendation $fieldName contains prohibited diagnostic or clinical term "$term". '
          'SmartNest learning recommendations must remain strengths-based and educational without diagnoses.',
          term,
        );
      }
    }
  }
}

/// Thrown when recommendation content violates medical or diagnostic safety rules.
class RecommendationSafetyException implements Exception {
  final String message;
  final String prohibitedTerm;

  const RecommendationSafetyException(this.message, this.prohibitedTerm);

  @override
  String toString() => 'RecommendationSafetyException: $message';
}

/// Metadata attributing AI narrative generation to a verified model and reviewing educator.
class RecommendationAiAttribution {
  final String modelUsed;
  final String? aiResultId;
  final String reviewedBy;
  final DateTime reviewedAt;
  final bool isEducatorEdited;
  final String? originalAiText;

  const RecommendationAiAttribution({
    required this.modelUsed,
    this.aiResultId,
    required this.reviewedBy,
    required this.reviewedAt,
    this.isEducatorEdited = false,
    this.originalAiText,
  });

  Map<String, dynamic> toMap() => {
    'modelUsed': modelUsed,
    if (aiResultId != null) 'aiResultId': aiResultId,
    'reviewedBy': reviewedBy,
    'reviewedAt': reviewedAt.toIso8601String(),
    'isEducatorEdited': isEducatorEdited,
    if (originalAiText != null) 'originalAiText': originalAiText,
  };

  factory RecommendationAiAttribution.fromMap(Map<String, dynamic> map) {
    return RecommendationAiAttribution(
      modelUsed: map['modelUsed']?.toString() ?? 'gemini-3.8-flash',
      aiResultId: map['aiResultId']?.toString(),
      reviewedBy: map['reviewedBy']?.toString() ?? 'educator',
      reviewedAt:
          _parseDateTime(map['reviewedAt']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      isEducatorEdited: map['isEducatorEdited'] == true,
      originalAiText: map['originalAiText']?.toString(),
    );
  }
}

/// Safe, source-linked educational home learning recommendation.
class DevelopmentLearningRecommendation {
  final String id;
  final String studentId;
  final String nurseryId;
  final String title;
  final String description;
  final String homeFollowUpActivity;
  final DevelopmentCategoryType category;
  final String ageBand;
  final int durationMinutes;
  final List<String> materials;
  final List<String> steps;
  final List<String> sourceObservationIds;
  final List<DevelopmentCategoryType> supportingCategories;
  final String parentExplanation;
  final RecommendationAiAttribution? attribution;
  final bool isApproved;
  final bool isPublished;
  final DateTime createdAt;
  final DateTime updatedAt;

  DevelopmentLearningRecommendation({
    required this.id,
    required this.studentId,
    required this.nurseryId,
    required this.title,
    required this.description,
    required this.homeFollowUpActivity,
    required this.category,
    this.ageBand = 'Ages 3–5',
    this.durationMinutes = 15,
    this.materials = const [],
    this.steps = const [],
    this.sourceObservationIds = const [],
    this.supportingCategories = const [],
    required this.parentExplanation,
    this.attribution,
    this.isApproved = true,
    this.isPublished = true,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now() {
    // Validate that recommendation does not contain medical or diagnostic terms
    RecommendationSafetyValidator.ensureSafe(title, fieldName: 'title');
    RecommendationSafetyValidator.ensureSafe(
      description,
      fieldName: 'description',
    );
    RecommendationSafetyValidator.ensureSafe(
      homeFollowUpActivity,
      fieldName: 'homeFollowUpActivity',
    );
    RecommendationSafetyValidator.ensureSafe(
      parentExplanation,
      fieldName: 'parentExplanation',
    );
  }

  DevelopmentLearningRecommendation copyWith({
    String? title,
    String? description,
    String? homeFollowUpActivity,
    DevelopmentCategoryType? category,
    String? ageBand,
    int? durationMinutes,
    List<String>? materials,
    List<String>? steps,
    List<String>? sourceObservationIds,
    List<DevelopmentCategoryType>? supportingCategories,
    String? parentExplanation,
    RecommendationAiAttribution? attribution,
    bool? isApproved,
    bool? isPublished,
    DateTime? updatedAt,
  }) {
    return DevelopmentLearningRecommendation(
      id: id,
      studentId: studentId,
      nurseryId: nurseryId,
      title: title ?? this.title,
      description: description ?? this.description,
      homeFollowUpActivity: homeFollowUpActivity ?? this.homeFollowUpActivity,
      category: category ?? this.category,
      ageBand: ageBand ?? this.ageBand,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      materials: materials ?? this.materials,
      steps: steps ?? this.steps,
      sourceObservationIds: sourceObservationIds ?? this.sourceObservationIds,
      supportingCategories: supportingCategories ?? this.supportingCategories,
      parentExplanation: parentExplanation ?? this.parentExplanation,
      attribution: attribution ?? this.attribution,
      isApproved: isApproved ?? this.isApproved,
      isPublished: isPublished ?? this.isPublished,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'id': id,
      'studentId': studentId,
      'nurseryId': nurseryId,
      'title': title,
      'description': description,
      'homeFollowUpActivity': homeFollowUpActivity,
      'category': category.name,
      'ageBand': ageBand,
      'durationMinutes': durationMinutes,
      'materials': materials,
      'steps': steps,
      'sourceObservationIds': sourceObservationIds,
      'supportingCategories': supportingCategories.map((c) => c.name).toList(),
      'parentExplanation': parentExplanation,
      if (attribution != null) 'attribution': attribution!.toMap(),
      'isApproved': isApproved,
      'isPublished': isPublished,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory DevelopmentLearningRecommendation.fromMap(Map<String, dynamic> data) {
    final rawMaterials = data['materials'];
    final materials = rawMaterials is List
        ? rawMaterials.map((e) => e.toString()).toList()
        : <String>[];

    final rawSteps = data['steps'];
    final steps = rawSteps is List
        ? rawSteps.map((e) => e.toString()).toList()
        : <String>[];

    final rawObsIds = data['sourceObservationIds'];
    final sourceObservationIds = rawObsIds is List
        ? rawObsIds.map((e) => e.toString()).toList()
        : <String>[];

    final rawCategories = data['supportingCategories'];
    final supportingCategories = <DevelopmentCategoryType>[];
    if (rawCategories is List) {
      for (final item in rawCategories) {
        supportingCategories.add(
          DevelopmentCategoryType.fromString(item.toString()),
        );
      }
    }

    final rawAttribution = data['attribution'];
    final attribution = rawAttribution is Map
        ? RecommendationAiAttribution.fromMap(
            Map<String, dynamic>.from(rawAttribution),
          )
        : null;

    return DevelopmentLearningRecommendation(
      id: data['id']?.toString() ?? '',
      studentId: data['studentId']?.toString() ?? '',
      nurseryId: data['nurseryId']?.toString() ?? '',
      title: data['title']?.toString() ?? '',
      description: data['description']?.toString() ?? '',
      homeFollowUpActivity: data['homeFollowUpActivity']?.toString() ?? '',
      category: DevelopmentCategoryType.fromString(
        data['category']?.toString() ?? '',
      ),
      ageBand: data['ageBand']?.toString() ?? 'Ages 3–5',
      durationMinutes: (data['durationMinutes'] as num?)?.toInt() ?? 15,
      materials: materials,
      steps: steps,
      sourceObservationIds: sourceObservationIds,
      supportingCategories: supportingCategories,
      parentExplanation: data['parentExplanation']?.toString() ?? '',
      attribution: attribution,
      isApproved: data['isApproved'] == true,
      isPublished: data['isPublished'] == true,
      createdAt: _parseDateTime(data['createdAt']),
      updatedAt: _parseDateTime(data['updatedAt']),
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
