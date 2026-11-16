import '../../../../core/config/live_record_policy.dart';

/// Server copies of the parent directory documents this module is allowed to read.
///
/// The Firestore `role` field is intentionally absent. It is a display mirror,
/// not an authorization source.
class ParentUserRecord {
  const ParentUserRecord({
    required this.uid,
    required this.linkedStudentIds,
    this.nurseryId,
    this.fullName,
  });

  final String uid;
  final List<String> linkedStudentIds;
  final String? nurseryId;
  final String? fullName;

  factory ParentUserRecord.fromMap(String uid, Map<String, dynamic> data) {
    return ParentUserRecord(
      uid: uid,
      linkedStudentIds: readStringList(data['linkedStudentIds']),
      nurseryId: readOptionalString(data['nurseryId']),
      fullName: readOptionalString(data['fullName']),
    );
  }
}

class ParentStudentRecord {
  const ParentStudentRecord({
    required this.id,
    required this.nurseryId,
    required this.classroomId,
    required this.guardianUids,
    required this.status,
    required this.profile,
    this.isSample = false,
  });

  final String id;
  final String nurseryId;
  final String classroomId;
  final List<String> guardianUids;
  final String status;
  final Map<String, dynamic> profile;
  final bool isSample;

  /// [documentId] is the Firestore document id. A body field named `id` is ignored.
  factory ParentStudentRecord.fromMap(
    String documentId,
    Map<String, dynamic> data,
  ) {
    final profile = readProfile(data['profile']);
    final merged = Map<String, dynamic>.from(profile);
    for (final key in const [
      'fullName',
      'name',
      'displayName',
      'dateOfBirth',
      'birthDate',
      'dob',
      'age',
      'avatarEmoji',
      'bloodGroup',
      'allergies',
      'emergencyContact',
      'guardianName',
      'parentName',
      'enrollmentDate',
      'interests',
      'favoriteActivities',
      'className',
      'teacherName',
      'nurseryName',
      'admissionNumber',
    ]) {
      if (!merged.containsKey(key) && data[key] != null) {
        merged[key] = data[key];
      }
    }

    return ParentStudentRecord(
      id: documentId,
      isSample: !LiveRecordPolicy.includes(data),
      nurseryId: readOptionalString(data['nurseryId']) ?? '',
      classroomId: readOptionalString(data['classroomId']) ?? '',
      guardianUids: readStringList(data['guardianUids']),
      status: readOptionalString(data['status']) ?? 'active',
      profile: Map<String, dynamic>.unmodifiable(merged),
    );
  }
}

class ParentClassroomRecord {
  const ParentClassroomRecord({
    required this.id,
    required this.nurseryId,
    required this.name,
    required this.staffUids,
  });

  final String id;
  final String nurseryId;
  final String name;
  final List<String> staffUids;

  factory ParentClassroomRecord.fromMap(
    String documentId,
    Map<String, dynamic> data,
  ) {
    return ParentClassroomRecord(
      id: documentId,
      nurseryId: readOptionalString(data['nurseryId']) ?? '',
      name:
          readOptionalString(data['name']) ??
          readOptionalString(data['className']) ??
          '',
      staffUids: readStringList(data['staffUids']),
    );
  }
}

class ParentNurseryRecord {
  const ParentNurseryRecord({required this.id, required this.name});

  final String id;
  final String name;

  factory ParentNurseryRecord.fromMap(
    String documentId,
    Map<String, dynamic> data,
  ) {
    return ParentNurseryRecord(
      id: documentId,
      name: readOptionalString(data['name']) ?? '',
    );
  }
}

class ParentStaffRecord {
  const ParentStaffRecord({
    required this.id,
    required this.displayName,
    required this.nurseryId,
  });

  final String id;
  final String displayName;
  final String nurseryId;

  factory ParentStaffRecord.fromMap(
    String documentId,
    Map<String, dynamic> data,
  ) {
    return ParentStaffRecord(
      id: documentId,
      displayName:
          readOptionalString(data['fullName']) ??
          readOptionalString(data['name']) ??
          '',
      nurseryId: readOptionalString(data['nurseryId']) ?? '',
    );
  }
}

List<String> readStringList(dynamic raw) {
  if (raw is! List) return const [];
  final seen = <String>{};
  final values = <String>[];
  for (final item in raw) {
    if (item == null) continue;
    final value = item.toString().trim();
    if (value.isEmpty || !seen.add(value)) continue;
    values.add(value);
  }
  return List<String>.unmodifiable(values);
}

String? readOptionalString(dynamic raw) {
  if (raw is! String) return null;
  final value = raw.trim();
  if (value.isEmpty) return null;
  return value;
}

Map<String, dynamic> readProfile(dynamic raw) {
  if (raw is! Map) return const {};
  return raw.map((key, value) => MapEntry(key.toString(), value));
}
