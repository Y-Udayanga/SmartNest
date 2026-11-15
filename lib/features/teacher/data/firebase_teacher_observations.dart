import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../data/models/child_model.dart';
import '../../../data/models/child_observation_model.dart';
import 'firebase_teacher_repository.dart';

const observationCategories = [
  'Communication & Language',
  'Creative Expression',
  'Social Interaction',
  'Emotional Expression',
  'Fine Motor Activities',
  'Gross Motor Activities',
  'Early Mathematics',
  'Problem-Solving',
  'Independence',
];

typedef TeacherObservation = ({ChildObservationModel model, int revision});

abstract interface class TeacherObservations {
  Stream<List<TeacherObservation>> watch();
  String newId();
  Future<String> readNotes(String id, int revision);
  Future<void> saveDraft(ChildObservationModel observation, int revision);
  Future<void> publish(TeacherObservation observation);
}

TeacherObservation decodeTeacherObservation(
  String id,
  Map<String, dynamic> data,
  ChildModel? student,
) {
  final categories = List<String>.from(data['categories'] as List);
  final published = data['reviewStatus'] == 'published';
  return (
    revision: data['revision'] as int,
    model: ChildObservationModel(
      id: id,
      studentId: data['studentId'] as String,
      studentName: student?.name ?? 'Former student',
      studentAvatar: student?.avatarEmoji ?? '',
      date: (data['date'] as Timestamp).toDate(),
      domain: categories.first,
      categories: categories,
      title: data['title'] as String,
      description: data['parentSummary'] as String,
      observationNotes: '',
      aiSuggestedSummary: '',
      learningMilestone: '',
      teacherRecommendation: '',
      indicator: LearningObservationIndicator.values.byName(
        data['indicator'] as String,
      ),
      isDraft: !published,
      isParentVisible: published,
    ),
  );
}

class FirebaseTeacherObservations implements TeacherObservations {
  FirebaseTeacherObservations(
    this._firestore,
    this._identity,
    this._classroomId,
    List<ChildModel> students,
  ) : _students = {for (final student in students) student.id: student};

  final FirebaseFirestore _firestore;
  final TeacherIdentity _identity;
  final String _classroomId;
  final Map<String, ChildModel> _students;

  CollectionReference<Map<String, dynamic>> get _records =>
      _firestore.collection('observations');

  @override
  String newId() => _records.doc().id;

  @override
  Stream<List<TeacherObservation>> watch() => _records
      .where('nurseryId', isEqualTo: _identity.nurseryId)
      .where('classId', isEqualTo: _classroomId)
      .where('teacherUid', isEqualTo: _identity.uid)
      .snapshots(includeMetadataChanges: true)
      .where(
        (snapshot) =>
            !snapshot.metadata.isFromCache &&
            !snapshot.metadata.hasPendingWrites,
      )
      .map((snapshot) {
        final records = snapshot.docs.map((doc) {
          final data = doc.data();
          return decodeTeacherObservation(
            doc.id,
            data,
            _students[data['studentId']],
          );
        }).toList();
        records.sort((a, b) => b.model.date.compareTo(a.model.date));
        return records;
      });

  @override
  Future<String> readNotes(String id, int revision) =>
      _firestore.runTransaction((transaction) async {
        final record = _records.doc(id);
        final current = await transaction.get(record);
        _requireRevision(current.data(), revision);
        final notes = await transaction.get(
          record.collection('staff').doc('notes'),
        );
        return notes.data()?['notes'] as String? ?? '';
      });

  void _requireRevision(Map<String, dynamic>? current, int revision) {
    if (current?['revision'] != revision) {
      throw StateError('The observation changed. Reopen it and try again.');
    }
  }

  @override
  Future<void> saveDraft(ChildObservationModel observation, int revision) =>
      _firestore.runTransaction((transaction) async {
        final record = _records.doc(observation.id);
        // A first save uses a new Firestore ID. Updates require a matching revision.
        if (revision > 0) {
          _requireRevision((await transaction.get(record)).data(), revision);
        }
        final fields = <String, dynamic>{
          'title': observation.title.trim(),
          'categories': observation.effectiveCategories,
          'indicator': observation.indicator.name,
          'date': Timestamp.fromDate(observation.date),
          'parentSummary': observation.description.trim(),
          'reviewStatus': 'draft',
          'reviewedAt': null,
          'revision': revision + 1,
          'updatedAt': FieldValue.serverTimestamp(),
        };
        if (revision == 0) {
          transaction.set(record, {
            ...fields,
            'studentId': observation.studentId,
            'nurseryId': _identity.nurseryId,
            'classId': _classroomId,
            'classroomId': _classroomId,
            'teacherUid': _identity.uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
        } else {
          transaction.update(record, fields);
        }
        transaction.set(record.collection('staff').doc('notes'), {
          'notes': observation.observationNotes.trim(),
          'revision': revision + 1,
        });
      });

  @override
  Future<void> publish(TeacherObservation observation) =>
      _firestore.runTransaction((transaction) async {
        final record = _records.doc(observation.model.id);
        _requireRevision(
          (await transaction.get(record)).data(),
          observation.revision,
        );
        transaction.update(record, {
          'reviewStatus': 'published',
          'reviewedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'revision': observation.revision + 1,
        });
      });
}
