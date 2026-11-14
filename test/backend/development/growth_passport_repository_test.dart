import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/development/data/models/development_models.dart';
import 'package:smartnest/features/development/data/repositories/growth_passport_repository.dart';
import 'package:smartnest/features/development/data/repositories/scoped_development_repository.dart';

void main() {
  test('teacher can create, edit, publish, and retract a passport', () async {
    final store = _FakePassportStore();
    final repository = _repository(DevelopmentAccessRole.teacher, store);

    final created = await repository.create(
      const GrowthPassportDraft(
        studentId: 'student-1',
        sourceObservationId: 'observation-1',
        category: DevelopmentCategoryType.creativityAndImagination,
        caption: 'Created a colorful collage',
        assetRef: 'assets/development/art.png',
      ),
    );
    expect(created.publicationState, GrowthPassportPublicationState.draft);

    final edited = await repository.edit(
      created.id,
      caption: 'Explained the color choices',
      category: DevelopmentCategoryType.communicationAndLanguage,
      assetRef: 'assets/development/star.png',
    );
    expect(edited.caption, 'Explained the color choices');
    expect(edited.sourceObservationId, 'observation-1');

    final published = await repository.publish(created.id);
    expect(
      published.publicationState,
      GrowthPassportPublicationState.published,
    );

    final retracted = await repository.retract(created.id);
    expect(
      retracted.publicationState,
      GrowthPassportPublicationState.retracted,
    );
  });

  test('missing source observation prevents creation', () async {
    final store = _FakePassportStore(sourceExists: false);
    final repository = _repository(DevelopmentAccessRole.teacher, store);

    expect(
      () => repository.create(
        const GrowthPassportDraft(
          studentId: 'student-1',
          sourceObservationId: 'missing',
          category: DevelopmentCategoryType.independence,
          caption: 'A milestone',
          assetRef: 'assets/development/star.png',
        ),
      ),
      throwsA(isA<StateError>()),
    );
  });

  test('parents only read published records', () async {
    final store = _FakePassportStore();
    final teacherRepository = _repository(DevelopmentAccessRole.teacher, store);
    final created = await teacherRepository.create(
      const GrowthPassportDraft(
        studentId: 'student-1',
        sourceObservationId: 'observation-1',
        category: DevelopmentCategoryType.socialInteraction,
        caption: 'Took turns with a friend',
        assetRef: 'assets/development/star.png',
      ),
    );

    final parentRepository = _repository(DevelopmentAccessRole.parent, store);
    expect(await parentRepository.read('student-1'), isEmpty);

    await teacherRepository.publish(created.id);
    expect(await parentRepository.read('student-1'), hasLength(1));

    await teacherRepository.retract(created.id);
    expect(await parentRepository.read('student-1'), isEmpty);
  });

  test('rejects private photo references', () async {
    final repository = _repository(
      DevelopmentAccessRole.teacher,
      _FakePassportStore(),
    );

    expect(
      () => repository.create(
        const GrowthPassportDraft(
          studentId: 'student-1',
          sourceObservationId: 'observation-1',
          category: DevelopmentCategoryType.independence,
          caption: 'A milestone',
          assetRef: 'gs://private-bucket/photo.jpg',
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );
  });
}

GrowthPassportRepository _repository(
  DevelopmentAccessRole role,
  _FakePassportStore store,
) {
  return GrowthPassportRepository(
    identityProvider: _FakeIdentityProvider(role),
    studentStore: _FakeStudentStore(),
    passportStore: store,
  );
}

class _FakeIdentityProvider implements DevelopmentIdentityProvider {
  final DevelopmentAccessRole role;
  _FakeIdentityProvider(this.role);

  @override
  Future<VerifiedDevelopmentIdentity> verifiedIdentity() async =>
      VerifiedDevelopmentIdentity(
        uid: role == DevelopmentAccessRole.teacher ? 'teacher-1' : 'parent-1',
        role: role,
        nurseryId: 'nursery-1',
        assignedClassroomIds: const ['class-1'],
      );
}

class _FakeStudentStore implements DevelopmentDocumentStore {
  @override
  Future<List<Map<String, dynamic>>> readAuthorizedStudents(
    VerifiedDevelopmentIdentity identity,
  ) async => [
    {
      'id': 'student-1',
      'nurseryId': 'nursery-1',
      'classroomId': 'class-1',
      'guardianUids': ['parent-1'],
    },
  ];

  @override
  Future<List<Map<String, dynamic>>> readAuthorizedObservations(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  ) async => [];

  @override
  Future<DevelopmentObservationPage> readObservationPage(
    VerifiedDevelopmentIdentity identity,
    DevelopmentObservationQuery query,
  ) async => const DevelopmentObservationPage(records: [], nextCursor: null);
}

class _FakePassportStore implements GrowthPassportDocumentStore {
  final bool sourceExists;
  final Map<String, Map<String, dynamic>> _records = {};
  int _nextId = 0;

  _FakePassportStore({this.sourceExists = true});

  @override
  Future<Map<String, dynamic>?> readObservation(
    VerifiedDevelopmentIdentity identity,
    String studentId,
    String observationId,
  ) async => sourceExists
      ? {
          'id': observationId,
          'studentId': studentId,
          'nurseryId': identity.nurseryId,
          'classId': 'class-1',
        }
      : null;

  @override
  Future<List<Map<String, dynamic>>> readPassports(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  ) async => _records.values
      .where(
        (record) =>
            record['nurseryId'] == identity.nurseryId &&
            record['studentId'] == studentId &&
            (identity.role == DevelopmentAccessRole.teacher ||
                record['publicationState'] == 'published'),
      )
      .toList();

  @override
  Future<Map<String, dynamic>?> readPassport(
    VerifiedDevelopmentIdentity identity,
    String passportId,
  ) async {
    final record = _records[passportId];
    if (record == null || record['nurseryId'] != identity.nurseryId) {
      return null;
    }
    return Map<String, dynamic>.from(record);
  }

  @override
  Future<Map<String, dynamic>> createPassport(
    VerifiedDevelopmentIdentity identity,
    GrowthPassportDraft draft,
  ) async {
    final id = 'passport-${_nextId++}';
    final Map<String, dynamic> record = {
      'id': id,
      'nurseryId': identity.nurseryId,
      'studentId': draft.studentId,
      'sourceObservationId': draft.sourceObservationId,
      'category': draft.category.name,
      'caption': draft.caption,
      'assetRef': draft.assetRef,
      'publicationState': 'draft',
      'authorUid': identity.uid,
      'createdAt': '2026-01-01T00:00:00Z',
      'updatedAt': '2026-01-01T00:00:00Z',
    };
    _records[id] = record;
    return Map<String, dynamic>.from(record);
  }

  @override
  Future<Map<String, dynamic>> updatePassport(
    VerifiedDevelopmentIdentity identity,
    String passportId,
    Map<String, dynamic> changes,
  ) async {
    final record = _records[passportId];
    if (record == null) throw StateError('missing record');
    record.addAll(changes);
    return Map<String, dynamic>.from(record);
  }
}
