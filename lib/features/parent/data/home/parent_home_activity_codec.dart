import '../../../../data/models/ai_insight_model.dart';
import '../dashboard/parent_dashboard_codec.dart';
import '../models/parent_directory_record.dart';

const int parentHomeSuggestionLimit = 40;
const int parentHomeAiSuggestionLimit = 20;
const int parentHomeProgressLimit = 40;

const parentHomeActivityOfflineMessage =
    'You are offline. This change was not saved.';

/// Parent-owned favorite and completion for one published suggestion.
class ParentActivityProgress {
  const ParentActivityProgress({
    required this.activityId,
    required this.studentId,
    required this.nurseryId,
    required this.favorite,
    required this.completed,
  });

  final String activityId;
  final String studentId;
  final String nurseryId;
  final bool favorite;
  final bool completed;
}

enum ParentActivityToggle { favorite, completed }

/// A published suggestion. [reviewedAi] is true only for an approved AI result.
class ParentHomeSuggestion {
  const ParentHomeSuggestion({
    required this.activity,
    required this.reviewedAi,
  });

  final HomeActivitySuggestion activity;
  final bool reviewedAi;
}

/// Published staff suggestion, or an AI suggestion that has been reviewed.
///
/// Favorite and completion on the source document are ignored. Those belong
/// to the signed-in parent's progress document.
ParentHomeSuggestion? decodeParentHomeSuggestion({
  required ParentDashboardDocument document,
  required String studentId,
  required String nurseryId,
}) {
  final data = document.data;
  if (readOptionalString(data['publicationStatus']) != 'published') {
    return null;
  }
  if (readOptionalString(data['nurseryId']) != nurseryId.trim()) return null;
  if (!_visibleToStudent(data, studentId)) return null;
  if (!_sourceAllowed(data)) return null;

  final title = readOptionalString(data['title']);
  final description = readOptionalString(data['description']);
  final category = readOptionalString(data['category']);
  if (title == null || description == null || category == null) return null;
  if (!_categories.contains(category)) return null;
  final id = document.id.trim();
  if (id.isEmpty || id.contains('/')) return null;

  return ParentHomeSuggestion(
    reviewedAi: readOptionalString(data['source']) == 'ai',
    activity: HomeActivitySuggestion(
      id: id,
      title: title,
      description: description,
      ageRange: readOptionalString(data['ageRange']) ?? '3 - 5 yrs',
      category: category,
      duration: readOptionalString(data['duration']) ?? '15 mins',
      difficulty: readOptionalString(data['difficulty']) ?? 'Easy',
      materials: _texts(data['materials']),
      instructions: _texts(data['instructions']),
      learningObjectives: _texts(data['learningObjectives']),
      safetyNotes: readOptionalString(data['safetyNotes']) ?? 'Adult supervision is recommended. Ensure non-toxic, age-appropriate items.',
      parentGuidance:
          readOptionalString(data['parentGuidance']) ??
          'Follow your child’s natural curiosity and keep the session playful.',
      imageReference: readOptionalString(data['imageReference']),
      illustrationEmoji: readOptionalString(data['illustrationEmoji']) ?? '🎨',
      recommendationReason:
          readOptionalString(data['recommendationReason']) ??
          'Published for your nursery.',
      relatedClassroomSkill:
          readOptionalString(data['relatedClassroomSkill']) ?? '',
      targetChildId: _onlyStudent(data, studentId),
    ),
  );
}

ParentActivityProgress? decodeParentActivityProgress({
  required String documentId,
  required Map<String, dynamic> data,
  required String studentId,
  required String nurseryId,
}) {
  final activityId = readOptionalString(data['activityId']);
  if (activityId == null || activityId != documentId.trim()) return null;
  if (activityId.contains('/')) return null;
  if (readOptionalString(data['studentId']) != studentId.trim()) return null;
  if (readOptionalString(data['nurseryId']) != nurseryId.trim()) return null;
  return ParentActivityProgress(
    activityId: activityId,
    studentId: studentId.trim(),
    nurseryId: nurseryId.trim(),
    favorite: data['favorite'] == true,
    completed: data['completed'] == true,
  );
}

List<ParentHomeSuggestion> keepParentHomeSuggestions(
  List<ParentHomeSuggestion> activities, {
  required String studentId,
}) {
  final id = studentId.trim();
  return List<ParentHomeSuggestion>.unmodifiable(
    activities.where((item) {
      final target = item.activity.targetChildId;
      return target == null || target == id;
    }),
  );
}

List<ParentHomeSuggestion> applyParentActivityProgress(
  List<ParentHomeSuggestion> activities,
  Map<String, ParentActivityProgress> progress,
) {
  return List<ParentHomeSuggestion>.unmodifiable(
    activities.map((item) {
      final state = progress[item.activity.id];
      return ParentHomeSuggestion(
        reviewedAi: item.reviewedAi,
        activity: item.activity.copyWith(
          isFavorite: state?.favorite ?? false,
          isCompleted: state?.completed ?? false,
        ),
      );
    }),
  );
}

const _categories = {
  'Creativity',
  'Language',
  'Mathematics',
  'Motor Skills',
  'Nature',
  'Music',
  'Social Skills',
};

bool _sourceAllowed(Map<String, dynamic> data) {
  final source = readOptionalString(data['source']);
  if (source == 'staff') return true;
  if (source == 'ai') {
    return readOptionalString(data['reviewStatus']) == 'approved';
  }
  return false;
}

bool _visibleToStudent(Map<String, dynamic> data, String studentId) {
  final target = readOptionalString(data['targetChildId']);
  if (target != null && target != studentId.trim()) return false;
  final raw = data['studentIds'];
  if (raw == null) return true;
  if (raw is! List || raw.isEmpty) return true;
  return raw.any((item) => item is String && item.trim() == studentId.trim());
}

String? _onlyStudent(Map<String, dynamic> data, String studentId) {
  final target = readOptionalString(data['targetChildId']);
  if (target != null) return target;
  final raw = data['studentIds'];
  if (raw is List && raw.length == 1 && raw.single == studentId.trim()) {
    return studentId.trim();
  }
  return null;
}

List<String> _texts(dynamic raw) {
  if (raw is! List) return const [];
  final values = <String>[];
  for (final item in raw) {
    if (item is! String) continue;
    final value = item.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (value.isEmpty || values.contains(value)) continue;
    values.add(value.length <= 160 ? value : value.substring(0, 160));
    if (values.length == 12) break;
  }
  return List<String>.unmodifiable(values);
}
