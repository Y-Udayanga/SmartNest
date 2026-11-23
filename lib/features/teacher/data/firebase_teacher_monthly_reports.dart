import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import '../../../data/models/teacher_monthly_report_model.dart';
import 'firebase_daily_activity_repository.dart';
import 'firebase_teacher_repository.dart';

class TeacherReportMonth {
  TeacherReportMonth(this.year, this.month) {
    if (year < 1970 || year > 9998 || month < 1 || month > 12) {
      throw ArgumentError('Invalid reporting month.');
    }
  }

  final int year;
  final int month;
  DateTime get start => DateTime.utc(year, month);
  DateTime get end => DateTime.utc(year, month + 1);
  DateTime get nurseryStart => dailyActivityInstant(start, 0, 0);
  DateTime get nurseryEnd => dailyActivityInstant(end, 0, 0);
  String get key => DateFormat('yyyyMM', 'en_US').format(start);
}

typedef ReportMark = ({DateTime day, String status});
typedef ReportObservation = ({
  String studentId,
  String status,
  List<String> categories,
});

abstract interface class TeacherMonthlyReports {
  Future<TeacherMonthlyReportModel> load(TeacherReportMonth month);
  Future<void> saveReflection(
    TeacherReportMonth month,
    MonthlyTeacherReflection reflection,
  );
}

abstract interface class TeacherMonthlyReportsWatchSource {
  Stream<TeacherMonthlyReportModel> watch(TeacherReportMonth month);
}

const emptyTeacherReflection = MonthlyTeacherReflection(
  whatWentWell: '',
  challengesEncountered: '',
  learningHighlights: '',
  prioritiesNextMonth: '',
  teacherNotes: '',
);

ReportAttendanceAnalytics summarizeReportAttendance(
  TeacherReportMonth month,
  Iterable<ReportMark> records,
) {
  final counts = <String, int>{};
  final days = <int>{};
  final weeks = <int, ({int attended, int marked})>{};
  final start = month.start;
  final end = month.end;
  for (final record in records) {
    final day = record.day.toUtc();
    if (day.isBefore(start) || !day.isBefore(end)) continue;
    if (!const {
      'present',
      'late',
      'absent',
      'unmarked',
      'excused',
    }.contains(record.status)) {
      continue;
    }
    days.add(day.day);
    counts.update(record.status, (value) => value + 1, ifAbsent: () => 1);
    final week = ((day.day - 1) ~/ 7) + 1;
    final previous = weeks[week] ?? (attended: 0, marked: 0);
    final attended = record.status == 'present' || record.status == 'late';
    weeks[week] = (
      attended: previous.attended + (attended ? 1 : 0),
      marked: previous.marked + (attended || record.status == 'absent' ? 1 : 0),
    );
  }
  final present = counts['present'] ?? 0;
  final late = counts['late'] ?? 0;
  final absent = counts['absent'] ?? 0;
  final sortedWeeks =
      weeks.keys.where((week) => weeks[week]!.marked > 0).toList()..sort();
  return ReportAttendanceAnalytics(
    scheduledDays: days.length,
    totalRecords: counts.values.fold(0, (total, value) => total + value),
    presentCount: present,
    lateCount: late,
    absentCount: absent,
    unmarkedCount: counts['unmarked'] ?? 0,
    attendanceRate: _rate(present + late, present + late + absent),
    weeklyTrends: [
      for (final week in sortedWeeks)
        {
          'week': 'Week $week',
          'rate': _rate(weeks[week]!.attended, weeks[week]!.marked),
        },
    ],
  );
}

double _rate(int numerator, int denominator) =>
    denominator == 0 ? 0 : (1000 * numerator / denominator).round() / 10;

MonthlyLessonPlanStats summarizeReportLessons(Iterable<String> statuses) {
  final counts = <String, int>{};
  for (final status in statuses) {
    counts.update(status, (value) => value + 1, ifAbsent: () => 1);
  }
  final completed = counts['completed'] ?? 0;
  final planned = counts['planned'] ?? 0;
  return MonthlyLessonPlanStats(
    totalPlans: counts.values.fold(0, (total, value) => total + value),
    completedCount: completed,
    plannedCount: planned,
    draftCount: counts['draft'] ?? 0,
    cancelledCount: counts['cancelled'] ?? 0,
    completionRate: _rate(completed, completed + planned),
  );
}

MonthlyObservationStats summarizeReportObservations(
  Iterable<ReportObservation> records,
  int rosterSize,
) {
  final students = <String>{};
  final categories = <String, int>{};
  var total = 0;
  var published = 0;
  for (final record in records) {
    total++;
    if (record.status == 'published') published++;
    students.add(record.studentId);
    for (final category in record.categories.toSet()) {
      categories.update(category, (value) => value + 1, ifAbsent: () => 1);
    }
  }
  return MonthlyObservationStats(
    totalObservations: total,
    studentsObservedCount: students.length,
    totalClassStudents: rosterSize,
    parentVisibleCount: published,
    privateTeacherCount: total - published,
    categoryBreakdown: categories,
  );
}

class FirebaseTeacherMonthlyReports
    implements TeacherMonthlyReports, TeacherMonthlyReportsWatchSource {
  const FirebaseTeacherMonthlyReports(
    this._auth,
    this._db,
    this._identity,
    this._classId,
    this._className,
    this._rosterSize,
  );

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final TeacherIdentity _identity;
  final String _classId;
  final String _className;
  final int _rosterSize;

  String _reportId(TeacherReportMonth month) =>
      '${_identity.uid}_${_classId}_${month.key}';

  void _checkSession() {
    if (_auth.currentUser?.uid != _identity.uid ||
        _identity.nurseryId == null ||
        _identity.role != 'teacher') {
      throw FirebaseException(
        plugin: 'teacher_reports',
        code: 'permission-denied',
      );
    }
  }

  Query<Map<String, dynamic>> _scope(
    String collection, {
    String classField = 'classId',
  }) => _db
      .collection(collection)
      .where('nurseryId', isEqualTo: _identity.nurseryId)
      .where(classField, isEqualTo: _classId);

  Query<Map<String, dynamic>> _own(String collection) =>
      _scope(collection).where('teacherUid', isEqualTo: _identity.uid);

  Query<Map<String, dynamic>> _range(
    Query<Map<String, dynamic>> query,
    String field,
    DateTime start,
    DateTime end,
  ) => query
      .where(field, isGreaterThanOrEqualTo: Timestamp.fromDate(start))
      .where(field, isLessThan: Timestamp.fromDate(end));

  List<Query<Map<String, dynamic>>> _queries(TeacherReportMonth month) => [
      _range(
        _scope('attendance', classField: 'classroomId'),
        'date',
        month.start,
        month.end,
      ),
      _range(
        _own('lesson_plans'),
        'startsAt',
        month.nurseryStart,
        month.nurseryEnd,
      ),
      _range(
        _own('observations'),
        'date',
        month.nurseryStart,
        month.nurseryEnd,
      ),
      _own('teacher_reports')
          .where('month', isEqualTo: month.key)
          .limit(1),
    ];

  @override
  Future<TeacherMonthlyReportModel> load(TeacherReportMonth month) async {
    _checkSession();
    const server = GetOptions(source: Source.server);
    final snapshots = await Future.wait(_queries(month).map((query) => query.get(server)));
    return _compose(month, snapshots);
  }

  @override
  Stream<TeacherMonthlyReportModel> watch(TeacherReportMonth month) {
    final queries = _queries(month);
    final latest = List<QuerySnapshot<Map<String, dynamic>>?>.filled(queries.length, null);
    final subscriptions = <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];
    late final StreamController<TeacherMonthlyReportModel> controller;
    controller = StreamController(
      onListen: () {
        try {
          _checkSession();
          for (final (index, query) in queries.indexed) {
            subscriptions.add(query.snapshots(includeMetadataChanges: true).listen((snapshot) {
              if (snapshot.metadata.isFromCache || snapshot.metadata.hasPendingWrites) return;
              latest[index] = snapshot;
              if (latest.any((entry) => entry == null)) return;
              try {
                controller.add(_compose(month, latest.cast<QuerySnapshot<Map<String, dynamic>>>()));
              } catch (error, stack) {
                controller.addError(error, stack);
              }
            }, onError: (Object error, StackTrace stack) {
              latest[index] = null;
              controller.addError(error, stack);
            }));
          }
        } catch (error, stack) {
          controller.addError(error, stack);
        }
      },
      onCancel: () => Future.wait(subscriptions.map((subscription) => subscription.cancel())),
    );
    return controller.stream;
  }

  TeacherMonthlyReportModel _compose(
    TeacherReportMonth month, List<QuerySnapshot<Map<String, dynamic>>> snapshots,
  ) {
    _checkSession();
    Iterable<Map<String, dynamic>> committedRows(int index) => snapshots[index]
        .docs
        .where((doc) => !doc.metadata.hasPendingWrites)
        .map((doc) => doc.data());
    final attendance = summarizeReportAttendance(month, [
      for (final data in committedRows(0))
        (
          day: (data['date'] as Timestamp).toDate(),
          status: data['status'] as String,
        ),
    ]);
    final lessons = summarizeReportLessons(
      committedRows(1).map((data) => data['status'] as String),
    );
    final observations = summarizeReportObservations([
      for (final data in committedRows(2))
        (
          studentId: data['studentId'] as String,
          status: data['reviewStatus'] as String,
          categories: List<String>.from(data['categories'] as List),
        ),
    ], _rosterSize);
    final reflection = committedRows(3).firstOrNull;
    return TeacherMonthlyReportModel(
      id: _reportId(month),
      monthName: DateFormat('MMMM yyyy', 'en_US').format(month.start),
      month: month.month,
      year: month.year,
      classroomName: _className,
      classroomId: _classId,
      teacherName: _auth.currentUser?.displayName ?? 'Classroom Teacher',
      totalScheduledDays: attendance.scheduledDays,
      averageAttendanceRate: attendance.attendanceRate,
      totalActivitiesLogged: 0,
      totalObservationsCompleted: observations.totalObservations,
      curriculumMilestonesMet: 0,
      topDomainFocus: '',
      teacherSummaryNotes: '',
      aiClassroomTrendSummary: '',
      attendanceStats: attendance,
      lessonPlanStats: lessons,
      observationStats: observations,
      activitiesStats: const MonthlyActivitiesStats(
        totalScheduled: 0,
        completedCount: 0,
        cancelledCount: 0,
        ongoingCount: 0,
        dailyRecordsLogged: 0,
      ),
      aiInsight: const SmartNestAiMonthlyInsight(
        trendSummary: '',
        suggestedImprovement: '',
        relatedCategory: '',
        recommendedActivity: '',
      ),
      reflection: reflection == null
          ? emptyTeacherReflection
          : _decodeReflection(reflection),
    );
  }

  MonthlyTeacherReflection _decodeReflection(Map<String, dynamic> data) {
    final fields = data['reflection'] as Map<String, dynamic>;
    return MonthlyTeacherReflection(
      whatWentWell: fields['whatWentWell'] as String,
      challengesEncountered: fields['challengesEncountered'] as String,
      learningHighlights: fields['learningHighlights'] as String,
      prioritiesNextMonth: fields['prioritiesNextMonth'] as String,
      teacherNotes: fields['teacherNotes'] as String,
      lastUpdated: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  @override
  Future<void> saveReflection(
    TeacherReportMonth month,
    MonthlyTeacherReflection reflection,
  ) async {
    _checkSession();
    await _db.collection('teacher_reports').doc(_reportId(month)).set({
      'nurseryId': _identity.nurseryId,
      'classId': _classId,
      'teacherUid': _identity.uid,
      'month': month.key,
      'reflection': {
        'whatWentWell': reflection.whatWentWell,
        'challengesEncountered': reflection.challengesEncountered,
        'learningHighlights': reflection.learningHighlights,
        'prioritiesNextMonth': reflection.prioritiesNextMonth,
        'teacherNotes': reflection.teacherNotes,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    });
    _checkSession();
  }
}
