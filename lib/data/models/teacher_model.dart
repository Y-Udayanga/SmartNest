class TeacherModel {
  final String id;
  final String name;
  final String title;
  final String nurseryName;
  final String primaryClassId;
  final String primaryClassName;
  final List<String> assignedClassIds;
  final String avatarEmoji;
  final String email;
  final String phone;
  final String bio;
  final int yearsOfExperience;

  const TeacherModel({
    required this.id,
    required this.name,
    required this.title,
    required this.nurseryName,
    required this.primaryClassId,
    required this.primaryClassName,
    this.assignedClassIds = const [],
    this.avatarEmoji = '👩‍🏫',
    required this.email,
    required this.phone,
    this.bio = 'Passionate early childhood educator dedicated to playful discovery and nurturing growth.',
    this.yearsOfExperience = 6,
  });
}
