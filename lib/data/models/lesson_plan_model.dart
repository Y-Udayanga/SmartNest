class LessonPlanModel {
  final String id;
  final String title;
  final String classroomName;
  final DateTime date;
  final String theme;
  final List<String> objectives;
  final List<String> materials;
  final int activitiesCount;
  final double durationHours;
  final String status; // Draft, Approved, Active, Completed
  final String aiRecommendationHint;
  final String iconEmoji;

  const LessonPlanModel({
    required this.id,
    required this.title,
    required this.classroomName,
    required this.date,
    required this.theme,
    required this.objectives,
    required this.materials,
    required this.activitiesCount,
    this.durationHours = 3.5,
    this.status = 'Active',
    this.aiRecommendationHint = 'AI suggestion: Pair sensory leaf tracing with outdoor garden exploration.',
    this.iconEmoji = '🌿',
  });
}
