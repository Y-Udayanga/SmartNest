import 'package:flutter/material.dart';

import '../../../../data/models/child_observation_model.dart';
import 'development_chart_models.dart';
import 'development_models.dart';

/// A daily activity record already authorized and scoped by the repository.
class DevelopmentActivityEvidence {
  final String id;
  final DateTime occurredAt;
  final String category;

  const DevelopmentActivityEvidence({
    required this.id,
    required this.occurredAt,
    required this.category,
  });
}

/// Evidence-based chart calculations for one already-authorized student.
///
/// Firestore timestamps are UTC. [timeZoneOffset] is the nursery reporting
/// offset used only for calendar bucketing; it never changes record inclusion.
class DevelopmentChartAnalytics {
  static const maxEvidenceRecords = 500;

  final List<ChildObservationModel> observations;
  final List<DevelopmentActivityEvidence> activities;
  final DateTime fromUtc;
  final DateTime toUtc;
  final Duration timeZoneOffset;

  DevelopmentChartAnalytics({
    required this.observations,
    required this.activities,
    required this.fromUtc,
    required this.toUtc,
    this.timeZoneOffset = Duration.zero,
  }) : assert(!toUtc.isBefore(fromUtc)) {
    if (observations.length > maxEvidenceRecords ||
        activities.length > maxEvidenceRecords) {
      throw ArgumentError(
        'Chart evidence is limited to $maxEvidenceRecords records per source.',
      );
    }
  }

  List<ChildObservationModel> get periodObservations =>
      observations.where((item) => _inPeriod(item.date)).toList();

  List<DevelopmentActivityEvidence> get periodActivities =>
      activities.where((item) => _inPeriod(item.occurredAt)).toList();

  int get totalObservations => periodObservations.length;
  int get totalActivities => periodActivities.length;

  List<ObservationTimelinePoint> monthlyObservationCounts() {
    final firstMonth = _localDate(fromUtc);
    final lastMonth = _localDate(toUtc);
    final result = <ObservationTimelinePoint>[];
    var month = DateTime(firstMonth.year, firstMonth.month);
    final end = DateTime(lastMonth.year, lastMonth.month);

    while (!month.isAfter(end)) {
      final count = periodObservations.where((item) {
        final date = _localDate(item.date);
        return date.year == month.year && date.month == month.month;
      }).length;
      result.add(
        ObservationTimelinePoint(
          label: _monthName(month.month),
          dateRangeText: '${_monthName(month.month)} ${month.year}',
          count: count,
          date: month,
        ),
      );
      month = DateTime(month.year, month.month + 1);
    }
    return result;
  }

  List<CategoryDistributionItem> categoryDistribution() {
    final total = totalObservations;
    return DevelopmentCategoryType.values.map((category) {
      final count = periodObservations.where((item) {
        final categories = <String>[item.domain, ...item.categories];
        return categories.any(
          (value) => DevelopmentCategoryType.fromString(value) == category,
        );
      }).length;
      return CategoryDistributionItem(
        category: category,
        count: count,
        percentage: total == 0 ? 0 : count / total,
        color: category.accentColor,
        pastelColor: category.pastelColor,
      );
    }).toList();
  }

  QualitativeTrendSummary indicatorGroups() {
    var exploring = 0;
    var practicing = 0;
    var confidence = 0;
    var notObserved = 0;
    for (final item in periodObservations) {
      switch (item.indicator) {
        case LearningObservationIndicator.exploring:
          exploring++;
        case LearningObservationIndicator.practicing:
          practicing++;
        case LearningObservationIndicator.showingConfidence:
          confidence++;
        case LearningObservationIndicator.notObserved:
          notObserved++;
      }
    }
    return QualitativeTrendSummary(
      exploringCount: exploring,
      practicingCount: practicing,
      showingConfidenceCount: confidence,
      notObservedCount: notObserved,
      total: totalObservations,
    );
  }

  List<ChartActivityCategoryItem> activityCategories() {
    final counts = <String, int>{};
    for (final activity in periodActivities) {
      final category = activity.category.trim();
      if (category.isNotEmpty) {
        counts[category] = (counts[category] ?? 0) + 1;
      }
    }
    return counts.entries
        .map(
          (entry) => ChartActivityCategoryItem(
            categoryName: entry.key,
            count: entry.value,
            emoji: _emojiFor(entry.key),
            color: _colorFor(entry.key),
          ),
        )
        .toList()
      ..sort((a, b) => a.categoryName.compareTo(b.categoryName));
  }

  bool _inPeriod(DateTime value) {
    final utc = value.toUtc();
    return !utc.isBefore(fromUtc.toUtc()) && !utc.isAfter(toUtc.toUtc());
  }

  DateTime _localDate(DateTime value) => value.toUtc().add(timeZoneOffset);

  static String _monthName(int month) => const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][month - 1];

  static String _emojiFor(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('art') || lower.contains('creat')) return '🎨';
    if (lower.contains('language') || lower.contains('story')) return '📖';
    if (lower.contains('physical') || lower.contains('motor')) return '🏃';
    if (lower.contains('social')) return '🤝';
    return '🧩';
  }

  static Color _colorFor(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('art') || lower.contains('creat')) {
      return const Color(0xFFD84A78);
    }
    if (lower.contains('language') || lower.contains('story')) {
      return const Color(0xFF4A90E2);
    }
    if (lower.contains('physical') || lower.contains('motor')) {
      return const Color(0xFFE0A62B);
    }
    if (lower.contains('social')) return const Color(0xFF45A875);
    return const Color(0xFF8A76C7);
  }
}
