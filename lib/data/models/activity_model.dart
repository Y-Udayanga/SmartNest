class ActivityModel {
  final String id;
  final String childId;
  final String title;
  final String category; // Learning, Creative Arts, Sensory Play, Outdoor, Rest
  final String description;
  final String time;
  final int durationMinutes;
  final String teacherNotes;
  final String mood; // Joyful, Calm, Focused, Energetic, Sleepy
  final List<String> learningDomains; // Fine Motor, Cognitive, Language, Social-Emotional
  final List<String> tags;
  final String iconName;

  const ActivityModel({
    required this.id,
    required this.childId,
    required this.title,
    required this.category,
    required this.description,
    required this.time,
    required this.durationMinutes,
    required this.teacherNotes,
    required this.mood,
    required this.learningDomains,
    required this.tags,
    required this.iconName,
  });
}
