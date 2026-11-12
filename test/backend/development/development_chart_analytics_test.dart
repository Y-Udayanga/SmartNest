import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/child_observation_model.dart';
import 'package:smartnest/features/development/data/models/development_chart_analytics.dart';
import 'package:smartnest/features/development/data/models/development_models.dart';

void main() {
  final from = DateTime.utc(2026, 1, 1);
  final to = DateTime.utc(2026, 2, 28, 21, 59, 59);

  test('reconciles monthly, category, indicator, and activity totals', () {
    final analytics = DevelopmentChartAnalytics(
      observations: [
        _observation(
          'obs-1',
          DateTime.utc(2026, 1, 15),
          DevelopmentCategoryType.creativityAndImagination,
          LearningObservationIndicator.exploring,
        ),
        _observation(
          'obs-2',
          DateTime.utc(2026, 2, 2),
          DevelopmentCategoryType.socialInteraction,
          LearningObservationIndicator.practicing,
        ),
      ],
      activities: [
        DevelopmentActivityEvidence(
          id: 'activity-1',
          occurredAt: DateTime.utc(2026, 1, 20),
          category: 'Creative Arts',
        ),
        DevelopmentActivityEvidence(
          id: 'activity-2',
          occurredAt: DateTime.utc(2026, 2, 3),
          category: 'Social Circles',
        ),
      ],
      fromUtc: from,
      toUtc: to,
    );

    expect(analytics.totalObservations, 2);
    expect(
      analytics.monthlyObservationCounts().fold<int>(
        0,
        (sum, point) => sum + point.count,
      ),
      analytics.totalObservations,
    );
    expect(
      analytics.categoryDistribution().fold<int>(
        0,
        (sum, item) => sum + item.count,
      ),
      analytics.totalObservations,
    );
    expect(analytics.indicatorGroups().total, analytics.totalObservations);
    expect(analytics.totalActivities, 2);
    expect(
      analytics.activityCategories().fold<int>(
        0,
        (sum, item) => sum + item.count,
      ),
      analytics.totalActivities,
    );
  });

  test(
    'preserves zero months and uses the explicit timezone for bucketing',
    () {
      final analytics = DevelopmentChartAnalytics(
        observations: [
          _observation(
            'obs-1',
            DateTime.utc(2026, 1, 31, 23, 30),
            DevelopmentCategoryType.communicationAndLanguage,
            LearningObservationIndicator.showingConfidence,
          ),
        ],
        activities: const [],
        fromUtc: from,
        toUtc: to,
        timeZoneOffset: const Duration(hours: 2),
      );

      final months = analytics.monthlyObservationCounts();
      expect(months.map((month) => month.count), [0, 1]);
      expect(analytics.indicatorGroups().notObservedCount, 0);
    },
  );

  test('excludes evidence outside the UTC period without scoring it', () {
    final analytics = DevelopmentChartAnalytics(
      observations: [
        _observation(
          'before',
          DateTime.utc(2025, 12, 31, 23, 59),
          DevelopmentCategoryType.independence,
          LearningObservationIndicator.notObserved,
        ),
      ],
      activities: const [],
      fromUtc: from,
      toUtc: to,
    );

    expect(analytics.totalObservations, 0);
    expect(analytics.indicatorGroups().total, 0);
    expect(
      analytics.categoryDistribution().every((item) => item.count == 0),
      isTrue,
    );
  });
}

ChildObservationModel _observation(
  String id,
  DateTime date,
  DevelopmentCategoryType category,
  LearningObservationIndicator indicator,
) {
  return ChildObservationModel(
    id: id,
    studentId: 'student-1',
    studentName: 'Test Student',
    studentAvatar: '👧',
    date: date,
    domain: category.displayName,
    observationNotes: 'Evidence',
    aiSuggestedSummary: '',
    indicator: indicator,
    categories: [category.displayName],
  );
}
