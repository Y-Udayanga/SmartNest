import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/development/data/repositories/scoped_development_repository.dart';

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

Map<String, dynamic> _observation(String id, String studentId, String status) =>
    {
      'id': id,
      'studentId': studentId,
      'reviewStatus': status,
      'observedAt': '2026-01-02T10:00:00Z',
      'category': 'Creativity & Imagination',
      'indicator': 'showingConfidence',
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
}
