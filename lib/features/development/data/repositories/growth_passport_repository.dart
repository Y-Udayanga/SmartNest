import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/development_models.dart';
import 'scoped_development_repository.dart';

enum GrowthPassportPublicationState { draft, published, retracted }

class GrowthPassportDraft {
  final String studentId;
  final String sourceObservationId;
  final DevelopmentCategoryType category;
  final String caption;
  final String assetRef;

  const GrowthPassportDraft({
    required this.studentId,
    required this.sourceObservationId,
    required this.category,
    required this.caption,
    required this.assetRef,
  });
}

class GrowthPassportRecord {
  final String id;
  final String studentId;
  final String nurseryId;
  final String sourceObservationId;
  final DevelopmentCategoryType category;
  final String caption;
  final String assetRef;
  final GrowthPassportPublicationState publicationState;
  final String authorUid;
  final DateTime createdAt;
  final DateTime updatedAt;

  const GrowthPassportRecord({
    required this.id,
    required this.studentId,
    required this.nurseryId,
    required this.sourceObservationId,
    required this.category,
    required this.caption,
    required this.assetRef,
    required this.publicationState,
    required this.authorUid,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isParentVisible =>
      publicationState == GrowthPassportPublicationState.published;

  GrowthPassportEntry toEntry() {
    return GrowthPassportEntry(
      id: id,
      childId: studentId,
      date: updatedAt,
      title: caption,
      quoteOrMilestone: caption,
      category: category,
      teacherName: authorUid,
      illustrationEmoji: _assetEmoji(assetRef),
      description: caption,
      linkedObservationId: sourceObservationId,
      isParentVisible: isParentVisible,
      isDraft: publicationState == GrowthPassportPublicationState.draft,
    );
  }
}

abstract interface class GrowthPassportDocumentStore {
  Future<Map<String, dynamic>?> readObservation(
    VerifiedDevelopmentIdentity identity,
    String studentId,
    String observationId,
  );

  Future<List<Map<String, dynamic>>> readPassports(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  );

  Future<Map<String, dynamic>?> readPassport(
    VerifiedDevelopmentIdentity identity,
    String passportId,
  );

  Future<Map<String, dynamic>> createPassport(
    VerifiedDevelopmentIdentity identity,
    GrowthPassportDraft draft,
  );

  Future<Map<String, dynamic>> updatePassport(
    VerifiedDevelopmentIdentity identity,
    String passportId,
    Map<String, dynamic> changes,
  );
}

class FirestoreGrowthPassportDocumentStore
    implements GrowthPassportDocumentStore {
  final FirebaseFirestore _firestore;

  FirestoreGrowthPassportDocumentStore({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<Map<String, dynamic>?> readObservation(
    VerifiedDevelopmentIdentity identity,
    String studentId,
    String observationId,
  ) async {
    final snapshot = await _firestore
        .collection('observations')
        .doc(observationId)
        .get();
    if (!snapshot.exists) return null;
    final data = snapshot.data()!;
    if (data['nurseryId'] != identity.nurseryId ||
        data['studentId'] != studentId) {
      return null;
    }
    if (identity.role == DevelopmentAccessRole.parent &&
        data['reviewStatus'] != 'published') {
      return null;
    }
    if (identity.role == DevelopmentAccessRole.teacher &&
        !identity.assignedClassroomIds.contains(data['classId'])) {
      return null;
    }
    return {'id': snapshot.id, ...data};
  }

  @override
  Future<List<Map<String, dynamic>>> readPassports(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  ) async {
    Query<Map<String, dynamic>> query = _firestore
        .collection('growth_passports')
        .where('nurseryId', isEqualTo: identity.nurseryId)
        .where('studentId', isEqualTo: studentId);
    if (identity.role == DevelopmentAccessRole.parent) {
      query = query.where('publicationState', isEqualTo: 'published');
    }
    final snapshot = await query.get();
    return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
  }

  @override
  Future<Map<String, dynamic>?> readPassport(
    VerifiedDevelopmentIdentity identity,
    String passportId,
  ) async {
    final snapshot = await _firestore
        .collection('growth_passports')
        .doc(passportId)
        .get();
    if (!snapshot.exists ||
        snapshot.data()!['nurseryId'] != identity.nurseryId) {
      return null;
    }
    if (identity.role == DevelopmentAccessRole.parent &&
        snapshot.data()!['publicationState'] != 'published') {
      return null;
    }
    return {'id': snapshot.id, ...snapshot.data()!};
  }

  @override
  Future<Map<String, dynamic>> createPassport(
    VerifiedDevelopmentIdentity identity,
    GrowthPassportDraft draft,
  ) async {
    final reference = await _firestore.collection('growth_passports').add({
      'nurseryId': identity.nurseryId,
      'studentId': draft.studentId,
      'sourceObservationId': draft.sourceObservationId,
      'category': draft.category.name,
      'caption': draft.caption,
      'assetRef': draft.assetRef,
      'publicationState': GrowthPassportPublicationState.draft.name,
      'authorUid': identity.uid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    final snapshot = await reference.get();
    return {'id': snapshot.id, ...?snapshot.data()};
  }

  @override
  Future<Map<String, dynamic>> updatePassport(
    VerifiedDevelopmentIdentity identity,
    String passportId,
    Map<String, dynamic> changes,
  ) async {
    final reference = _firestore.collection('growth_passports').doc(passportId);
    final existing = await reference.get();
    if (!existing.exists ||
        existing.data()!['nurseryId'] != identity.nurseryId) {
      throw StateError('Growth passport record was not found in this nursery.');
    }
    await reference.update({
      ...changes,
      'updatedAt': FieldValue.serverTimestamp(),
      'reviewedBy': identity.uid,
    });
    final snapshot = await reference.get();
    return {'id': snapshot.id, ...?snapshot.data()};
  }
}

class GrowthPassportRepository {
  static const sampleAssetPrefix = 'assets/development/';

  final DevelopmentIdentityProvider _identityProvider;
  final DevelopmentDocumentStore _studentStore;
  final GrowthPassportDocumentStore _passportStore;

  GrowthPassportRepository({
    required this._identityProvider,
    required this._studentStore,
    required this._passportStore,
  });

  factory GrowthPassportRepository.firebase({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) {
    final identityProvider = FirebaseDevelopmentIdentityProvider(auth: auth);
    final documentStore = FirestoreDevelopmentDocumentStore(
      firestore: firestore,
    );
    return GrowthPassportRepository(
      identityProvider: identityProvider,
      studentStore: documentStore,
      passportStore: FirestoreGrowthPassportDocumentStore(firestore: firestore),
    );
  }

  Future<List<GrowthPassportRecord>> read(String studentId) async {
    final identity = await _identityProvider.verifiedIdentity();
    await _requireAuthorizedStudent(identity, studentId);
    final records = await _passportStore.readPassports(identity, studentId);
    return records.map(_mapRecord).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  Future<GrowthPassportRecord> create(GrowthPassportDraft draft) async {
    final identity = await _identityProvider.verifiedIdentity();
    _validateDraft(draft);
    await _requireTeacherOrAdmin(identity);
    await _requireAuthorizedStudent(identity, draft.studentId);
    await _requireSourceObservation(identity, draft);
    final record = await _passportStore.createPassport(identity, draft);
    return _mapRecord(record);
  }

  Future<GrowthPassportRecord> edit(
    String passportId, {
    required String caption,
    required DevelopmentCategoryType category,
    required String assetRef,
  }) async {
    final identity = await _identityProvider.verifiedIdentity();
    await _requireTeacherOrAdmin(identity);
    _validateCaptionAndAsset(caption, assetRef);
    final existing = await _findTeacherRecord(identity, passportId);
    final changes = <String, dynamic>{
      'category': category.name,
      'caption': caption,
      'assetRef': assetRef,
    };
    // Edits on published milestones reset to draft so edits cannot bypass review
    if (existing.publicationState == GrowthPassportPublicationState.published) {
      changes['publicationState'] = GrowthPassportPublicationState.draft.name;
    }
    final record = await _passportStore.updatePassport(
      identity,
      passportId,
      changes,
    );
    if (record['sourceObservationId'] != existing.sourceObservationId ||
        record['studentId'] != existing.studentId) {
      throw StateError('Passport source links cannot be changed.');
    }
    return _mapRecord(record);
  }

  Future<GrowthPassportRecord> publish(String passportId) =>
      _setState(passportId, GrowthPassportPublicationState.published);

  Future<GrowthPassportRecord> retract(String passportId) =>
      _setState(passportId, GrowthPassportPublicationState.retracted);

  Future<GrowthPassportRecord> reopen(String passportId) =>
      _setState(passportId, GrowthPassportPublicationState.draft);

  Future<GrowthPassportRecord> _setState(
    String passportId,
    GrowthPassportPublicationState state,
  ) async {
    final identity = await _identityProvider.verifiedIdentity();
    await _requireTeacherOrAdmin(identity);
    await _findTeacherRecord(identity, passportId);
    final record = await _passportStore.updatePassport(identity, passportId, {
      'publicationState': state.name,
    });
    return _mapRecord(record);
  }

  Future<GrowthPassportRecord> _findTeacherRecord(
    VerifiedDevelopmentIdentity identity,
    String passportId,
  ) async {
    final record = await _passportStore.readPassport(identity, passportId);
    if (record == null) {
      throw StateError('Growth passport record was not found.');
    }
    await _requireAuthorizedStudent(identity, _string(record['studentId']));
    return _mapRecord(record);
  }

  Future<void> _requireAuthorizedStudent(
    VerifiedDevelopmentIdentity identity,
    String studentId,
  ) async {
    final students = await _studentStore.readAuthorizedStudents(identity);
    if (!students.any((student) => student['id'] == studentId)) {
      throw StateError('The signed-in user is not authorized for $studentId.');
    }
  }

  Future<void> _requireSourceObservation(
    VerifiedDevelopmentIdentity identity,
    GrowthPassportDraft draft,
  ) async {
    final source = await _passportStore.readObservation(
      identity,
      draft.studentId,
      draft.sourceObservationId,
    );
    if (source == null) {
      throw StateError(
        'The source observation was not found or is not accessible.',
      );
    }
  }

  Future<void> _requireTeacherOrAdmin(
    VerifiedDevelopmentIdentity identity,
  ) async {
    if (identity.role != DevelopmentAccessRole.teacher &&
        identity.role != DevelopmentAccessRole.admin) {
      throw StateError(
        'Only an authorized teacher or administrator may change a growth passport.',
      );
    }
  }

  static void _validateDraft(GrowthPassportDraft draft) {
    if (draft.studentId.trim().isEmpty ||
        draft.sourceObservationId.trim().isEmpty) {
      throw ArgumentError('Student and source observation are required.');
    }
    _validateCaptionAndAsset(draft.caption, draft.assetRef);
  }

  static void _validateCaptionAndAsset(String caption, String assetRef) {
    if (caption.trim().isEmpty) {
      throw ArgumentError.value(caption, 'caption', 'must not be empty');
    }
    if (!assetRef.startsWith(sampleAssetPrefix)) {
      throw ArgumentError.value(
        assetRef,
        'assetRef',
        'must reference an approved sample icon asset',
      );
    }
  }

  GrowthPassportRecord _mapRecord(Map<String, dynamic> data) {
    return GrowthPassportRecord(
      id: _string(data['id']),
      studentId: _string(data['studentId']),
      nurseryId: _string(data['nurseryId']),
      sourceObservationId: _string(data['sourceObservationId']),
      category: DevelopmentCategoryType.fromString(_string(data['category'])),
      caption: _string(data['caption']),
      assetRef: _string(data['assetRef']),
      publicationState: GrowthPassportPublicationState.values.firstWhere(
        (state) => state.name == data['publicationState'],
        orElse: () => GrowthPassportPublicationState.draft,
      ),
      authorUid: _string(data['authorUid']),
      createdAt: _timestamp(data['createdAt']),
      updatedAt: _timestamp(data['updatedAt']),
    );
  }
}

String _string(Object? value) => value is String ? value : '';

DateTime _timestamp(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) {
    return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
  }
  return DateTime.fromMillisecondsSinceEpoch(0);
}

String _assetEmoji(String assetRef) {
  if (assetRef.contains('star')) return '🌟';
  if (assetRef.contains('art')) return '🎨';
  if (assetRef.contains('book')) return '📚';
  return '🌱';
}
