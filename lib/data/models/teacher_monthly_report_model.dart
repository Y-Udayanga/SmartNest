/// Model representing teacher's monthly reflections on classroom learning.
class MonthlyTeacherReflection {
  final String whatWentWell;
  final String challengesEncountered;
  final String learningHighlights;
  final String prioritiesNextMonth;
  final String teacherNotes;
  final DateTime? lastUpdated;

  const MonthlyTeacherReflection({
    required this.whatWentWell,
    required this.challengesEncountered,
    required this.learningHighlights,
    required this.prioritiesNextMonth,
    required this.teacherNotes,
    this.lastUpdated,
  });

  MonthlyTeacherReflection copyWith({
    String? whatWentWell,
    String? challengesEncountered,
    String? learningHighlights,
    String? prioritiesNextMonth,
    String? teacherNotes,
    DateTime? lastUpdated,
  }) {
    return MonthlyTeacherReflection(
      whatWentWell: whatWentWell ?? this.whatWentWell,
      challengesEncountered: challengesEncountered ?? this.challengesEncountered,
      learningHighlights: learningHighlights ?? this.learningHighlights,
      prioritiesNextMonth: prioritiesNextMonth ?? this.prioritiesNextMonth,
      teacherNotes: teacherNotes ?? this.teacherNotes,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

/// Classroom highlight item grounded in shared activities and records.
class ClassroomHighlightItem {
  final String title;
  final String emoji;
  final String category;
  final String description;
  final int participantCount;

  const ClassroomHighlightItem({
    required this.title,
    required this.emoji,
    required this.category,
    required this.description,
    required this.participantCount,
  });
}

/// Simulated AI Monthly Insight with deterministic guidance.
class SmartNestAiMonthlyInsight {
  final String trendSummary;
  final String suggestedImprovement;
  final String relatedCategory;
  final String recommendedActivity;

  const SmartNestAiMonthlyInsight({
    required this.trendSummary,
    required this.suggestedImprovement,
    required this.relatedCategory,
    required this.recommendedActivity,
  });
}

/// Attendance analytics aggregate for the reporting month.
class ReportAttendanceAnalytics {
  final int scheduledDays;
  final int totalRecords;
  final int presentCount;
  final int absentCount;
  final int lateCount;
  final int unmarkedCount;
  final double attendanceRate;
  final List<Map<String, dynamic>> weeklyTrends;

  const ReportAttendanceAnalytics({
    required this.scheduledDays,
    required this.totalRecords,
    required this.presentCount,
    required this.absentCount,
    required this.lateCount,
    required this.unmarkedCount,
    required this.attendanceRate,
    this.weeklyTrends = const [],
  });
}

/// Learning activities summary stats for the reporting month.
class MonthlyActivitiesStats {
  final int totalScheduled;
  final int completedCount;
  final int cancelledCount;
  final int ongoingCount;
  final int dailyRecordsLogged;
  final Map<String, int> categoryBreakdown;

  const MonthlyActivitiesStats({
    required this.totalScheduled,
    required this.completedCount,
    required this.cancelledCount,
    required this.ongoingCount,
    required this.dailyRecordsLogged,
    this.categoryBreakdown = const {},
  });
}

/// Lesson plan summary stats for the reporting month.
class MonthlyLessonPlanStats {
  final int totalPlans;
  final int completedCount;
  final int plannedCount;
  final int draftCount;
  final int cancelledCount;
  final double completionRate;

  const MonthlyLessonPlanStats({
    required this.totalPlans,
    required this.completedCount,
    required this.plannedCount,
    required this.draftCount,
    required this.cancelledCount,
    required this.completionRate,
  });
}

/// Observation aggregate stats for the reporting month.
class MonthlyObservationStats {
  final int totalObservations;
  final int studentsObservedCount;
  final int totalClassStudents;
  final int parentVisibleCount;
  final int privateTeacherCount;
  final Map<String, int> categoryBreakdown;

  const MonthlyObservationStats({
    required this.totalObservations,
    required this.studentsObservedCount,
    required this.totalClassStudents,
    required this.parentVisibleCount,
    required this.privateTeacherCount,
    this.categoryBreakdown = const {},
  });
}

/// Primary model representing a comprehensive Teacher Monthly Classroom Report.
class TeacherMonthlyReportModel {
  final String id;
  final String monthName;
  final int year;
  final int month;
  final String classroomName;
  final String classroomId;
  final String teacherName;
  final int totalScheduledDays;
  final double averageAttendanceRate;
  final int totalActivitiesLogged;
  final int totalObservationsCompleted;
  final int curriculumMilestonesMet;
  final String topDomainFocus;
  final String teacherSummaryNotes;
  final String aiClassroomTrendSummary;
  final ReportAttendanceAnalytics attendanceStats;
  final MonthlyActivitiesStats activitiesStats;
  final MonthlyLessonPlanStats lessonPlanStats;
  final MonthlyObservationStats observationStats;
  final List<ClassroomHighlightItem> highlights;
  final SmartNestAiMonthlyInsight aiInsight;
  final MonthlyTeacherReflection reflection;

  const TeacherMonthlyReportModel({
    required this.id,
    required this.monthName,
    this.year = 2026,
    this.month = 10,
    required this.classroomName,
    this.classroomId = 'class_1',
    this.teacherName = 'Ms. Nethmi Perera',
    required this.totalScheduledDays,
    required this.averageAttendanceRate,
    required this.totalActivitiesLogged,
    required this.totalObservationsCompleted,
    required this.curriculumMilestonesMet,
    required this.topDomainFocus,
    required this.teacherSummaryNotes,
    required this.aiClassroomTrendSummary,
    this.attendanceStats = const ReportAttendanceAnalytics(
      scheduledDays: 22,
      totalRecords: 528,
      presentCount: 476,
      absentCount: 28,
      lateCount: 24,
      unmarkedCount: 0,
      attendanceRate: 94.7,
    ),
    this.activitiesStats = const MonthlyActivitiesStats(
      totalScheduled: 24,
      completedCount: 20,
      cancelledCount: 1,
      ongoingCount: 1,
      dailyRecordsLogged: 18,
    ),
    this.lessonPlanStats = const MonthlyLessonPlanStats(
      totalPlans: 12,
      completedCount: 8,
      plannedCount: 3,
      draftCount: 1,
      cancelledCount: 0,
      completionRate: 72.7,
    ),
    this.observationStats = const MonthlyObservationStats(
      totalObservations: 24,
      studentsObservedCount: 18,
      totalClassStudents: 24,
      parentVisibleCount: 16,
      privateTeacherCount: 8,
    ),
    this.highlights = const [],
    this.aiInsight = const SmartNestAiMonthlyInsight(
      trendSummary:
          'Creative Arts and Phonics have the highest engagement this month. Children demonstrated strong social participation during collaborative circle times.',
      suggestedImprovement:
          'Consider balancing next month with additional gross motor and outdoor nature sessions.',
      relatedCategory: 'Creative Arts & Early Phonics',
      recommendedActivity: 'Classroom Shape Hunt & Outdoor Sensory Garden Trail',
    ),
    this.reflection = const MonthlyTeacherReflection(
      whatWentWell:
          'Color mixing and sandpaper letter tracing showed great engagement. Children greeted each other warmly during morning circles.',
      challengesEncountered:
          'Transitioning between free sensory play and quiet storytime requires 5-minute musical chime warnings.',
      learningHighlights:
          'Amaya and Ethan made significant milestones in phonetic recognition and verbal sharing.',
      prioritiesNextMonth:
          'Introduce number concepts up to 10 and plan our nursery garden nature walk.',
      teacherNotes:
          'Overall attendance was consistent and parent communication regarding absences was prompt.',
      lastUpdated: null,
    ),
  });
}
