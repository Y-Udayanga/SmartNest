import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/child_observation_model.dart';
import 'package:smartnest/features/development/data/repositories/scoped_development_repository.dart';
import 'package:smartnest/features/development/data/models/development_models.dart';

void main() {
  group('ScopedDevelopmentRepository', () {
    test('loads a student and observations for an authorized parent', () async {
      final repository = _repository(
        role: DevelopmentAccessRole.parent,
        students: [
          _student('student-1', guardians: ['parent-1']),
        ],
        observations: [_observation('obs-1', 'student-1', 'published')],
      );

      final child = await repository.loadChild('student-1');

      expect(child.student.id, 'student-1');
      expect(child.student.studentId, 'student-1');
      expect(child.observations.single.id, 'obs-1');
      expect(child.observations.single.isParentVisible, isTrue);
    });

    test('denies a parent from selecting another family', () async {
      final repository = _repository(
        role: DevelopmentAccessRole.parent,
        students: [
          _student('student-1', guardians: ['other-parent']),
        ],
      );

      expect(
        () => repository.loadObservations('student-1'),
        throwsA(isA<StateError>()),
      );
    });

    test('denies a teacher outside the assigned classroom', () async {
      final repository = _repository(
        role: DevelopmentAccessRole.teacher,
        classrooms: ['class-1'],
        students: [_student('student-1', classroomId: 'class-2')],
      );

      expect(
        () => repository.loadChild('student-1'),
        throwsA(isA<StateError>()),
      );
    });

    test('returns an empty observation list when an authorized student has no records', () async {
      final repository = _repository(
        role: DevelopmentAccessRole.parent,
        students: [
          _student('student-1', guardians: ['parent-1']),
        ],
      );

      expect(await repository.loadObservations('student-1'), isEmpty);
    });

    test(
      'applies category, indicator, date and page filters before mapping',
      () async {
        final repository = _repository(
          role: DevelopmentAccessRole.parent,
          students: [
            _student('student-1', guardians: ['parent-1']),
          ],
          observations: [
            _observation(
              'obs-1',
              'student-1',
              'published',
              category: 'Creativity & Imagination',
              indicator: 'showingConfidence',
              date: '2026-01-02T10:00:00Z',
            ),
            _observation(
              'obs-2',
              'student-1',
              'published',
              category: 'Social Interaction',
              indicator: 'exploring',
              date: '2026-01-03T10:00:00Z',
            ),
          ],
        );

        final page = await repository.loadObservationPage(
          DevelopmentObservationQuery(
            studentId: 'student-1',
            category: DevelopmentCategoryType.creativityAndImagination,
            indicator: LearningObservationIndicator.showingConfidence,
            from: DateTime.utc(2026, 1, 1),
            to: DateTime.utc(2026, 1, 2, 23, 59),
            pageSize: 1,
          ),
        );

        expect(page.observations.map((item) => item.id), ['obs-1']);
        expect(page.nextCursor, isNull);
      },
    );

    test('returns and consumes a cursor between pages', () async {
      final repository = _repository(
        role: DevelopmentAccessRole.parent,
        students: [
          _student('student-1', guardians: ['parent-1']),
        ],
        observations: [
          _observation('obs-1', 'student-1', 'published'),
          _observation(
            'obs-2',
            'student-1',
            'published',
            date: '2026-01-03T10:00:00Z',
          ),
        ],
      );

      final firstPage = await repository.loadObservationPage(
        const DevelopmentObservationQuery(studentId: 'student-1', pageSize: 1),
      );
      final secondPage = await repository.loadObservationPage(
        DevelopmentObservationQuery(
          studentId: 'student-1',
          pageSize: 1,
          cursor: firstPage.nextCursor,
        ),
      );

      expect(firstPage.observations, hasLength(1));
      expect(firstPage.nextCursor, isNotNull);
      expect(secondPage.observations, hasLength(1));
      expect(
        secondPage.observations.single.id,
        isNot(firstPage.observations.single.id),
      );
    });

    test(
      'returns no data for a valid category with no matching records',
      () async {
        final repository = _repository(
          role: DevelopmentAccessRole.parent,
          students: [
            _student('student-1', guardians: ['parent-1']),
          ],
          observations: [_observation('obs-1', 'student-1', 'published')],
        );

        final page = await repository.loadObservationPage(
          const DevelopmentObservationQuery(
            studentId: 'student-1',
            category: DevelopmentCategoryType.independence,
          ),
        );

        expect(page.observations, isEmpty);
      },
    );
  });
}

ScopedDevelopmentRepository _repository({
  required DevelopmentAccessRole role,
  List<String> classrooms = const [],
  required List<Map<String, dynamic>> students,
  List<Map<String, dynamic>> observations = const [],
}) {
  final identity = VerifiedDevelopmentIdentity(
    uid: role == DevelopmentAccessRole.parent ? 'parent-1' : 'teacher-1',
    role: role,
    nurseryId: 'nursery-1',
    assignedClassroomIds: classrooms,
  );
  return ScopedDevelopmentRepository(
    identityProvider: _FakeIdentityProvider(identity),
    documentStore: _FakeDocumentStore(students, observations),
  );
}

Map<String, dynamic> _student(
  String id, {
  List<String> guardians = const [],
  String classroomId = 'class-1',
}) => {
  'id': id,
  'nurseryId': 'nursery-1',
  'classroomId': classroomId,
  'guardianUids': guardians,
  'profile': {'fullName': 'Test Student'},
};

Map<String, dynamic> _observation(
  String id,
  String studentId,
  String status, {
  String category = 'Creativity & Imagination',
  String indicator = 'showingConfidence',
  String date = '2026-01-02T10:00:00Z',
}) => {
  'id': id,
  'studentId': studentId,
  'reviewStatus': status,
  'observedAt': date,
  'category': category,
  'categories': [category],
  'indicator': indicator,
};

class _FakeIdentityProvider implements DevelopmentIdentityProvider {
  final VerifiedDevelopmentIdentity identity;
  _FakeIdentityProvider(this.identity);

  @override
  Future<VerifiedDevelopmentIdentity> verifiedIdentity() async => identity;
}

class _FakeDocumentStore implements DevelopmentDocumentStore {
  final List<Map<String, dynamic>> students;
  final List<Map<String, dynamic>> observations;

  _FakeDocumentStore(this.students, this.observations);

  @override
  Future<List<Map<String, dynamic>>> readAuthorizedStudents(
    VerifiedDevelopmentIdentity identity,
  ) async {
    return students.where((student) {
      if (student['nurseryId'] != identity.nurseryId) return false;
      if (identity.role == DevelopmentAccessRole.parent) {
        return (student['guardianUids'] as List).contains(identity.uid);
      }
      return identity.assignedClassroomIds.contains(student['classroomId']);
    }).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> readAuthorizedObservations(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  ) async {
    return observations.where((observation) {
      if (observation['studentId'] != studentId) return false;
      return identity.role == DevelopmentAccessRole.teacher ||
          observation['reviewStatus'] == 'published';
    }).toList();
  }

  @override
  Future<DevelopmentObservationPage> readObservationPage(
    VerifiedDevelopmentIdentity identity,
    DevelopmentObservationQuery query,
  ) async {
    final visible = await readAuthorizedObservations(identity, query.studentId);
    final filtered = visible.where((observation) {
      final categories = (observation['categories'] as List).cast<String>();
      final date = DateTime.parse(observation['observedAt'] as String);
      return (query.category == null ||
              categories.contains(query.category!.displayName)) &&
          (query.indicator == null ||
              observation['indicator'] == query.indicator!.name) &&
          (query.from == null || !date.isBefore(query.from!)) &&
          (query.to == null || !date.isAfter(query.to!));
    }).toList();
    final offset = query.cursor?.value is int ? query.cursor!.value as int : 0;
    final end = (offset + query.pageSize).clamp(0, filtered.length);
    return DevelopmentObservationPage(
      records: filtered.sublist(offset, end),
      nextCursor: end < filtered.length
          ? DevelopmentObservationCursor(end)
          : null,
    );
  }
}
