import 'package:intl/intl.dart';

import '../../../../data/models/child_model.dart';
import '../models/parent_directory_record.dart';

/// Maps an authorized student document onto the existing [ChildModel] API.
class ParentChildMapper {
  const ParentChildMapper();

  ChildModel toChildModel({
    required ParentStudentRecord student,
    ParentClassroomRecord? classroom,
    ParentNurseryRecord? nursery,
    ParentStaffRecord? teacher,
    String? guardianName,
    DateTime? now,
  }) {
    final profile = student.profile;
    final birthDate = _birthDate(profile);
    final clock = now ?? DateTime.now();
    final age = _age(profile, birthDate, clock);
    final className =
        _text(profile, const ['className']) ??
        _nonEmpty(classroom?.name) ??
        'Classroom';
    final teacherName =
        _text(profile, const ['teacherName']) ??
        _nonEmpty(teacher?.displayName) ??
        'Teacher';
    final nurseryName =
        _text(profile, const ['nurseryName']) ??
        _nonEmpty(nursery?.name) ??
        'Nursery';

    return ChildModel(
      id: student.id,
      studentId: _text(profile, const ['admissionNumber']) ?? student.id,
      name:
          _text(profile, const ['fullName', 'name', 'displayName']) ?? 'Child',
      age: age,
      birthDate: birthDate == null
          ? 'Not recorded'
          : DateFormat('MMMM d, y').format(birthDate),
      className: className,
      teacherName: teacherName,
      nurseryName: nurseryName,
      avatarEmoji: _text(profile, const ['avatarEmoji']) ?? '🧒',
      bloodGroup: _text(profile, const ['bloodGroup']) ?? 'Not recorded',
      allergies: _texts(
        profile['allergies'],
        fallback: const ['None declared'],
      ),
      emergencyContact:
          _text(profile, const ['emergencyContact']) ?? 'Not recorded',
      parentName:
          _text(profile, const ['guardianName', 'parentName']) ??
          _nonEmpty(guardianName) ??
          'Guardian',
      enrollmentDate: _text(profile, const ['enrollmentDate']) ?? '',
      interests: _texts(profile['interests']),
      favoriteActivities: _texts(profile['favoriteActivities']),
    );
  }

  DateTime? _birthDate(Map<String, dynamic> profile) {
    for (final key in const ['dateOfBirth', 'birthDate', 'dob']) {
      final parsed = _date(profile[key]);
      if (parsed != null) return parsed;
    }
    return null;
  }

  DateTime? _date(dynamic raw) {
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  int _age(Map<String, dynamic> profile, DateTime? birthDate, DateTime now) {
    if (birthDate != null) {
      var age = now.year - birthDate.year;
      final birthday = DateTime(now.year, birthDate.month, birthDate.day);
      if (now.isBefore(birthday)) age -= 1;
      if (age >= 0 && age <= 18) return age;
    }
    final raw = profile['age'];
    if (raw is num) {
      final age = raw.round();
      if (age >= 0 && age <= 18) return age;
    }
    return 0;
  }

  String? _text(Map<String, dynamic> profile, List<String> keys) {
    for (final key in keys) {
      final value = _nonEmpty(
        profile[key] is String ? profile[key] as String : null,
      );
      if (value != null) return value;
    }
    return null;
  }

  String? _nonEmpty(String? raw) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) return null;
    return value;
  }

  List<String> _texts(dynamic raw, {List<String> fallback = const []}) {
    if (raw is! List) return fallback;
    final values = <String>[];
    for (final item in raw) {
      if (item is! String) continue;
      final value = item.trim();
      if (value.isEmpty) continue;
      values.add(value);
    }
    if (values.isEmpty) return fallback;
    return List<String>.unmodifiable(values);
  }
}
