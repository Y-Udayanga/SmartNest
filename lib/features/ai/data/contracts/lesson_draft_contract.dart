import '../services/ai_service.dart';
import 'ai_callable_contract.dart';
import 'teacher_lesson_plan.dart';

/// A classroom the signed-in teacher is allowed to plan for.
///
/// The list comes from verified claims or a server lookup, not from the body.
class ClassroomAssignment {
  final String classroomId;
  final String classroomName;
  final String nurseryId;

  const ClassroomAssignment({
    required this.classroomId,
    required this.classroomName,
    required this.nurseryId,
  });
}

/// Editable lesson saved for the teacher module. It is never published here.
class SavedLessonDraft {
  final String id;
  final String authorUid;
  final String nurseryId;
  final String classroomId;
  final String classroomName;
  final TeacherLessonPlan lesson;
  final String planStatus;
  final bool published;

  const SavedLessonDraft({
    required this.id,
    required this.authorUid,
    required this.nurseryId,
    required this.classroomId,
    required this.classroomName,
    required this.lesson,
    this.planStatus = 'draft',
    this.published = false,
  });
}

class LessonDraftDecision {
  final bool ok;
  final String reason;
  final String message;
  final SavedLessonDraft? draft;

  const LessonDraftDecision._({
    required this.ok,
    required this.reason,
    required this.message,
    required this.draft,
  });

  const LessonDraftDecision.accepted(SavedLessonDraft draft)
    : this._(ok: true, reason: 'accepted', message: '', draft: draft);

  const LessonDraftDecision.rejected(String reason, String message)
    : this._(ok: false, reason: reason, message: message, draft: null);
}

/// Mirrors `handleSaveLessonDraft`. Identity fields in the body are rejected.
class LessonDraftContract {
  static const allowedFields = [
    'classroomId',
    'title',
    'ageRange',
    'durationMinutes',
    'objectives',
    'materials',
    'steps',
    'adaptation',
    'safety',
  ];

  static LessonDraftDecision evaluate({
    required Map<String, Object?> payload,
    required VerifiedAiCaller caller,
    required List<ClassroomAssignment> assignments,
    required String Function() createId,
  }) {
    if (payload.keys.any((key) => !allowedFields.contains(key))) {
      return const LessonDraftDecision.rejected(
        'unexpected_field',
        'The request includes a field the assistant does not accept.',
      );
    }
    if (caller.uid.trim().isEmpty) {
      return const LessonDraftDecision.rejected(
        'unauthenticated',
        'Sign in is required.',
      );
    }
    final nurseryId = caller.nurseryId?.trim() ?? '';
    if (nurseryId.isEmpty) {
      return const LessonDraftDecision.rejected(
        'missing_tenant',
        'The signed-in account is missing a nursery assignment.',
      );
    }
    if (caller.role?.name != 'teacher') {
      return const LessonDraftDecision.rejected(
        'teacher_only',
        'Only an assigned teacher can save a lesson draft.',
      );
    }

    final classroomRaw = payload['classroomId'];
    final classroomId = classroomRaw is String ? classroomRaw.trim() : '';
    if (!RegExp(r'^[A-Za-z0-9_-]{1,64}$').hasMatch(classroomId)) {
      return const LessonDraftDecision.rejected(
        'invalid_classroom',
        'Choose an assigned classroom.',
      );
    }

    final lesson = TeacherLessonPlan.parse(
      _lessonJson(payload),
      payload['ageRange'] is String ? payload['ageRange']! as String : '',
    );
    if (!lesson.ok || lesson.plan == null) {
      return LessonDraftDecision.rejected(lesson.reason, lesson.message);
    }

    ClassroomAssignment? assignment;
    for (final item in assignments) {
      if (item.classroomId == classroomId && item.nurseryId == nurseryId) {
        assignment = item;
        break;
      }
    }
    if (assignment == null) {
      return const LessonDraftDecision.rejected(
        'not_assigned',
        'That classroom is not assigned to the signed-in teacher.',
      );
    }

    return LessonDraftDecision.accepted(
      SavedLessonDraft(
        id: createId(),
        authorUid: caller.uid,
        nurseryId: nurseryId,
        classroomId: assignment.classroomId,
        classroomName: assignment.classroomName,
        lesson: lesson.plan!,
      ),
    );
  }

  static String _lessonJson(Map<String, Object?> payload) {
    return TeacherLessonPlan(
      title: payload['title'] is String ? payload['title']! as String : '',
      ageRange: payload['ageRange'] is String
          ? payload['ageRange']! as String
          : '',
      durationMinutes: payload['durationMinutes'] is int
          ? payload['durationMinutes']! as int
          : -1,
      objectives: _strings(payload['objectives']),
      materials: _strings(payload['materials']),
      steps: _strings(payload['steps']),
      adaptation: payload['adaptation'] is String
          ? payload['adaptation']! as String
          : '',
      safety: payload['safety'] is String ? payload['safety']! as String : '',
    ).canonical;
  }

  static List<String> _strings(Object? value) {
    if (value is! List) return const [];
    return [
      for (final item in value)
        if (item is String) item,
    ];
  }
}

/// Port for the teacher-module draft write. Live mode uses the callable.
abstract class LessonDraftStore {
  Future<void> save(SavedLessonDraft draft);
}

/// Fails closed until `saveAiLessonDraft` is bound. It does not write Firestore.
class UnavailableLessonDraftStore implements LessonDraftStore {
  const UnavailableLessonDraftStore();

  @override
  Future<void> save(SavedLessonDraft draft) {
    throw const AIServiceException(
      'Live lesson drafts are saved only through Cloud Functions.',
    );
  }
}

class TeacherLessonDraftService {
  final LessonDraftStore _store;
  final String Function() _createId;

  TeacherLessonDraftService({
    LessonDraftStore? store,
    String Function()? createId,
  }) : _store = store ?? const UnavailableLessonDraftStore(),
       _createId = createId ?? _fallbackId;

  static String _fallbackId() => 'lesson_unbound';

  Future<SavedLessonDraft> save({
    required Map<String, Object?> payload,
    required VerifiedAiCaller caller,
    required List<ClassroomAssignment> assignments,
  }) async {
    final decision = LessonDraftContract.evaluate(
      payload: payload,
      caller: caller,
      assignments: assignments,
      createId: _createId,
    );
    if (!decision.ok || decision.draft == null) {
      throw AIServiceException(decision.message);
    }
    await _store.save(decision.draft!);
    return decision.draft!;
  }
}
