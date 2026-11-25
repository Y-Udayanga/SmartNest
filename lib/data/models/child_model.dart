class ChildModel {
  final String id;
  final String name;
  final int age;
  final String birthDate;
  final String className;
  final String teacherName;
  final String nurseryName;
  final String avatarEmoji;
  final String bloodGroup;
  final List<String> allergies;
  final String emergencyContact;
  final String parentName;
  final String enrollmentDate;
  final List<String> interests;
  final List<String> favoriteActivities;

  final String? studentId;

  const ChildModel({
    required this.id,
    required this.name,
    required this.age,
    required this.birthDate,
    required this.className,
    required this.teacherName,
    required this.nurseryName,
    required this.avatarEmoji,
    required this.bloodGroup,
    required this.allergies,
    required this.emergencyContact,
    required this.parentName,
    this.studentId,
    this.enrollmentDate = 'January 12, 2025',
    this.interests = const ['Storybooks', 'Finger Painting', 'Color Sorting', 'Nature Walks'],
    this.favoriteActivities = const ['Rainbow Color Sorting', 'Rhyme & Clap Parade', 'Sensory Water Play'],
  });

  String get studentDisplayId =>
      studentId ?? 'SN-${id.replaceAll("child_", "").padLeft(3, "0")}';
}
