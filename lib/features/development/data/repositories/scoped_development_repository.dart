import '../../../../core/config/live_record_policy.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import '../../../../data/models/child_model.dart';
import '../../../../data/models/child_observation_model.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../models/development_models.dart';

enum DevelopmentAccessRole { parent, teacher, admin }

enum DevelopmentObservationVisibility { published, all }

class DevelopmentObservationQuery {
  final String studentId;
  final DevelopmentCategoryType? category;
  final DateTime? from;
  final DateTime? to;
  final LearningObservationIndicator? indicator;
  final DevelopmentObservationVisibility visibility;
  final int pageSize;
  final DevelopmentObservationCursor? cursor;

  const DevelopmentObservationQuery({
    required this.studentId,
    this.category,
    this.from,
    this.to,
    this.indicator,
    this.visibility = DevelopmentObservationVisibility.published,
    this.pageSize = 20,
    this.cursor,
  }) : assert(pageSize > 0 && pageSize <= 100);
}

class DevelopmentObservationCursor {
  final Object value;

  const DevelopmentObservationCursor(this.value);
}

class DevelopmentObservationPage {
  final List<Map<String, dynamic>> records;
  final DevelopmentObservationCursor? nextCursor;

  const DevelopmentObservationPage({
    required this.records,
    required this.nextCursor,
  });
}

/// Authorization data obtained from a verified Firebase identity.
///
/// The values in this object are not request parameters. Production callers
/// must obtain them from [FirebaseDevelopmentIdentityProvider], which reads
/// Firebase Auth custom claims.
class VerifiedDevelopmentIdentity {
  final String uid;
  final DevelopmentAccessRole role;
  final String nurseryId;
  final List<String> assignedClassroomIds;

  const VerifiedDevelopmentIdentity({
    required this.uid,
    required this.role,
    required this.nurseryId,
    this.assignedClassroomIds = const [],
  });
}

abstract interface class DevelopmentIdentityProvider {
  Future<VerifiedDevelopmentIdentity> verifiedIdentity();
}

class FirebaseDevelopmentIdentityProvider
    implements DevelopmentIdentityProvider {
  final FirebaseAuth _auth;

  FirebaseDevelopmentIdentityProvider({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  @override
  Future<VerifiedDevelopmentIdentity> verifiedIdentity() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('A signed-in Firebase user is required.');
    }

    final token = await user.getIdTokenResult(true);
    final claims = token.claims ?? const <String, dynamic>{};
    var role = claims['role'] as String?;
    var nurseryId = claims['nurseryId'] as String?;
    var assignedClassrooms = _stringList(claims['assignedClassroomIds']);

    // Fallback 1: AuthRepositoryProvider currentUser
    if (role == null || nurseryId == null || nurseryId.isEmpty) {
      final profile = AuthRepositoryProvider.instance.currentUser;
      if (profile != null) {
        role ??= profile.role.id;
        nurseryId ??= profile.nurseryId;
        if (assignedClassrooms.isEmpty) {
          assignedClassrooms = profile.assignedClassroomIds;
        }
      }
    }

    // Fallback 2: Firestore users/{uid} document
    if (role == null || nurseryId == null || nurseryId.isEmpty) {
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        final data = userDoc.data();
        if (data != null) {
          role ??= data['role'] as String?;
          nurseryId ??= data['nurseryId'] as String?;
          if (assignedClassrooms.isEmpty) {
            assignedClassrooms = _stringList(data['assignedClassroomIds']);
          }
        }
      } catch (_) {}
    }

    if (role != 'parent' && role != 'teacher' && role != 'admin') {
      throw StateError(
        'Development access requires a verified parent, teacher, or admin role.',
      );
    }
    if (nurseryId is! String || nurseryId.isEmpty) {
      throw StateError('The signed-in user has no verified nursery scope.');
    }

    return VerifiedDevelopmentIdentity(
      uid: user.uid,
      role: role == 'parent'
          ? DevelopmentAccessRole.parent
          : (role == 'admin'
                ? DevelopmentAccessRole.admin
                : DevelopmentAccessRole.teacher),
      nurseryId: nurseryId,
      assignedClassroomIds: assignedClassrooms,
    );
  }
}

abstract interface class DevelopmentDocumentStore {
  Future<List<Map<String, dynamic>>> readAuthorizedStudents(
    VerifiedDevelopmentIdentity identity,
  );

  Future<List<Map<String, dynamic>>> readAuthorizedObservations(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  );

  Future<DevelopmentObservationPage> readObservationPage(
    VerifiedDevelopmentIdentity identity,
    DevelopmentObservationQuery query,
  );
}

/// Firestore adapter whose queries mirror the v1 security-rule predicates.
class FirestoreDevelopmentDocumentStore implements DevelopmentDocumentStore {
  final FirebaseFirestore _firestore;

  FirestoreDevelopmentDocumentStore({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<List<Map<String, dynamic>>> readAuthorizedStudents(
    VerifiedDevelopmentIdentity identity,
  ) async {
    if (identity.role == DevelopmentAccessRole.parent) {
      try {
        final userDoc =
            await _firestore.collection('users').doc(identity.uid).get();
        final linkedIds = (userDoc.data()?['linkedStudentIds'] as List? ?? [])
            .whereType<String>()
            .toList();
        if (linkedIds.isNotEmpty) {
          final students = <Map<String, dynamic>>[];
          for (final id in linkedIds) {
            try {
              final studentDoc =
                  await _firestore.collection('students').doc(id).get();
              if (studentDoc.exists && studentDoc.data() != null) {
                final data = studentDoc.data()!;
                if (data['nurseryId'] == identity.nurseryId) {
                  students.add({'id': studentDoc.id, ...data});
                }
              }
            } catch (_) {}
          }
          if (students.isNotEmpty) {
            return students
                .where((s) => LiveRecordPolicy.includes(s))
                .toList();
          }
        }
      } catch (_) {}
    }

    Query<Map<String, dynamic>> query = _firestore
        .collection('students')
        .where('nurseryId', isEqualTo: identity.nurseryId);

    if (identity.role == DevelopmentAccessRole.parent) {
      query = query.where('guardianUids', arrayContains: identity.uid);
    } else if (identity.role == DevelopmentAccessRole.teacher) {
      if (identity.assignedClassroomIds.isEmpty) return const [];
      query = query.where(
        'classroomId',
        whereIn: identity.assignedClassroomIds.take(30).toList(),
      );
    }

    try {
      final snapshot = await query.get();
      return snapshot.docs
          .where((doc) => LiveRecordPolicy.includes(doc.data()))
          .map((doc) => {'id': doc.id, ...doc.data()})
          .toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<Map<String, dynamic>>> readAuthorizedObservations(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  ) async {
    Query<Map<String, dynamic>> query = _firestore
        .collection('observations')
        .where('nurseryId', isEqualTo: identity.nurseryId)
        .where('studentId', isEqualTo: studentId);

    if (identity.role == DevelopmentAccessRole.parent) {
      // Publication is enforced in the query as well as by Firestore rules.
      query = query.where('reviewStatus', isEqualTo: 'published');
    } else if (identity.role == DevelopmentAccessRole.teacher) {
      query = query.where(
        'classId',
        whereIn: identity.assignedClassroomIds.take(30).toList(),
      );
    }

    try {
      final snapshot = await query.get();
      return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<DevelopmentObservationPage> readObservationPage(
    VerifiedDevelopmentIdentity identity,
    DevelopmentObservationQuery observationQuery,
  ) async {
    if (identity.role == DevelopmentAccessRole.teacher &&
        identity.assignedClassroomIds.isEmpty) {
      return const DevelopmentObservationPage(records: [], nextCursor: null);
    }

    Query<Map<String, dynamic>> query = _firestore
        .collection('observations')
        .where('nurseryId', isEqualTo: identity.nurseryId)
        .where('studentId', isEqualTo: observationQuery.studentId);

    if (identity.role == DevelopmentAccessRole.parent ||
        observationQuery.visibility ==
            DevelopmentObservationVisibility.published) {
      query = query.where('reviewStatus', isEqualTo: 'published');
    }
    if (identity.role == DevelopmentAccessRole.teacher) {
      query = query.where(
        'classId',
        whereIn: identity.assignedClassroomIds.take(30).toList(),
      );
    }
    if (observationQuery.category != null) {
      query = query.where(
        'categories',
        arrayContains: observationQuery.category!.displayName,
      );
    }
    if (observationQuery.indicator != null) {
      query = query.where(
        'indicator',
        isEqualTo: observationQuery.indicator!.name,
      );
    }
    if (observationQuery.from != null) {
      query = query.where(
        'observedAt',
        isGreaterThanOrEqualTo: Timestamp.fromDate(observationQuery.from!),
      );
    }
    if (observationQuery.to != null) {
      query = query.where(
        'observedAt',
        isLessThanOrEqualTo: Timestamp.fromDate(observationQuery.to!),
      );
    }

    query = query
        .orderBy('observedAt', descending: true)
        .limit(observationQuery.pageSize);
    final cursor = observationQuery.cursor?.value;
    if (cursor is DocumentSnapshot<Map<String, dynamic>>) {
      query = query.startAfterDocument(cursor);
    }

    final snapshot = await query.get();
    return DevelopmentObservationPage(
      records: snapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data()})
          .toList(),
      nextCursor: snapshot.docs.length < observationQuery.pageSize
          ? null
          : DevelopmentObservationCursor(snapshot.docs.last),
    );
  }
}

/// Parent/teacher-scoped development reads with stable student identity mapping.
class ScopedDevelopmentRepository {
  final DevelopmentIdentityProvider _identityProvider;
  final DevelopmentDocumentStore _documentStore;

  DevelopmentIdentityProvider get identityProvider => _identityProvider;

  ScopedDevelopmentRepository({
    required this._identityProvider,
    required this._documentStore,
  });

  factory ScopedDevelopmentRepository.firebase({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) {
    return ScopedDevelopmentRepository(
      identityProvider: FirebaseDevelopmentIdentityProvider(auth: auth),
      documentStore: FirestoreDevelopmentDocumentStore(firestore: firestore),
    );
  }

  Future<List<ChildModel>> loadChildren() async {
    final identity = await _identityProvider.verifiedIdentity();
    final records = await _documentStore.readAuthorizedStudents(identity);
    return records.where(LiveRecordPolicy.includes).map(_mapStudent).toList();
  }

  Future<List<ChildObservationModel>> loadObservations(String studentId) async {
    if (studentId.trim().isEmpty) {
      throw ArgumentError.value(studentId, 'studentId', 'must not be empty');
    }
    final identity = await _identityProvider.verifiedIdentity();
    final students = await _documentStore.readAuthorizedStudents(identity);
    if (!students.any(
      (student) =>
          LiveRecordPolicy.includes(student) && student['id'] == studentId,
    )) {
      throw StateError(
        'The signed-in user is not authorized for student $studentId.',
      );
    }

    final records = await _documentStore.readAuthorizedObservations(
      identity,
      studentId,
    );
    return records
        .map((record) => _mapObservation(record, identity.role))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<DevelopmentObservationPageModel> loadObservationPage(
    DevelopmentObservationQuery query,
  ) async {
    if (query.studentId.trim().isEmpty) {
      throw ArgumentError.value(
        query.studentId,
        'studentId',
        'must not be empty',
      );
    }
    final identity = await _identityProvider.verifiedIdentity();
    final students = await _documentStore.readAuthorizedStudents(identity);
    if (!students.any(
      (student) =>
          LiveRecordPolicy.includes(student) &&
          student['id'] == query.studentId,
    )) {
      throw StateError(
        'The signed-in user is not authorized for student ${query.studentId}.',
      );
    }

    final page = await _documentStore.readObservationPage(identity, query);
    return DevelopmentObservationPageModel(
      observations: page.records
          .map((record) => _mapObservation(record, identity.role))
          .toList(),
      nextCursor: page.nextCursor,
    );
  }

  Future<ScopedDevelopmentChild> loadChild(String studentId) async {
    final children = await loadChildren();
    final child = children
        .where((candidate) => candidate.id == studentId)
        .firstOrNull;
    if (child == null) {
      throw StateError(
        'The signed-in user is not authorized for student $studentId.',
      );
    }
    return ScopedDevelopmentChild(
      student: child,
      observations: await loadObservations(studentId),
    );
  }

  ChildModel _mapStudent(Map<String, dynamic> record) {
    final profile = _map(record['profile']);
    final studentId = _string(record['id']);
    final name = _string(
      profile['fullName'] ?? record['fullName'] ?? record['name'],
      fallback: 'Student',
    );

    final rawDob = profile['dateOfBirth'] ??
        record['dateOfBirth'] ??
        profile['birthDate'] ??
        record['birthDate'] ??
        profile['dob'] ??
        record['dob'];

    DateTime? dob;
    if (rawDob is Timestamp) {
      dob = rawDob.toDate();
    } else if (rawDob is DateTime) {
      dob = rawDob;
    } else if (rawDob is String && rawDob.trim().isNotEmpty) {
      dob = DateTime.tryParse(rawDob);
      if (dob == null) {
        try {
          dob = DateFormat('MMMM d, y').parse(rawDob);
        } catch (_) {
          try {
            dob = DateFormat('MMM d, yyyy').parse(rawDob);
          } catch (_) {}
        }
      }
    }

    int age = _int(profile['age'] ?? record['age']);
    if (age <= 0 && dob != null) {
      final now = DateTime.now();
      var calculatedAge = now.year - dob.year;
      final birthday = DateTime(now.year, dob.month, dob.day);
      if (now.isBefore(birthday)) calculatedAge -= 1;
      if (calculatedAge >= 0) age = calculatedAge;
    }

    final birthDateStr = dob != null
        ? DateFormat('MMMM d, y').format(dob)
        : _dateText(rawDob);

    final rawClass = _string(
      profile['className'] ??
          record['className'] ??
          record['classroomName'] ??
          profile['classroom'] ??
          record['classId'],
    );
    final className = rawClass.isNotEmpty ? rawClass : 'Grade Nursery';

    final teacherName = _string(
      profile['teacherName'] ??
          record['teacherName'] ??
          record['teacher'],
    );

    final nurseryName = _string(
      profile['nurseryName'] ??
          record['nurseryName'] ??
          record['nurseryId'],
      fallback: 'Sunflower Garden',
    );

    final avatarEmoji = _string(
      profile['avatarEmoji'] ?? record['avatarEmoji'],
      fallback: '🧒',
    );

    return ChildModel(
      id: studentId,
      studentId: studentId,
      name: name,
      age: age,
      birthDate: birthDateStr,
      className: className,
      teacherName: teacherName,
      nurseryName: nurseryName,
      avatarEmoji: avatarEmoji,
      bloodGroup: _string(profile['bloodGroup']),
      allergies: _stringList(profile['allergies']),
      emergencyContact: _string(profile['emergencyContact']),
      parentName: _string(profile['parentName']),
      enrollmentDate: _dateText(record['enrollmentDate']),
      interests: _stringList(profile['interests']),
      favoriteActivities: _stringList(profile['favoriteActivities']),
    );
  }

  ChildObservationModel _mapObservation(
    Map<String, dynamic> record,
    DevelopmentAccessRole role,
  ) {
    final categories = _stringList(record['categories']);
    final primaryCategory = _string(
      record['category'] ?? (categories.isNotEmpty ? categories.first : null),
      fallback: 'Development',
    );
    final observationDate = _timestamp(record['observedAt'] ?? record['date']);
    final status = _string(record['reviewStatus']).toLowerCase();
    final parentVisible =
        role == DevelopmentAccessRole.parent || status == 'published';
    return ChildObservationModel(
      id: _string(record['id']),
      studentId: _string(record['studentId']),
      studentName: _string(record['studentName'], fallback: 'Student'),
      studentAvatar: _string(record['studentAvatar'], fallback: '👧'),
      date: observationDate,
      domain: primaryCategory,
      title: _string(record['title'], fallback: primaryCategory),
      description: _string(
        record['description'] ??
            (role == DevelopmentAccessRole.parent
                ? 'Classroom learning observation'
                : record['observationNotes']),
      ),
      observationNotes: role == DevelopmentAccessRole.parent
          ? ''
          : _string(record['observationNotes'] ?? record['notes']),
      aiSuggestedSummary: _string(record['aiSuggestedSummary']),
      isParentVisible: parentVisible,
      tags: _stringList(record['tags']),
      learningMilestone: _string(record['learningMilestone']),
      teacherRecommendation: _string(record['teacherRecommendation']),
      indicator: _indicator(record['indicator']),
      categories: categories.isEmpty ? [primaryCategory] : categories,
      associatedActivityId: _nullableString(record['associatedActivityId']),
      associatedActivityTitle: _nullableString(
        record['associatedActivityTitle'],
      ),
      homeActivitySuggestions: _stringList(record['homeActivitySuggestions']),
      observedInterests: _stringList(record['observedInterests']),
      isDraft: status == 'draft',
    );
  }
}

class ScopedDevelopmentChild {
  final ChildModel student;
  final List<ChildObservationModel> observations;

  const ScopedDevelopmentChild({
    required this.student,
    required this.observations,
  });
}

class DevelopmentObservationPageModel {
  final List<ChildObservationModel> observations;
  final DevelopmentObservationCursor? nextCursor;

  const DevelopmentObservationPageModel({
    required this.observations,
    required this.nextCursor,
  });
}

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

String _string(Object? value, {String fallback = ''}) =>
    value is String && value.trim().isNotEmpty ? value : fallback;

String? _nullableString(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

List<String> _stringList(Object? value) => value is Iterable
    ? value.whereType<String>().where((item) => item.isNotEmpty).toList()
    : const [];

int _int(Object? value) =>
    value is int ? value : (value is num ? value.toInt() : 0);

String _dateText(Object? value) {
  if (value is Timestamp) return value.toDate().toIso8601String();
  if (value is DateTime) return value.toIso8601String();
  return _string(value);
}

DateTime _timestamp(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) {
    return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
  }
  return DateTime.fromMillisecondsSinceEpoch(0);
}

LearningObservationIndicator _indicator(Object? value) {
  switch (_string(value)
      .toLowerCase()
      .replaceAll('-', '')
      .replaceAll('_', '')) {
    case 'exploring':
      return LearningObservationIndicator.exploring;
    case 'practicing':
      return LearningObservationIndicator.practicing;
    case 'showingconfidence':
      return LearningObservationIndicator.showingConfidence;
    default:
      return LearningObservationIndicator.notObserved;
  }
}
