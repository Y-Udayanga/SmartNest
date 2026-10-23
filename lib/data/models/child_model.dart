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
  });

  String get studentDisplayId =>
      studentId ?? 'SN-${id.replaceAll("child_", "").padLeft(3, "0")}';
}
