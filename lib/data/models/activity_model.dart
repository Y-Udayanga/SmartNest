class ActivityModel {
  final String id;
  final String childId;
  final DateTime date;
  final String title;
  final String category; // Learning, Creative, Physical, Social, Rest
  final String description;
  final String time; // e.g. "8:30 AM"
  final String startTime;
  final String endTime;
  final int durationMinutes;
  final String teacherNotes;
  final String mood; // Happy, Calm, Excited, Tired
  final String participationStatus; // High Engagement, Active, Cooperative, Calm
  final String learningObjective;
  final List<String> skillsPracticed; // Creativity, Communication, Motor development, Teamwork, Problem-solving
  final List<String> learningDomains;
  final List<String> tags;
  final String iconName;
  final String illustrationEmoji;
  final String? photoUrl;

  const ActivityModel({
    required this.id,
    required this.childId,
    required this.date,
    required this.title,
    required this.category,
    required this.description,
    required this.time,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    required this.teacherNotes,
    required this.mood,
    this.participationStatus = 'Active & Engaged',
    this.learningObjective = 'Encourage holistic early childhood development.',
    this.skillsPracticed = const ['Communication', 'Curiosity'],
    this.learningDomains = const ['Cognitive', 'Social-Emotional'],
    this.tags = const [],
    required this.iconName,
    this.illustrationEmoji = '🎨',
    this.photoUrl,
  });
}

class DailyHighlightModel {
  final String id;
  final String childId;
  final DateTime date;
  final String bestMoment;
  final String newSkillPracticed;
  final String teacherObservation;
  final String illustrationEmoji;

  const DailyHighlightModel({
    required this.id,
    required this.childId,
    required this.date,
    required this.bestMoment,
    required this.newSkillPracticed,
    required this.teacherObservation,
    this.illustrationEmoji = '🌟',
  });
}
