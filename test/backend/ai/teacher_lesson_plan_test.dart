import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/ai/data/contracts/ai_callable_contract.dart';
import 'package:smartnest/features/ai/data/contracts/lesson_draft_contract.dart';
import 'package:smartnest/features/ai/data/contracts/teacher_lesson_plan.dart';
import 'package:smartnest/features/ai/data/services/ai_service.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';

void main() {
  final age = '3–4 years';

  Map<String, Object?> draftBody({Map<String, Object?> extra = const {}}) {
    final lesson =
        jsonDecode(TeacherLessonPlan.sample(age)) as Map<String, dynamic>;
    return {'classroomId': 'class_1', ...lesson, ...extra};
  }

  const assignment = ClassroomAssignment(
    classroomId: 'class_1',
    classroomName: 'Little Explorers',
    nurseryId: 'nursery_a',
  );

  VerifiedAiCaller teacher() {
    return const VerifiedAiCaller(
      uid: 'teacher_uid',
      role: UserRole.teacher,
      nurseryId: 'nursery_a',
    );
  }

  test(
    'schema validation accepts the closed lesson and rejects extra fields',
    () {
      final parsed = TeacherLessonPlan.parse(
        TeacherLessonPlan.sample(age),
        age,
      );
      expect(parsed.ok, isTrue);
      expect(parsed.plan?.title, 'Counting with cups');
      expect(parsed.canonical, TeacherLessonPlan.sample(age));
      expect((jsonDecode(parsed.canonical!) as Map).keys, [
        'title',
        'ageRange',
        'durationMinutes',
        'objectives',
        'materials',
        'steps',
        'adaptation',
        'safety',
      ]);

      final extra =
          jsonDecode(TeacherLessonPlan.sample(age)) as Map<String, dynamic>;
      extra['childName'] = 'Asha';
      final rejected = TeacherLessonPlan.parse(jsonEncode(extra), age);
      expect(rejected.ok, isFalse);
      expect(rejected.retryable, isTrue);
      expect(rejected.reason, 'invalid_lesson_schema');
    },
  );

  test('age and material limits follow the requested age band', () {
    final older = jsonDecode(
      TeacherLessonPlan.sample('5–6 years'),
    ) as Map<String, dynamic>;
    final wrongAge = TeacherLessonPlan.parse(jsonEncode(older), age);
    expect(wrongAge.reason, 'age_inappropriate');
    expect(wrongAge.retryable, isFalse);

    final young = jsonDecode(
      TeacherLessonPlan.sample('2–3 years'),
    ) as Map<String, dynamic>;
    young['durationMinutes'] = 16;
    expect(
      TeacherLessonPlan.parse(jsonEncode(young), '2–3 years').reason,
      'age_inappropriate',
    );

    final banned =
        jsonDecode(TeacherLessonPlan.sample(age)) as Map<String, dynamic>;
    banned['materials'] = ['Glass marbles'];
    expect(
      TeacherLessonPlan.parse(jsonEncode(banned), age).reason,
      'material_limit',
    );

    final named =
        jsonDecode(TeacherLessonPlan.sample(age)) as Map<String, dynamic>;
    named['title'] = 'My name is Asha';
    final personal = TeacherLessonPlan.parse(jsonEncode(named), age);
    expect(personal.reason, 'personal_data');
    expect(personal.message, isNot(contains('Asha')));
  });

  test('only an assigned teacher can save an unpublished draft', () async {
    final saved = <SavedLessonDraft>[];
    final service = TeacherLessonDraftService(
      store: _MemoryStore(saved),
      createId: () => 'lesson_fixed',
    );

    final draft = await service.save(
      payload: draftBody(),
      caller: teacher(),
      assignments: const [assignment],
    );
    expect(draft.id, 'lesson_fixed');
    expect(draft.planStatus, 'draft');
    expect(draft.published, isFalse);
    expect(draft.authorUid, 'teacher_uid');
    expect(draft.nurseryId, 'nursery_a');
    expect(draft.classroomName, 'Little Explorers');
    expect(saved, hasLength(1));

    await expectLater(
      service.save(
        payload: draftBody(),
        caller: const VerifiedAiCaller(
          uid: 'parent_uid',
          role: UserRole.parent,
          nurseryId: 'nursery_a',
        ),
        assignments: const [assignment],
      ),
      throwsA(
        isA<AIServiceException>().having(
          (error) => error.message,
          'message',
          'Only an assigned teacher can save a lesson draft.',
        ),
      ),
    );

    await expectLater(
      service.save(
        payload: draftBody(extra: const {'classroomId': 'class_2'}),
        caller: teacher(),
        assignments: const [assignment],
      ),
      throwsA(isA<AIServiceException>()),
    );

    await expectLater(
      service.save(
        payload: draftBody(
          extra: const {'authorUid': 'someone_else', 'published': true},
        ),
        caller: teacher(),
        assignments: const [assignment],
      ),
      throwsA(isA<AIServiceException>()),
    );
    expect(saved, hasLength(1));
    expect(saved.single.published, isFalse);
    expect(saved.single.planStatus, 'draft');
  });

  test('the default draft store fails closed', () async {
    final service = TeacherLessonDraftService(createId: () => 'lesson_live');
    await expectLater(
      service.save(
        payload: draftBody(),
        caller: teacher(),
        assignments: const [assignment],
      ),
      throwsA(
        isA<AIServiceException>().having(
          (error) => error.message,
          'message',
          contains('Cloud Functions'),
        ),
      ),
    );
  });
}

class _MemoryStore implements LessonDraftStore {
  _MemoryStore(this.saved);

  final List<SavedLessonDraft> saved;

  @override
  Future<void> save(SavedLessonDraft draft) async {
    saved.add(draft);
  }
}
