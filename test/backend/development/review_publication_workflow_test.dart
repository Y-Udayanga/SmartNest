import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/development/data/models/development_models.dart';
import 'package:smartnest/features/development/data/repositories/development_monthly_report_repository.dart';
import 'package:smartnest/features/development/data/repositories/growth_passport_repository.dart';
import 'package:smartnest/features/development/data/repositories/scoped_development_repository.dart';

void main() {
  group('Development Monthly Report Review Boundaries', () {
    test(
      'parents cannot publish, approve, revoke, or re-open reports',
      () async {
        final store = _FakeReportStore();
        final teacherRepo = _createReportRepo(
          role: DevelopmentAccessRole.teacher,
          store: store,
        );
        final parentRepo = _createReportRepo(
          role: DevelopmentAccessRole.parent,
          store: store,
        );

        final scope = DevelopmentMonthScope(
          studentId: 'student-1',
          year: 2026,
          month: 1,
        );

        // Teacher creates draft
        await teacherRepo.saveReport(
          scope: scope,
          teacherReflection: 'Draft reflection',
        );

        // Parent attempts review actions
        expect(
          () => parentRepo.submitForReview(scope: scope),
          throwsA(isA<StateError>()),
        );
        expect(
          () => parentRepo.publishReport(scope: scope),
          throwsA(isA<StateError>()),
        );
        expect(
          () => parentRepo.revokeReport(scope: scope, reason: 'Parent revoke'),
          throwsA(isA<StateError>()),
        );
        expect(
          () => parentRepo.reopenReport(scope: scope, reason: 'Parent reopen'),
          throwsA(isA<StateError>()),
        );
      },
    );

    test('edits to published reports reset status to draft and revoke parent visibility', () async {
      final store = _FakeReportStore(
        observations: [
          _obs(
            id: 'obs-1',
            studentId: 'student-1',
            date: DateTime.utc(2026, 1, 10),
            domain: 'Social Interaction',
            title: 'Turn Taking',
          ),
        ],
      );
      final teacherRepo = _createReportRepo(
        role: DevelopmentAccessRole.teacher,
        store: store,
      );
      final parentRepo = _createReportRepo(
        role: DevelopmentAccessRole.parent,
        store: store,
      );

      final scope = DevelopmentMonthScope(
        studentId: 'student-1',
        year: 2026,
        month: 1,
      );

      // 1. Teacher creates draft
      await teacherRepo.saveReport(
        scope: scope,
        teacherReflection: 'Initial draft',
      );

      // 2. Submit for review and publish
      await teacherRepo.submitForReview(scope: scope);
      final published = await teacherRepo.publishReport(scope: scope);
      expect(published.status, DevelopmentReportStatus.published);
      expect(published.isParentVisible, isTrue);

      // Verify parent can view the published report
      final parentViewBeforeEdit = await parentRepo.getReport(scope);
      expect(parentViewBeforeEdit, isNotNull);

      // 3. Teacher edits reflection on the published report
      final edited = await teacherRepo.saveReport(
        scope: scope,
        teacherReflection: 'Updated reflection with new details',
        note: 'Teacher edited post-publication',
      );

      // Review boundary check: status MUST reset to draft
      expect(edited.status, DevelopmentReportStatus.draft);
      expect(edited.isParentVisible, isFalse);

      // 4. Verify parent can NO LONGER view the edited report until re-reviewed and published
      final parentViewAfterEdit = await parentRepo.getReport(scope);
      expect(parentViewAfterEdit, isNull);

      // 5. Verify revision history records the reset
      final lastRevision = edited.revisionHistory.last;
      expect(lastRevision.action, ReportRevisionAction.edited);
      expect(lastRevision.previousStatus, DevelopmentReportStatus.published);
      expect(lastRevision.newStatus, DevelopmentReportStatus.draft);
    });

    test(
      'refreshing evidence on published reports resets status to draft',
      () async {
        final store = _FakeReportStore(
          observations: [
            _obs(
              id: 'obs-1',
              studentId: 'student-1',
              date: DateTime.utc(2026, 1, 5),
              domain: 'Communication & Language',
              title: 'Story recount',
            ),
          ],
        );
        final teacherRepo = _createReportRepo(
          role: DevelopmentAccessRole.teacher,
          store: store,
        );

        final scope = DevelopmentMonthScope(
          studentId: 'student-1',
          year: 2026,
          month: 1,
        );

        await teacherRepo.saveReport(
          scope: scope,
          teacherReflection: 'Good communication',
        );
        await teacherRepo.publishReport(scope: scope);

        // Add a newly documented observation to the store
        store.rawObservations.add(
          _obs(
            id: 'obs-2',
            studentId: 'student-1',
            date: DateTime.utc(2026, 1, 20),
            domain: 'Communication & Language',
            title: 'Rhyme singing',
          ),
        );

        // Refreshing report must reset review to draft
        final refreshed = await teacherRepo.refreshReport(scope);
        expect(refreshed.status, DevelopmentReportStatus.draft);
        expect(refreshed.totalObservations, 2);
        expect(refreshed.isParentVisible, isFalse);
      },
    );

    test(
      'enforces optimistic concurrency control on stale version updates',
      () async {
        final store = _FakeReportStore();
        final teacherRepo = _createReportRepo(
          role: DevelopmentAccessRole.teacher,
          store: store,
        );

        final scope = DevelopmentMonthScope(
          studentId: 'student-1',
          year: 2026,
          month: 1,
        );

        // Initial save creates version 1
        final v1 = await teacherRepo.saveReport(
          scope: scope,
          teacherReflection: 'Version 1',
        );
        expect(v1.version, 1);

        // Concurrent update 1 succeeds with expectedVersion: 1 (advances to version 2)
        final v2 = await teacherRepo.saveReport(
          scope: scope,
          teacherReflection: 'Version 2 by Teacher A',
          expectedVersion: 1,
        );
        expect(v2.version, 2);

        // Concurrent update 2 with stale expectedVersion: 1 must throw conflict
        expect(
          () => teacherRepo.saveReport(
            scope: scope,
            teacherReflection: 'Version 2 by Teacher B (stale)',
            expectedVersion: 1,
          ),
          throwsA(isA<DevelopmentConcurrentUpdateException>()),
        );

        // Stale version check on publishReport
        expect(
          () => teacherRepo.publishReport(
            scope: scope,
            expectedVersion: 1, // Stale!
          ),
          throwsA(isA<DevelopmentConcurrentUpdateException>()),
        );

        // Up-to-date version succeeds
        final published = await teacherRepo.publishReport(
          scope: scope,
          expectedVersion: 2,
        );
        expect(published.version, 3);
        expect(published.status, DevelopmentReportStatus.published);
      },
    );

    test('audit tracking: revision history captures actor, role, timestamps, and comments', () async {
      final store = _FakeReportStore();
      final teacherRepo = _createReportRepo(
        role: DevelopmentAccessRole.teacher,
        store: store,
        uid: 'teacher-amy',
      );

      final scope = DevelopmentMonthScope(
        studentId: 'student-1',
        year: 2026,
        month: 1,
      );

      // 1. Create
      final r1 = await teacherRepo.saveReport(
        scope: scope,
        teacherReflection: 'Initial draft',
      );
      expect(r1.revisionHistory.length, 1);
      expect(r1.revisionHistory.first.action, ReportRevisionAction.created);
      expect(r1.revisionHistory.first.actorUid, 'teacher-amy');
      expect(r1.revisionHistory.first.actorRole, 'teacher');

      // 2. Submit for review
      final r2 = await teacherRepo.submitForReview(
        scope: scope,
        note: 'Ready for principal review',
      );
      expect(r2.revisionHistory.length, 2);
      expect(r2.revisionHistory[1].action, ReportRevisionAction.approved);
      expect(r2.reviewedBy, 'teacher-amy');
      expect(r2.reviewedAt, isNotNull);

      // 3. Publish
      final r3 = await teacherRepo.publishReport(scope: scope);
      expect(r3.revisionHistory.length, 3);
      expect(r3.revisionHistory[2].action, ReportRevisionAction.published);
      expect(r3.publishedAt, isNotNull);

      // 4. Revoke
      final r4 = await teacherRepo.revokeReport(
        scope: scope,
        reason: 'Typo in student activity count',
      );
      expect(r4.revisionHistory.length, 4);
      expect(r4.revisionHistory[3].action, ReportRevisionAction.revoked);
      expect(r4.revisionHistory[3].comment, 'Typo in student activity count');
      expect(r4.revokedBy, 'teacher-amy');
      expect(r4.revokedAt, isNotNull);
      expect(r4.status, DevelopmentReportStatus.retracted);
      expect(r4.isParentVisible, isFalse);

      // 5. Reopen
      final r5 = await teacherRepo.reopenReport(
        scope: scope,
        reason: 'Reopened to correct typos',
      );
      expect(r5.revisionHistory.length, 5);
      expect(r5.revisionHistory[4].action, ReportRevisionAction.reopened);
      expect(r5.reopenedBy, 'teacher-amy');
      expect(r5.reopenedAt, isNotNull);
      expect(r5.status, DevelopmentReportStatus.draft);
    });

    test('authorized administrator can review, approve, publish, and revoke nursery reports', () async {
      final store = _FakeReportStore();
      final adminRepo = _createReportRepo(
        role: DevelopmentAccessRole.admin,
        store: store,
        uid: 'admin-sarah',
      );
      final parentRepo = _createReportRepo(
        role: DevelopmentAccessRole.parent,
        store: store,
      );

      final scope = DevelopmentMonthScope(
        studentId: 'student-1',
        year: 2026,
        month: 1,
      );

      // Admin creates and publishes report
      final report = await adminRepo.saveReport(
        scope: scope,
        teacherReflection: 'Admin signed-off report',
        status: DevelopmentReportStatus.draft,
      );
      expect(report.version, 1);

      final published = await adminRepo.publishReport(
        scope: scope,
        note: 'Admin publication sign-off',
      );
      expect(published.status, DevelopmentReportStatus.published);
      expect(published.reviewedBy, 'admin-sarah');

      // Parent sees published report
      final parentView = await parentRepo.getReport(scope);
      expect(parentView, isNotNull);

      // Admin revokes report
      await adminRepo.revokeReport(
        scope: scope,
        reason: 'Pending administrative audit',
      );

      // Parent cannot see revoked report
      expect(await parentRepo.getReport(scope), isNull);
    });
  });

  group('Growth Passport Milestone Review Boundaries', () {
    test(
      'parents cannot publish, retract, or reopen growth passport milestones',
      () async {
        final store = _FakePassportStore();
        final teacherRepo = _createPassportRepo(
          role: DevelopmentAccessRole.teacher,
          store: store,
        );
        final parentRepo = _createPassportRepo(
          role: DevelopmentAccessRole.parent,
          store: store,
        );

        final draft = const GrowthPassportDraft(
          studentId: 'student-1',
          sourceObservationId: 'obs-1',
          category: DevelopmentCategoryType.creativityAndImagination,
          caption: 'Made a clay sculpture',
          assetRef: 'assets/development/art.png',
        );

        final created = await teacherRepo.create(draft);
        expect(created.publicationState, GrowthPassportPublicationState.draft);

        expect(
          () => parentRepo.publish(created.id),
          throwsA(isA<StateError>()),
        );
        expect(
          () => parentRepo.retract(created.id),
          throwsA(isA<StateError>()),
        );
        expect(() => parentRepo.reopen(created.id), throwsA(isA<StateError>()));
      },
    );

    test('edits to published growth passport milestones reset publication state to draft', () async {
      final store = _FakePassportStore();
      final teacherRepo = _createPassportRepo(
        role: DevelopmentAccessRole.teacher,
        store: store,
      );
      final parentRepo = _createPassportRepo(
        role: DevelopmentAccessRole.parent,
        store: store,
      );

      final draft = const GrowthPassportDraft(
        studentId: 'student-1',
        sourceObservationId: 'obs-1',
        category: DevelopmentCategoryType.independence,
        caption: 'Zipped jacket independently',
        assetRef: 'assets/development/star.png',
      );

      final created = await teacherRepo.create(draft);
      await teacherRepo.publish(created.id);

      // Parent sees published milestone
      expect(await parentRepo.read('student-1'), hasLength(1));

      // Teacher edits milestone caption
      final edited = await teacherRepo.edit(
        created.id,
        caption: 'Zipped winter jacket independently without assistance',
        category: DevelopmentCategoryType.independence,
        assetRef: 'assets/development/star.png',
      );

      // Milestone review boundary check: status resets to draft
      expect(edited.publicationState, GrowthPassportPublicationState.draft);
      expect(edited.isParentVisible, isFalse);

      // Parent can no longer view the milestone until re-published
      expect(await parentRepo.read('student-1'), isEmpty);

      // Re-publishing makes it visible again
      await teacherRepo.publish(created.id);
      expect(await parentRepo.read('student-1'), hasLength(1));
    });

    test(
      'authorized administrator can publish, retract, and reopen milestones',
      () async {
        final store = _FakePassportStore();
        final adminRepo = _createPassportRepo(
          role: DevelopmentAccessRole.admin,
          store: store,
          uid: 'admin-1',
        );
        final parentRepo = _createPassportRepo(
          role: DevelopmentAccessRole.parent,
          store: store,
        );

        final draft = const GrowthPassportDraft(
          studentId: 'student-1',
          sourceObservationId: 'obs-1',
          category: DevelopmentCategoryType.cognitiveExploration,
          caption: 'Pattern recognition milestone',
          assetRef: 'assets/development/star.png',
        );

        final created = await adminRepo.create(draft);
        expect(created.publicationState, GrowthPassportPublicationState.draft);

        final published = await adminRepo.publish(created.id);
        expect(
          published.publicationState,
          GrowthPassportPublicationState.published,
        );
        expect(await parentRepo.read('student-1'), hasLength(1));

        final retracted = await adminRepo.retract(created.id);
        expect(
          retracted.publicationState,
          GrowthPassportPublicationState.retracted,
        );
        expect(await parentRepo.read('student-1'), isEmpty);

        final reopened = await adminRepo.reopen(created.id);
        expect(reopened.publicationState, GrowthPassportPublicationState.draft);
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

DevelopmentMonthlyReportRepository _createReportRepo({
  required DevelopmentAccessRole role,
  required _FakeReportStore store,
  String uid = '',
}) {
  return DevelopmentMonthlyReportRepository(
    identityProvider: _FakeIdentityProvider(role, uid: uid),
    studentStore: _FakeStudentStore(),
    reportStore: store,
  );
}

GrowthPassportRepository _createPassportRepo({
  required DevelopmentAccessRole role,
  required _FakePassportStore store,
  String uid = '',
}) {
  return GrowthPassportRepository(
    identityProvider: _FakeIdentityProvider(role, uid: uid),
    studentStore: _FakeStudentStore(),
    passportStore: store,
  );
}

class _FakeIdentityProvider implements DevelopmentIdentityProvider {
  final DevelopmentAccessRole role;
  final String uid;

  _FakeIdentityProvider(this.role, {this.uid = ''});

  @override
  Future<VerifiedDevelopmentIdentity> verifiedIdentity() async {
    final effectiveUid = uid.isNotEmpty
        ? uid
        : (role == DevelopmentAccessRole.parent
              ? 'parent-1'
              : (role == DevelopmentAccessRole.admin
                    ? 'admin-1'
                    : 'teacher-1'));
    return VerifiedDevelopmentIdentity(
      uid: effectiveUid,
      role: role,
      nurseryId: 'nursery-1',
      assignedClassroomIds: const ['class-1'],
    );
  }
}

class _FakeStudentStore implements DevelopmentDocumentStore {
  _FakeStudentStore();

  @override
  Future<List<Map<String, dynamic>>> readAuthorizedStudents(
    VerifiedDevelopmentIdentity identity,
  ) async {
    if (identity.role == DevelopmentAccessRole.parent) {
      if (identity.uid != 'parent-1') return [];
    } else if (identity.role == DevelopmentAccessRole.teacher) {
      if (!identity.assignedClassroomIds.contains('class-1')) return [];
    }
    return [
      {
        'id': 'student-1',
        'nurseryId': 'nursery-1',
        'classroomId': 'class-1',
        'guardianUids': ['parent-1'],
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

class _FakePassportStore implements GrowthPassportDocumentStore {
  final Map<String, Map<String, dynamic>> records = {};
  int _counter = 0;

  @override
  Future<Map<String, dynamic>?> readObservation(
    VerifiedDevelopmentIdentity identity,
    String studentId,
    String observationId,
  ) async => {
    'id': observationId,
    'studentId': studentId,
    'nurseryId': identity.nurseryId,
    'classId': 'class-1',
    'reviewStatus': 'published',
  };

  @override
  Future<List<Map<String, dynamic>>> readPassports(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  ) async {
    return records.values
        .where((r) {
          if (r['studentId'] != studentId) return false;
          if (r['nurseryId'] != identity.nurseryId) return false;
          if (identity.role == DevelopmentAccessRole.parent &&
              r['publicationState'] != 'published') {
            return false;
          }
          return true;
        })
        .map((r) => Map<String, dynamic>.from(r))
        .toList();
  }

  @override
  Future<Map<String, dynamic>?> readPassport(
    VerifiedDevelopmentIdentity identity,
    String passportId,
  ) async {
    final record = records[passportId];
    if (record == null || record['nurseryId'] != identity.nurseryId) {
      return null;
    }
    if (identity.role == DevelopmentAccessRole.parent &&
        record['publicationState'] != 'published') {
      return null;
    }
    return Map<String, dynamic>.from(record);
  }

  @override
  Future<Map<String, dynamic>> createPassport(
    VerifiedDevelopmentIdentity identity,
    GrowthPassportDraft draft,
  ) async {
    _counter++;
    final id = 'passport-$_counter';
    final now = DateTime.now();
    final record = {
      'id': id,
      'studentId': draft.studentId,
      'nurseryId': identity.nurseryId,
      'sourceObservationId': draft.sourceObservationId,
      'category': draft.category.name,
      'caption': draft.caption,
      'assetRef': draft.assetRef,
      'publicationState': GrowthPassportPublicationState.draft.name,
      'authorUid': identity.uid,
      'createdAt': now,
      'updatedAt': now,
    };
    records[id] = record;
    return Map<String, dynamic>.from(record);
  }

  @override
  Future<Map<String, dynamic>> updatePassport(
    VerifiedDevelopmentIdentity identity,
    String passportId,
    Map<String, dynamic> changes,
  ) async {
    final existing = records[passportId];
    if (existing == null) throw StateError('Record not found');
    final updated = {
      ...existing,
      ...changes,
      'updatedAt': DateTime.now(),
      'reviewedBy': identity.uid,
    };
    records[passportId] = updated;
    return Map<String, dynamic>.from(updated);
  }
}
