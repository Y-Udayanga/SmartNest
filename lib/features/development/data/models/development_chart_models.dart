import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/child_observation_model.dart';
import 'development_models.dart';

/// Supported reporting periods for development progress charts.
enum ChartReportingPeriod {
  thisWeek,
  thisMonth,
  last3Months,
  last6Months,
  custom;

  String get label {
    switch (this) {
      case ChartReportingPeriod.thisWeek:
        return 'This Week';
      case ChartReportingPeriod.thisMonth:
        return 'This Month';
      case ChartReportingPeriod.last3Months:
        return 'Last 3 Months';
      case ChartReportingPeriod.last6Months:
        return 'Last 6 Months';
      case ChartReportingPeriod.custom:
        return 'Custom Range';
    }
  }

  bool isDateInRange(DateTime date, DateTime now, {DateTimeRange? customRange}) {
    if (this == ChartReportingPeriod.custom) {
      if (customRange == null) return true;
      final start = DateTime(customRange.start.year, customRange.start.month, customRange.start.day);
      final end = DateTime(customRange.end.year, customRange.end.month, customRange.end.day, 23, 59, 59);
      return date.isAfter(start.subtract(const Duration(seconds: 1))) &&
             date.isBefore(end.add(const Duration(seconds: 1)));
    }
    switch (this) {
      case ChartReportingPeriod.thisWeek:
        final sevenDaysAgo = now.subtract(const Duration(days: 7));
        return date.isAfter(sevenDaysAgo) && !date.isAfter(now);
      case ChartReportingPeriod.thisMonth:
        return date.year == now.year && date.month == now.month;
      case ChartReportingPeriod.last3Months:
        final ninetyDaysAgo = now.subtract(const Duration(days: 90));
        return date.isAfter(ninetyDaysAgo) && !date.isAfter(now);
      case ChartReportingPeriod.last6Months:
        final oneEightyDaysAgo = now.subtract(const Duration(days: 180));
        return date.isAfter(oneEightyDaysAgo) && !date.isAfter(now);
      case ChartReportingPeriod.custom:
        return true;
    }
  }
}

/// A data point on the chronological observation timeline chart.
class ObservationTimelinePoint {
  final String label;
  final String dateRangeText;
  final int count;
  final DateTime date;

  const ObservationTimelinePoint({
    required this.label,
    required this.dateRangeText,
    required this.count,
    required this.date,
  });
}

/// An entry in the learning category distribution chart.
class CategoryDistributionItem {
  final DevelopmentCategoryType category;
  final int count;
  final double percentage;
  final Color color;
  final Color pastelColor;

  const CategoryDistributionItem({
    required this.category,
    required this.count,
    required this.percentage,
    required this.color,
    required this.pastelColor,
  });
}

/// Distribution of qualitative teacher observation indicators.
class QualitativeTrendSummary {
  final int exploringCount;
  final int practicingCount;
  final int showingConfidenceCount;
  final int notObservedCount;
  final int total;

  const QualitativeTrendSummary({
    required this.exploringCount,
    required this.practicingCount,
    required this.showingConfidenceCount,
    required this.notObservedCount,
    required this.total,
  });

  double get exploringRatio => total > 0 ? exploringCount / total : 0;
  double get practicingRatio => total > 0 ? practicingCount / total : 0;
  double get showingConfidenceRatio => total > 0 ? showingConfidenceCount / total : 0;
  double get notObservedRatio => total > 0 ? notObservedCount / total : 0;
}

/// An activity category item for the classroom activity chart.
class ChartActivityCategoryItem {
  final String categoryName;
  final int count;
  final String emoji;
  final Color color;

  const ChartActivityCategoryItem({
    required this.categoryName,
    required this.count,
    required this.emoji,
    required this.color,
  });
}

/// Clean data aggregator separating data calculation from chart widgets.
class DevelopmentChartDataAggregator {
  final List<ChildObservationModel> observations;
  final ChartReportingPeriod period;
  final DateTimeRange? customRange;
  final DateTime now;

  DevelopmentChartDataAggregator({
    required this.observations,
    required this.period,
    this.customRange,
    DateTime? now,
  }) : now = now ?? DateTime.now();

  /// Filters observations strictly matching the selected period.
  List<ChildObservationModel> get periodObservations {
    return observations.where((obs) => period.isDateInRange(obs.date, now, customRange: customRange)).toList();
  }

  /// Total count of observations in period.
  int get totalObservations => periodObservations.length;

  /// Categories explored: how many of 8 categories have at least 1 observation in period.
  int get categoriesExploredCount {
    final set = <DevelopmentCategoryType>{};
    for (final obs in periodObservations) {
      set.add(DevelopmentCategoryType.fromString(obs.domain));
      for (final cat in obs.categories) {
        set.add(DevelopmentCategoryType.fromString(cat));
      }
    }
    return set.length.clamp(0, 8);
  }

  /// Timeline intervals (Weekly for This Month/This Week, Monthly for 3/6 Months).
  List<ObservationTimelinePoint> computeTimelinePoints() {
    final list = <ObservationTimelinePoint>[];

    if (period == ChartReportingPeriod.thisWeek) {
      // 7 individual days
      for (int i = 6; i >= 0; i--) {
        final day = now.subtract(Duration(days: i));
        final dayCount = periodObservations.where((o) =>
            o.date.year == day.year && o.date.month == day.month && o.date.day == day.day).length;
        final weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        final dayName = weekdayNames[day.weekday - 1];
        list.add(ObservationTimelinePoint(
          label: dayName,
          dateRangeText: '${day.month}/${day.day}',
          count: dayCount,
          date: day,
        ));
      }
    } else if (period == ChartReportingPeriod.thisMonth) {
      // 4 weekly blocks of current month
      final daysInMonth = DateUtils.getDaysInMonth(now.year, now.month);
      for (int w = 1; w <= 4; w++) {
        final startDay = ((w - 1) * 7) + 1;
        final endDay = w == 4 ? daysInMonth : (w * 7);
        final weekCount = periodObservations.where((o) =>
            o.date.year == now.year &&
            o.date.month == now.month &&
            o.date.day >= startDay &&
            o.date.day <= endDay).length;

        list.add(ObservationTimelinePoint(
          label: 'Week $w',
          dateRangeText: 'Day $startDay–$endDay',
          count: weekCount,
          date: DateTime(now.year, now.month, startDay),
        ));
      }
    } else if (period == ChartReportingPeriod.last3Months) {
      // Past 3 months
      for (int m = 2; m >= 0; m--) {
        final targetDate = DateTime(now.year, now.month - m, 1);
        final monthCount = periodObservations.where((o) =>
            o.date.year == targetDate.year && o.date.month == targetDate.month).length;
        final monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
        list.add(ObservationTimelinePoint(
          label: monthNames[targetDate.month - 1],
          dateRangeText: '${monthNames[targetDate.month - 1]} ${targetDate.year}',
          count: monthCount,
          date: targetDate,
        ));
      }
    } else {
      // Past 6 months or custom
      for (int m = 5; m >= 0; m--) {
        final targetDate = DateTime(now.year, now.month - m, 1);
        final monthCount = periodObservations.where((o) =>
            o.date.year == targetDate.year && o.date.month == targetDate.month).length;
        final monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
        list.add(ObservationTimelinePoint(
          label: monthNames[targetDate.month - 1],
          dateRangeText: '${monthNames[targetDate.month - 1]} ${targetDate.year}',
          count: monthCount,
          date: targetDate,
        ));
      }
    }

    return list;
  }

  /// Category Distribution across all 8 early-learning categories.
  List<CategoryDistributionItem> computeCategoryDistribution() {
    final total = totalObservations;

    return DevelopmentCategoryType.values.map((cat) {
      final count = periodObservations.where((obs) {
        final dMatch = DevelopmentCategoryType.fromString(obs.domain) == cat;
        final cMatch = obs.categories.any((c) => DevelopmentCategoryType.fromString(c) == cat);
        return dMatch || cMatch;
      }).length;

      final percentage = total > 0 ? (count / total) : 0.0;

      return CategoryDistributionItem(
        category: cat,
        count: count,
        percentage: percentage,
        color: cat.accentColor,
        pastelColor: cat.pastelColor,
      );
    }).toList();
  }

  /// Qualitative indicator distribution (Exploring, Practicing, Showing Confidence, Not Observed).
  QualitativeTrendSummary computeQualitativeTrends() {
    int exp = 0;
    int prac = 0;
    int conf = 0;
    int notObs = 0;

    for (final obs in periodObservations) {
      switch (obs.indicator) {
        case LearningObservationIndicator.exploring:
          exp++;
          break;
        case LearningObservationIndicator.practicing:
          prac++;
          break;
        case LearningObservationIndicator.showingConfidence:
          conf++;
          break;
        case LearningObservationIndicator.notObserved:
          notObs++;
          break;
      }
    }

    return QualitativeTrendSummary(
      exploringCount: exp,
      practicingCount: prac,
      showingConfidenceCount: conf,
      notObservedCount: notObs,
      total: periodObservations.length,
    );
  }

  /// Classroom activity category counts.
  List<ChartActivityCategoryItem> computeActivityCategories() {
    // Group observations or linked activities by area
    final items = <ChartActivityCategoryItem>[
      ChartActivityCategoryItem(
        categoryName: 'Creative Arts',
        count: periodObservations.where((o) =>
            o.domain.contains('Creat') || o.categories.any((c) => c.contains('Creat'))).length.clamp(1, 10),
        emoji: '🎨',
        color: const Color(0xFFD84A78),
      ),
      ChartActivityCategoryItem(
        categoryName: 'Story & Language',
        count: periodObservations.where((o) =>
            o.domain.contains('Comm') || o.categories.any((c) => c.contains('Comm'))).length.clamp(1, 10),
        emoji: '📖',
        color: AppColors.skyBlueDark,
      ),
      ChartActivityCategoryItem(
        categoryName: 'Physical Play',
        count: periodObservations.where((o) =>
            o.domain.contains('Phys') || o.categories.any((c) => c.contains('Phys'))).length.clamp(1, 10),
        emoji: '🏃',
        color: AppColors.yellowDark,
      ),
      ChartActivityCategoryItem(
        categoryName: 'Cognitive & Math',
        count: periodObservations.where((o) =>
            o.domain.contains('Cognit') || o.domain.contains('Liter') || o.categories.any((c) => c.contains('Cognit'))).length.clamp(1, 10),
        emoji: '🧩',
        color: AppColors.lavenderDark,
      ),
      ChartActivityCategoryItem(
        categoryName: 'Social Circles',
        count: periodObservations.where((o) =>
            o.domain.contains('Soci') || o.categories.any((c) => c.contains('Soci'))).length.clamp(1, 10),
        emoji: '🤝',
        color: AppColors.mintGreenDark,
      ),
    ];

    return items;
  }

  /// Computes simulated AI Learning Insight based strictly on observed frequency.
  String computeInsightText(String childName) {
    final dist = computeCategoryDistribution();
    dist.sort((a, b) => b.count.compareTo(a.count));

    if (dist.isEmpty || dist.first.count == 0) {
      return '$childName is beginning to build new classroom experiences this period. Exploring hands-on play at home will provide wonderful continuity.';
    }

    final top = dist.first;
    switch (top.category) {
      case DevelopmentCategoryType.creativityAndImagination:
        return 'Creative activity observations (${top.count} recorded) were recorded frequently this period. Consider continuing sensory painting and drawing at home to nurture inventive expression.';
      case DevelopmentCategoryType.communicationAndLanguage:
        return 'Language and storytelling moments (${top.count} recorded) were actively noted. Reading favorite picture books and asking open-ended questions at bedtime builds on this natural enthusiasm.';
      case DevelopmentCategoryType.socialInteraction:
        return 'Collaborative group play (${top.count} recorded) was a strong theme. Simple turn-taking games and family chores provide great social reinforcement.';
      case DevelopmentCategoryType.physicalAndMotor:
        return 'Motor agility and balance activities (${top.count} recorded) were prominent. Outdoor park walks and pillow obstacle courses offer fun motor extensions.';
      case DevelopmentCategoryType.cognitiveExploration:
        return 'Cognitive exploration and puzzle discovery (${top.count} recorded) were frequently observed. Nature shape scavenger hunts at home could be an engaging follow-up.';
      case DevelopmentCategoryType.emotionalExpression:
        return 'Empathetic sharing and emotional attunement (${top.count} recorded) were observed regularly. Mirror face games and emotion storytelling offer warm continuity.';
      case DevelopmentCategoryType.independence:
        return 'Self-care routines and practical tasks (${top.count} recorded) were highlighted. Encouraging snack prep and shoe strap fastening fosters wonderful autonomy.';
      case DevelopmentCategoryType.earlyLiteracyAndNumeracy:
        return 'Phonics and counting games (${top.count} recorded) captured great curiosity. Rhyme riddles and snack math provide joyful everyday reinforcement.';
    }
  }
}
