import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/config/dashboard_data_policy.dart';
import 'package:smartnest/features/development/data/repositories/development_repository.dart';
import 'package:smartnest/features/development/data/repositories/scoped_development_repository.dart';
import 'package:smartnest/features/parent/data/parent_module_environment.dart';
import 'package:smartnest/features/teacher/data/teacher_live_mode.dart';
import 'package:smartnest/features/ai/data/repositories/ai_result_repository.dart';
import 'package:smartnest/features/ai/data/models/ai_result.dart';
import 'package:smartnest/features/ai/data/models/ai_feature_type.dart';

class _Identity implements DevelopmentIdentityProvider {
  @override
  Future<VerifiedDevelopmentIdentity> verifiedIdentity() async =>
      const VerifiedDevelopmentIdentity(
        uid: 'real-parent',
        role: DevelopmentAccessRole.parent,
        nurseryId: 'real-nursery',
      );
}

class _Store extends Fake implements DevelopmentDocumentStore {
  _Store(this.read);
  final Future<List<Map<String, dynamic>>> Function() read;
  @override
  Future<List<Map<String, dynamic>>> readAuthorizedStudents(
    VerifiedDevelopmentIdentity identity,
  ) => read();
  @override
  Future<List<Map<String, dynamic>>> readAuthorizedObservations(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  ) async => [];
}

ScopedDevelopmentRepository _scope(_Store store) => ScopedDevelopmentRepository(
  identityProvider: _Identity(),
  documentStore: store,
);

void main() {
  test('production parent and teacher defaults never select fixtures, even offline', () {
    DashboardDataPolicy.disableFixtures();
    addTearDown(DashboardDataPolicy.enableFixtures);
    ParentModuleEnvironment.instance.debugReset();
    expect(ParentModuleEnvironment.instance.mode, ParentDataMode.live);
    expect(ParentModuleEnvironment.instance.demoCatalog, isNull);
    expect(useLiveTeacherData(), isTrue);
  });

  test(
    'switching a seeded repository to live mode removes every cached fixture',
    () async {
      final repo = DevelopmentRepository.create();
      addTearDown(repo.dispose);
      expect(repo.children, isNotEmpty);
      repo.configureLiveMode(scopedRepo: _scope(_Store(() async => [])));
      await repo.loadLiveChildren();
      expect(repo.children, isEmpty);
      expect(repo.selectedChildId, isEmpty);
      expect(repo.getRecentObservations('child_1'), isEmpty);
      expect(repo.getHighlights('child_1'), isEmpty);
      expect(repo.getPassportEntries('child_1'), isEmpty);
      expect(repo.getMilestones('child_1'), isEmpty);
      expect(repo.hasAiInsight('child_1'), isFalse);
      expect(repo.getAiInsight('child_1').isDemo, isFalse);
      final counts = repo.getSummaryStats('child_1');
      expect(counts.observationsThisMonth, 0);
      expect(counts.learningActivitiesRecorded, 0);
      expect(counts.recentMilestones, 0);
      expect(counts.categoriesExplored, 0);
    },
  );

  test(
    'late responses from the previous account cannot repopulate the dashboard',
    () async {
      final pending = Completer<List<Map<String, dynamic>>>();
      final repo = DevelopmentRepository.create(startEmpty: true);
      addTearDown(repo.dispose);
      repo.configureLiveMode(scopedRepo: _scope(_Store(() => pending.future)));
      final load = repo.loadLiveChildren();
      await Future<void>.delayed(Duration.zero);
      repo.clearLiveData();
      pending.complete([
        {
          'id': 'previous-child',
          'profile': {'fullName': 'Previous account child'},
        },
      ]);
      await load;
      expect(repo.children, isEmpty);
      expect(repo.selectedChildId, isEmpty);
      expect(repo.isLoading, isFalse);
    },
  );

  test('failed live reads show a failure instead of seeded children', () async {
    final repo = DevelopmentRepository.create(startEmpty: true);
    addTearDown(repo.dispose);
    repo.configureLiveMode(
      scopedRepo: _scope(
        _Store(() async => throw StateError('permission-denied')),
      ),
    );
    await repo.loadLiveChildren();
    expect(repo.children, isEmpty);
    expect(repo.errorMessage, isNotNull);
  });

  test('runtime AI results exclude simulated results belonging to the same account', () {
    DashboardDataPolicy.disableFixtures();
    addTearDown(DashboardDataPolicy.enableFixtures);
    final results = AIResultRepository.instance;
    results.resetSession();
    addTearDown(results.resetSession);
    for (final live in [false, true]) {
      results.addResult(
        AIResult(
          id: live ? 'live' : 'fixture',
          requestId: 'request',
          type: AIFeatureType.storyGeneration,
          title: 'Result',
          content: 'Content',
          sections: const [],
          createdAt: DateTime.utc(2026),
          mockStatus: AIMockStatus.generated,
          isSaved: false,
          ownerUserId: 'real-parent',
          promptSnapshot: '',
          fromCallable: live,
        ),
      );
    }
    expect(results.resultsFor('real-parent').map((result) => result.id), [
      'live',
    ]);
  });
}
