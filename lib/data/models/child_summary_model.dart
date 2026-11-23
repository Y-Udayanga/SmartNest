import 'package:flutter/material.dart';

class PeriodSummaryStats {
  final String period; // This Week, This Month, Previous Month
  final int daysAttended;
  final int totalPossibleDays;
  final int activitiesCount;
  final int mealsRecorded;
  final int homeActivitiesCount;
  final int upcomingEventsCount;
  final double attendanceRate;

  const PeriodSummaryStats({
    required this.period,
    required this.daysAttended,
    required this.totalPossibleDays,
    required this.activitiesCount,
    required this.mealsRecorded,
    required this.homeActivitiesCount,
    required this.upcomingEventsCount,
    required this.attendanceRate,
  });

  String get attendanceRatePercentage => '${attendanceRate.toStringAsFixed(0)}%';
}

class DevelopmentMilestone {
  final String domain; // Communication, Creativity, Social Interaction, Motor Skills, Early Numeracy, Problem-Solving
  final String levelLabel; // Showing Confidence, Practicing, Exploring
  final String description;
  final IconData icon;
  final double progressRatio;
  final Color themeColor;

  const DevelopmentMilestone({
    required this.domain,
    required this.levelLabel,
    required this.description,
    required this.icon,
    required this.progressRatio,
    required this.themeColor,
  });
}

class TeacherJourneyFeedback {
  final String teacherName;
  final String teacherRole;
  final String reportingDate;
  final String positiveObservation;
  final String skillsToPractice;
  final String parentGuidance;

  const TeacherJourneyFeedback({
    required this.teacherName,
    this.teacherRole = 'Lead Nursery Educator',
    required this.reportingDate,
    required this.positiveObservation,
    required this.skillsToPractice,
    required this.parentGuidance,
  });
}

class AiLearningInsightSummary {
  final String observedInterest;
  final String supportingClassroomActivity;
  final String recommendedHomeActivity;
  final String suggestedActivityId;
  final String rationale;
  final String continuitySkill;

  const AiLearningInsightSummary({
    required this.observedInterest,
    required this.supportingClassroomActivity,
    required this.recommendedHomeActivity,
    required this.suggestedActivityId,
    required this.rationale,
    required this.continuitySkill,
  });
}
