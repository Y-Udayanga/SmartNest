class ClassroomModel {
  final String id;
  final String name;
  final String ageGroup;
  final String roomNumber;
  final int totalCapacity;
  final String leadTeacherId;
  final String leadTeacherName;
  final String assistantTeacherName;
  final String emoji;
  final String description;

  const ClassroomModel({
    required this.id,
    required this.name,
    required this.ageGroup,
    required this.roomNumber,
    required this.totalCapacity,
    required this.leadTeacherId,
    required this.leadTeacherName,
    required this.assistantTeacherName,
    this.emoji = '🌱',
    this.description = 'Active learning, sensory play, and early phonics.',
  });
}
