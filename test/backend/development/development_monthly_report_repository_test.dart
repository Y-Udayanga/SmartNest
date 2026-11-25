import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/child_observation_model.dart';
import 'package:smartnest/features/development/data/models/development_models.dart';
import 'package:smartnest/features/development/data/repositories/development_monthly_report_repository.dart';
import 'package:smartnest/features/development/data/repositories/scoped_development_repository.dart';

void main() {
  group('DevelopmentMonthScope boundaries', () {
    test('computes exact UTC month boundaries for a standard month', () {
      final scope = DevelopmentMonthScope(
        studentId: 'student-1',
        year: 2026,
        month: 1,
      );

      expect(scope.reportId, 'student-1_202601');
      expect(scope.monthKey, '202601');
      expect(scope.monthLabel, 'January 2026');
      expect(scope.fromUtc, DateTime.utc(2026, 1, 1, 0, 0, 0, 0));
      expect(scope.toUtc, DateTime.utc(2026, 1, 31, 23, 59, 59, 999));
    });

    test(
      'computes exact UTC month boundaries for December across year boundary',
      () {
        final scope = DevelopmentMonthScope(
          studentId: 'student-1',
          year: 2026,
          month: 12,
        );

        expect(scope.reportId, 'student-1_202612');
        expect(scope.fromUtc, DateTime.utc(2026, 12, 1, 0, 0, 0, 0));
        expect(scope.toUtc, DateTime.utc(2026, 12, 31, 23, 59, 59, 999));
      },
    );

    test('handles leap year February (2024 vs 2026)', () {
      final leapScope = DevelopmentMonthScope(
        studentId: 'student-1',
        year: 2024,
        month: 2,
      );
      final nonLeapScope = DevelopmentMonthScope(
        studentId: 'student-1',
        year: 2026,
        month: 2,
      );

      expect(leapScope.toUtc, DateTime.utc(2024, 2, 29, 23, 59, 59, 999));
      expect(nonLeapScope.toUtc, DateTime.utc(2026, 2, 28, 23, 59, 59, 999));
    });

    test('adjusts boundaries by explicit nursery timeZoneOffset', () {
      final scope = DevelopmentMonthScope(
        studentId: 'student-1',
        year: 2026,
        month: 3,
        timeZoneOffset: const Duration(hours: 5, minutes: 30),
      );

      // Local 2026-03-01 00:00:00 - 05:30 -> 2026-02-28 18:30:00 UTC
      expect(scope.fromUtc, DateTime.utc(2026, 2, 28, 18, 30, 0));
      // Local 2026-03-31 23:59:59.999 - 05:30 -> 2026-03-31 18:29:59.999 UTC
      expect(scope.toUtc, DateTime.utc(2026, 3, 31, 18, 29, 59, 999));
    });

    test('validates missing or invalid inputs', () {
      expect(
        () => DevelopmentMonthScope(studentId: '', year: 2026, month: 1),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => DevelopmentMonthScope(studentId: '   ', year: 2026, month: 1),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () =>
            DevelopmentMonthScope(studentId: 'student-1', year: 1999, month: 1),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () =>
            DevelopmentMonthScope(studentId: 'student-1', year: 2026, month: 0),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => DevelopmentMonthScope(
          studentId: 'student-1',
          year: 2026,
          month: 13,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('DevelopmentMonthlyReportRepository', () {
    test(
      'teacher can compile, save draft, and increment version on refresh',
      () async {
        final store = _FakeReportStore(
          observations: [
            _obs(
              id: 'obs-1',
              studentId: 'student-1',
              date: DateTime.utc(2026, 1, 15),
              domain: 'Creativity & Imagination',
              title: 'Finger Painting',
              indicator: 'showingConfidence',
              reviewStatus: 'published',
            ),
            _obs(
              id: 'obs-2',
              studentId: 'student-1',
              date: DateTime.utc(2026, 1, 20),
              domain: 'Social Interaction',
              title: 'Block Sharing',
              indicator: 'practicing',
              reviewStatus: 'published',
            ),
          ],
          activities: [
            {
              'id': 'act-1',
              'studentIds': ['student-1'],
              'date': DateTime.utc(2026, 1, 10),
              'category': 'Circle Time',
            },
          ],
          passports: [
            {
              'id': 'pass-1',
              'studentId': 'student-1',
              'sourceObservationId': 'obs-1',
              'category': 'creativityAndImagination',
              'caption': 'Color blending mastery',
              'assetRef': 'assets/development/art.png',
              'publicationState': 'published',
              'updatedAt': DateTime.utc(2026, 1, 16),
            },
          ],
        );

        final repository = _createRepository(
          role: DevelopmentAccessRole.teacher,
          store: store,
        );

        final scope = DevelopmentMonthScope(
          studentId: 'student-1',
          year: 2026,
          month: 1,
        );

        // 1. Compile summary
        final preview = await repository.compileSummary(scope);
        expect(preview.id, 'student-1_202601');
        expect(preview.totalObservations, 2);
        expect(preview.categoriesExploredCount, 2);
        expect(preview.activitySummary.totalCount, 1);
        expect(preview.passportHighlights.length, 1);
        expect(
          preview.passportHighlights.first.caption,
          'Color blending mastery',
        );
        expect(preview.version, 1);
        expect(preview.status, DevelopmentReportStatus.draft);

        // 2. Save authored report as draft
        final saved = await repository.saveReport(
          scope: scope,
          teacherReflection: 'Amaya demonstrated joyful engagement this month.',
          status: DevelopmentReportStatus.draft,
        );
        expect(saved.version, 1);
        expect(
          saved.teacherReflection,
          'Amaya demonstrated joyful engagement this month.',
        );
        expect(saved.status, DevelopmentReportStatus.draft);
        expect(saved.isParentVisible, isFalse);

        // 3. Add another observation and refresh the report
        store.rawObservations.add(
          _obs(
            id: 'obs-3',
            studentId: 'student-1',
            date: DateTime.utc(2026, 1, 25),
            domain: 'Creativity & Imagination',
            title: 'Paper Origami',
            indicator: 'showingConfidence',
            reviewStatus: 'published',
          ),
        );

        final refreshed = await repository.refreshReport(scope);
        expect(refreshed.version, 2);
        expect(refreshed.totalObservations, 3);
        expect(
          refreshed.teacherReflection,
          'Amaya demonstrated joyful engagement this month.',
        );
      },
    );

    test('excludes teacher-private observations from report summaries and evidence', () async {
      final store = _FakeReportStore(
        observations: [
          _obs(
            id: 'obs-pub',
            studentId: 'student-1',
            date: DateTime.utc(2026, 1, 10),
            domain: 'Physical & Motor Activities',
            title: 'Balancing beam walk',
            indicator: 'showingConfidence',
            reviewStatus: 'published',
          ),
          _obs(
            id: 'obs-priv',
            studentId: 'student-1',
            date: DateTime.utc(2026, 1, 12),
            domain: 'Emotional Expression',
            title: 'Private teacher clinical note',
            indicator: 'exploring',
            reviewStatus: 'draft', // Teacher-private!
          ),
        ],
      );

      final repository = _createRepository(
        role: DevelopmentAccessRole.teacher,
        store: store,
      );

      final scope = DevelopmentMonthScope(
        studentId: 'student-1',
        year: 2026,
        month: 1,
      );

      final report = await repository.saveReport(
        scope: scope,
        teacherReflection: 'Reflecting on gross motor skills.',
        status: DevelopmentReportStatus.published,
      );

      // Only published observation is counted
      expect(report.totalObservations, 1);
      expect(report.evidenceObservationIds, ['obs-pub']);
      expect(report.evidenceObservationIds.contains('obs-priv'), isFalse);

      final emotionalSummary = report.categorySummaries.firstWhere(
        (c) => c.type == DevelopmentCategoryType.emotionalExpression,
      );
      expect(emotionalSummary.observationCount, 0);
      expect(emotionalSummary.latestObservationSnippet, isEmpty);
      expect(
        emotionalSummary.latestIndicator,
        LearningObservationIndicator.notObserved,
      );
    });

    test('role visibility: parents only read published reports and cannot read drafts by guessing path', () async {
      final store = _FakeReportStore();
      final teacherRepo = _createRepository(
        role: DevelopmentAccessRole.teacher,
        store: store,
      );
      final parentRepo = _createRepository(
        role: DevelopmentAccessRole.parent,
        store: store,
      );

      final scope = DevelopmentMonthScope(
        studentId: 'student-1',
        year: 2026,
        month: 1,
      );

      // Save as draft
      await teacherRepo.saveReport(
        scope: scope,
        teacherReflection: 'Teacher reflection draft.',
        status: DevelopmentReportStatus.draft,
      );

      // Parent guesses the report ID directly
      final parentReadDraft = await parentRepo.getReport(scope);
      expect(parentReadDraft, isNull);

      // Update to approved
      await teacherRepo.updateStatus(scope, DevelopmentReportStatus.approved);
      final parentReadApproved = await parentRepo.getReport(scope);
      expect(parentReadApproved, isNull);

      // Publish report
      final published = await teacherRepo.updateStatus(
        scope,
        DevelopmentReportStatus.published,
      );
      expect(published.status, DevelopmentReportStatus.published);
      expect(published.publishedAt, isNotNull);

      // Now parent can read
      final parentReadPublished = await parentRepo.getReport(scope);
      expect(parentReadPublished, isNotNull);
      expect(parentReadPublished!.id, 'student-1_202601');
      expect(parentReadPublished.isParentVisible, isTrue);
    });

    test(
      'parents cannot create, save, refresh, or update report status',
      () async {
        final store = _FakeReportStore();
        final parentRepo = _createRepository(
          role: DevelopmentAccessRole.parent,
          store: store,
        );

        final scope = DevelopmentMonthScope(
          studentId: 'student-1',
          year: 2026,
          month: 1,
        );

        expect(
          () => parentRepo.saveReport(
            scope: scope,
            teacherReflection: 'Trying to save',
          ),
          throwsA(isA<StateError>()),
        );

        expect(
          () => parentRepo.refreshReport(scope),
          throwsA(isA<StateError>()),
        );

        expect(
          () =>
              parentRepo.updateStatus(scope, DevelopmentReportStatus.published),
          throwsA(isA<StateError>()),
        );
      },
    );

    test('denies access to wrong family and wrong classroom', () async {
      final store = _FakeReportStore();
      final parentWrongFamily = DevelopmentMonthlyReportRepository(
        identityProvider: _FakeIdentityProvider(
          DevelopmentAccessRole.parent,
          uid: 'other-parent',
        ),
        studentStore: _FakeStudentStore(guardians: ['different-parent']),
        reportStore: store,
      );

      final teacherWrongClassroom = DevelopmentMonthlyReportRepository(
        identityProvider: _FakeIdentityProvider(
          DevelopmentAccessRole.teacher,
          classrooms: ['class-1'],
        ),
        studentStore: _FakeStudentStore(classroomId: 'class-2'),
        reportStore: store,
      );

      final scope = DevelopmentMonthScope(
        studentId: 'student-1',
        year: 2026,
        month: 1,
      );

      expect(
        () => parentWrongFamily.getReport(scope),
        throwsA(isA<StateError>()),
      );

      expect(
        () => teacherWrongClassroom.saveReport(
          scope: scope,
          teacherReflection: 'Reflection',
        ),
        throwsA(isA<StateError>()),
      );
    });

    test(
      'month boundaries strictly exclude observations outside period',
      () async {
        final store = _FakeReportStore(
          observations: [
            _obs(
              id: 'obs-before',
              studentId: 'student-1',
              date: DateTime.utc(2025, 12, 31, 23, 59, 59),
              domain: 'Social Interaction',
              title: 'Before start',
              reviewStatus: 'published',
            ),
            _obs(
              id: 'obs-exact-start',
              studentId: 'student-1',
              date: DateTime.utc(2026, 1, 1, 0, 0, 0),
              domain: 'Social Interaction',
              title: 'Exact start',
              reviewStatus: 'published',
            ),
            _obs(
              id: 'obs-exact-end',
              studentId: 'student-1',
              date: DateTime.utc(2026, 1, 31, 23, 59, 59),
              domain: 'Social Interaction',
              title: 'Exact end',
              reviewStatus: 'published',
            ),
            _obs(
              id: 'obs-after',
              studentId: 'student-1',
              date: DateTime.utc(2026, 2, 1, 0, 0, 0),
              domain: 'Social Interaction',
              title: 'After end',
              reviewStatus: 'published',
            ),
          ],
        );

        final repository = _createRepository(
          role: DevelopmentAccessRole.teacher,
          store: store,
        );

        final scope = DevelopmentMonthScope(
          studentId: 'student-1',
          year: 2026,
          month: 1,
        );

        final report = await repository.saveReport(
          scope: scope,
          teacherReflection: 'Testing boundary inclusions.',
        );

        // Should only include obs-exact-start and obs-exact-end
        expect(report.totalObservations, 2);
        expect(report.evidenceObservationIds, [
          'obs-exact-start',
          'obs-exact-end',
        ]);
      },
    );
  });
}

Map<String, dynamic> _obs({
  required String id,
  required String studentId,
  required DateTime date,
  required String domain,
  required String title,
  String indicator = 'exploring',
  String reviewStatus = 'published',
}) {
  return {
    'id': id,
    'studentId': studentId,
    'nurseryId': 'nursery-1',
    'classId': 'class-1',
    'observedAt': date,
    'domain': domain,
    'categories': [domain],
    'title': title,
    'description': title,
    'indicator': indicator,
    'reviewStatus': reviewStatus,
  };
}

DevelopmentMonthlyReportRepository _createRepository({
  required DevelopmentAccessRole role,
  required _FakeReportStore store,
}) {
  return DevelopmentMonthlyReportRepository(
    identityProvider: _FakeIdentityProvider(role),
    studentStore: _FakeStudentStore(),
    reportStore: store,
  );
}

class _FakeIdentityProvider implements DevelopmentIdentityProvider {
  final DevelopmentAccessRole role;
  final String uid;
  final List<String> classrooms;

  _FakeIdentityProvider(
    this.role, {
    this.uid = '',
    this.classrooms = const ['class-1'],
  });

  @override
  Future<VerifiedDevelopmentIdentity> verifiedIdentity() async =>
      VerifiedDevelopmentIdentity(
        uid: uid.isNotEmpty
            ? uid
            : (role == DevelopmentAccessRole.teacher
                  ? 'teacher-1'
                  : 'parent-1'),
        role: role,
        nurseryId: 'nursery-1',
        assignedClassroomIds: classrooms,
      );
}

class _FakeStudentStore implements DevelopmentDocumentStore {
  final List<String> guardians;
  final String classroomId;

  _FakeStudentStore({
    this.guardians = const ['parent-1'],
    this.classroomId = 'class-1',
  });

  @override
  Future<List<Map<String, dynamic>>> readAuthorizedStudents(
    VerifiedDevelopmentIdentity identity,
  ) async {
    if (identity.role == DevelopmentAccessRole.parent) {
      if (!guardians.contains(identity.uid)) return [];
    } else {
      if (!identity.assignedClassroomIds.contains(classroomId)) return [];
    }
    return [
      {
        'id': 'student-1',
        'nurseryId': 'nursery-1',
        'classroomId': classroomId,
        'guardianUids': guardians,
      },
    ];
  }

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

class _FakeReportStore implements DevelopmentReportDocumentStore {
  final List<Map<String, dynamic>> rawObservations;
  final List<Map<String, dynamic>> rawActivities;
  final List<Map<String, dynamic>> rawPassports;
  final Map<String, Map<String, dynamic>> reports = {};

  _FakeReportStore({
    List<Map<String, dynamic>>? observations,
    List<Map<String, dynamic>>? activities,
    List<Map<String, dynamic>>? passports,
  }) : rawObservations = observations ?? [],
       rawActivities = activities ?? [],
       rawPassports = passports ?? [];

  @override
  Future<Map<String, dynamic>?> readReport(
    VerifiedDevelopmentIdentity identity,
    String reportId,
  ) async {
    final report = reports[reportId];
    if (report == null) return null;
    if (report['nurseryId'] != identity.nurseryId) return null;

    // Parent path guessing check:
    final status = report['reportingStatus'] ?? report['status'];
    if (identity.role == DevelopmentAccessRole.parent &&
        status != DevelopmentReportStatus.published.name) {
      return null;
    }
    return Map<String, dynamic>.from(report);
  }

  @override
  Future<Map<String, dynamic>> writeReport(
    VerifiedDevelopmentIdentity identity,
    String reportId,
    Map<String, dynamic> data,
  ) async {
    reports[reportId] = Map<String, dynamic>.from(data);
    return Map<String, dynamic>.from(reports[reportId]!);
  }

  @override
  Future<List<Map<String, dynamic>>> readObservationsForPeriod(
    VerifiedDevelopmentIdentity identity,
    String studentId,
    DateTime fromUtc,
    DateTime toUtc,
  ) async {
    return rawObservations.where((obs) {
      if (obs['studentId'] != studentId) return false;
      if (obs['nurseryId'] != identity.nurseryId) return false;
      final date = obs['observedAt'] as DateTime;
      final utc = date.toUtc();
      if (utc.isBefore(fromUtc.toUtc()) || utc.isAfter(toUtc.toUtc())) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> readActivitiesForPeriod(
    VerifiedDevelopmentIdentity identity,
    String studentId,
    DateTime fromUtc,
    DateTime toUtc,
  ) async {
    return rawActivities.where((act) {
      final date = act['date'] as DateTime;
      final utc = date.toUtc();
      if (utc.isBefore(fromUtc.toUtc()) || utc.isAfter(toUtc.toUtc())) {
        return false;
      }
      final studentIds = act['studentIds'] as List<dynamic>?;
      return studentIds?.contains(studentId) ?? false;
    }).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> readPassportsForPeriod(
    VerifiedDevelopmentIdentity identity,
    String studentId,
    DateTime fromUtc,
    DateTime toUtc,
  ) async {
    return rawPassports.where((p) {
      if (p['studentId'] != studentId) return false;
      final date = p['updatedAt'] as DateTime;
      final utc = date.toUtc();
      return !utc.isBefore(fromUtc.toUtc()) && !utc.isAfter(toUtc.toUtc());
    }).toList();
  }
}
