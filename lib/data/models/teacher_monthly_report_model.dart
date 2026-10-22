class TeacherMonthlyReportModel {
  final String id;
  final String monthName;
  final String classroomName;
  final int totalScheduledDays;
  final double averageAttendanceRate;
  final int totalActivitiesLogged;
  final int totalObservationsCompleted;
  final int curriculumMilestonesMet;
  final String topDomainFocus;
  final String teacherSummaryNotes;
  final String aiClassroomTrendSummary;

  const TeacherMonthlyReportModel({
    required this.id,
    required this.monthName,
    required this.classroomName,
    required this.totalScheduledDays,
    required this.averageAttendanceRate,
    required this.totalActivitiesLogged,
    required this.totalObservationsCompleted,
    required this.curriculumMilestonesMet,
    required this.topDomainFocus,
    required this.teacherSummaryNotes,
    required this.aiClassroomTrendSummary,
  });
}
