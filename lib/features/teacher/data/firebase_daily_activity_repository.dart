import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../../../data/models/classroom_activity_model.dart';

enum DailyActivityPublication { draft, published, retracted }

typedef DailyActivityVersion = ({
  ClassroomActivityRecord record,
  int revision,
  DailyActivityPublication publication,
});

typedef DailyActivityDocument = ({String id, Map<String, dynamic> data});

abstract interface class DailyActivityGateway {
  String newId();

  Future<List<DailyActivityDocument>> loadClassroom(String classId);

  Future<void> mutate(Map<String, Object> command);
}

abstract interface class DailyActivityLookup {
  Future<DailyActivityDocument> loadOne(String id);
}

abstract interface class DailyActivityWatchSource {
  Stream<List<DailyActivityDocument>> watchClassroom(String classId);
}

const _nurseryOffset = Duration(hours: 5, minutes: 30);

DateTime dailyActivityInstant(DateTime day, int hour, int minute) =>
    DateTime.utc(
      day.year,
      day.month,
      day.day,
      hour,
      minute,
    ).subtract(_nurseryOffset);

DateTime dailyActivityWallTime(DateTime instant) =>
    instant.toUtc().add(_nurseryOffset);

class FirebaseDailyActivityRepository {
  const FirebaseDailyActivityRepository(this._gateway);

  final DailyActivityGateway _gateway;

  String newId() => _gateway.newId();

  Stream<List<DailyActivityVersion>>? watchClassroom(
    String classId, {
    required String classroomName,
    required Map<String, String> studentNames,
  }) {
    final gateway = _gateway;
    if (gateway is! DailyActivityWatchSource) return null;
    return (gateway as DailyActivityWatchSource).watchClassroom(classId).map(
      (rows) => rows.map((row) => _decode(row, classId, classroomName, studentNames)).toList(),
    );
  }

  Future<List<DailyActivityVersion>> loadClassroom(
    String classId, {
    required String classroomName,
    required Map<String, String> studentNames,
  }) async {
    final rows = await _gateway.loadClassroom(classId);
    return rows
        .map((row) => _decode(row, classId, classroomName, studentNames))
        .toList();
  }

  Future<DailyActivityVersion> loadOne(
    String id, {
    required String classId,
    required String classroomName,
    required Map<String, String> studentNames,
  }) async {
    final lookup = _gateway;
    if (lookup is! DailyActivityLookup) {
      throw UnsupportedError('Daily activity lookup is unavailable.');
    }
    final row = await (lookup as DailyActivityLookup).loadOne(id);
    if (row.data['classId'] != classId) {
      throw StateError('The daily activity belongs to another classroom.');
    }
    return _decode(row, classId, classroomName, studentNames);
  }

  DailyActivityVersion _decode(
    DailyActivityDocument row,
    String classId,
    String classroomName,
    Map<String, String> studentNames,
  ) {
    final time = DateFormat('hh:mm a', 'en_US');
    final data = row.data;
    final publication = DailyActivityPublication.values.byName(
      data['publicationStatus'] as String,
    );
    final start = dailyActivityWallTime(
      (data['startsAt'] as Timestamp).toDate(),
    );
    final end = dailyActivityWallTime((data['endsAt'] as Timestamp).toDate());
    final entries = (data['participations'] as List)
        .cast<Map<String, dynamic>>();
    return (
      revision: data['revision'] as int,
      publication: publication,
      record: ClassroomActivityRecord(
        id: row.id,
        classroomId: classId,
        classroomName: classroomName,
        title: data['title'] as String,
        date: DateTime(start.year, start.month, start.day),
        startTime: time.format(start),
        endTime: time.format(end),
        category: data['category'] as String,
        description: data['description'] as String,
        learningObjectives: List<String>.from(
          data['learningObjectives'] as List,
        ),
        materialsUsed: data['materialsUsed'] as String,
        teacherNotes: data['teacherNotes'] as String,
        studentParticipations: {
          for (final entry in entries)
            entry['studentId'] as String: StudentParticipationEntry(
              studentId: entry['studentId'] as String,
              studentName:
                  studentNames[entry['studentId']] ??
                  entry['studentId'] as String,
              status: StudentParticipationStatus.values.byName(
                entry['status'] as String,
              ),
              notes: entry['notes'] as String,
            ),
        },
        isPublished: publication == DailyActivityPublication.published,
        createdAt: (data['createdAt'] as Timestamp).toDate(),
        updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      ),
    );
  }

  Future<void> save(
    ClassroomActivityRecord record, {
    required DateTime startsAt,
    required DateTime endsAt,
    required int revision,
    required bool publish,
  }) {
    return _gateway.mutate({
      'action': publish ? 'publish' : 'saveDraft',
      'id': record.id,
      'classId': record.classroomId,
      'revision': revision,
      'record': {
        'title': record.title,
        'description': record.description,
        'category': record.category,
        'startsAt': startsAt.millisecondsSinceEpoch,
        'endsAt': endsAt.millisecondsSinceEpoch,
        'learningObjectives': record.learningObjectives,
        'materialsUsed': record.materialsUsed ?? '',
        'teacherNotes': record.teacherNotes ?? '',
        'participations': [
          for (final entry in record.studentParticipations.values)
            {
              'studentId': entry.studentId,
              'status': entry.status.name,
              'notes': entry.notes ?? '',
            },
        ],
      },
    });
  }

  Future<void> retract(DailyActivityVersion activity) => _gateway.mutate({
    'action': 'retract',
    'id': activity.record.id,
    'classId': activity.record.classroomId,
    'revision': activity.revision,
  });
}
