import 'package:intl/intl.dart';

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

  String get formattedAge {
    DateTime? dob;
    if (birthDate.isNotEmpty && birthDate != 'Not recorded') {
      dob = DateTime.tryParse(birthDate);
      if (dob == null) {
        try {
          dob = DateFormat('MMMM d, y').parse(birthDate);
        } catch (_) {
          try {
            dob = DateFormat('MMM d, yyyy').parse(birthDate);
          } catch (_) {}
        }
      }
    }
    final now = DateTime.now();
    if (dob != null && dob.isBefore(now)) {
      int years = now.year - dob.year;
      int months = (now.year - dob.year) * 12 + (now.month - dob.month);
      if (now.day < dob.day) {
        months -= 1;
      }
      if (years < 1 || months < 12) {
        final displayMonths = months > 0 ? months : 0;
        if (displayMonths == 0) return '1 month';
        return '$displayMonths ${displayMonths == 1 ? 'month' : 'months'}';
      }
      return '$years yrs';
    }

    if (age > 0) {
      return '$age yrs';
    }
    return '1 yr';
  }
}
