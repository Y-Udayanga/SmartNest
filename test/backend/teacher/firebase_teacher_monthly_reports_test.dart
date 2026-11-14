import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/teacher_monthly_report_model.dart';
import 'package:smartnest/features/teacher/data/firebase_teacher_monthly_reports.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_reports_screen.dart';

void main() {
  test('month bounds handle leap days, year rollover and nursery time', () {
    final february = TeacherReportMonth(2024, 2);
    expect(february.start, DateTime.utc(2024, 2, 1));
    expect(february.end, DateTime.utc(2024, 3, 1));
    expect(february.nurseryStart, DateTime.utc(2024, 1, 31, 18, 30));
    expect(february.nurseryEnd, DateTime.utc(2024, 2, 29, 18, 30));
    expect(TeacherReportMonth(2025, 12).end, DateTime.utc(2026));
    expect(TeacherReportMonth(2025, 12).key, '202512');
    expect(() => TeacherReportMonth(2025, 13), throwsArgumentError);
  });

  test(
    'attendance distinguishes late, absent, excused, and explicit unmarked',
    () {
      final month = TeacherReportMonth(2024, 2);
      final stats = summarizeReportAttendance(month, [
        (day: DateTime.utc(2024, 1, 31), status: 'absent'),
        (day: month.start, status: 'present'),
        (day: month.start, status: 'late'),
        (day: DateTime.utc(2024, 2, 29), status: 'absent'),
        (day: DateTime.utc(2024, 2, 29), status: 'unmarked'),
        (day: DateTime.utc(2024, 2, 29), status: 'excused'),
        (day: month.end, status: 'present'),
      ]);
      expect(stats.scheduledDays, 2);
      expect(stats.totalRecords, 5);
      expect(stats.presentCount, 1);
      expect(stats.lateCount, 1);
      expect(stats.absentCount, 1);
      expect(stats.unmarkedCount, 1);
      expect(stats.attendanceRate, 66.7);
      expect(stats.weeklyTrends, [
        {'week': 'Week 1', 'rate': 100.0},
        {'week': 'Week 5', 'rate': 0.0},
      ]);
    },
  );

  test('an empty month produces no synthetic days, plans or observations', () {
    final marks = summarizeReportAttendance(TeacherReportMonth(2025, 3), []);
    expect(marks.scheduledDays, 0);
    expect(marks.totalRecords, 0);
    expect(marks.unmarkedCount, 0);
    expect(marks.weeklyTrends, isEmpty);
    expect(summarizeReportLessons([]).completionRate, 0);
    expect(summarizeReportObservations([], 12).studentsObservedCount, 0);
  });

  test(
    'lessons and observations preserve independent status and category totals',
    () {
      final plans = summarizeReportLessons([
        'completed',
        'planned',
        'draft',
        'cancelled',
      ]);
      expect(plans.totalPlans, 4);
      expect(plans.completionRate, 50.0);
      expect(plans.draftCount, 1);
      expect(plans.cancelledCount, 1);
      final notes = summarizeReportObservations([
        (studentId: 'a', status: 'draft', categories: ['Language', 'Language']),
        (studentId: 'a', status: 'published', categories: ['Language', 'Art']),
        (studentId: 'b', status: 'draft', categories: ['Art']),
      ], 1);
      expect(notes.totalObservations, 3);
      expect(notes.studentsObservedCount, 2);
      expect(notes.totalClassStudents, 1);
      expect(notes.parentVisibleCount, 1);
      expect(notes.privateTeacherCount, 2);
      expect(notes.categoryBreakdown, {'Language': 2, 'Art': 2});
    },
  );

  testWidgets(
    'live month navigation and reflection save use the selected month',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _Reports();
      await tester.pumpWidget(
        MaterialApp(home: TeacherReportsScreen(liveReports: repository)),
      );
      await tester.pumpAndSettle();
      final first = repository.loaded.single;
      await tester.tap(find.byTooltip('Previous Month'));
      await tester.pumpAndSettle();
      final selected = repository.loaded.last;
      expect(selected.start, DateTime.utc(first.year, first.month - 1));
      expect(find.text('Register Days'), findsOneWidget);
      expect(find.text('Excused: 0'), findsOneWidget);
      final edit = find.byTooltip('Edit Reflection');
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        'Group reading went well.',
      );
      await tester.tap(find.text('Save Reflection'));
      await tester.pumpAndSettle();
      expect(repository.savedMonth, selected.key);
      expect(repository.reflection.whatWentWell, 'Group reading went well.');
      expect(repository.loaded.last.key, selected.key);
    },
  );
}

class _Reports implements TeacherMonthlyReports {
  final loaded = <TeacherReportMonth>[];
  MonthlyTeacherReflection reflection = emptyTeacherReflection;
  String? savedMonth;

  @override
  Future<TeacherMonthlyReportModel> load(TeacherReportMonth month) async {
    loaded.add(month);
    return TeacherMonthlyReportModel(
      id: month.key,
      monthName: month.key,
      year: month.year,
      month: month.month,
      classroomName: 'Fixture Room',
      teacherName: 'Fixture Teacher',
      totalScheduledDays: 0,
      averageAttendanceRate: 0,
      totalActivitiesLogged: 0,
      totalObservationsCompleted: 0,
      curriculumMilestonesMet: 0,
      topDomainFocus: '',
      teacherSummaryNotes: '',
      aiClassroomTrendSummary: '',
      attendanceStats: summarizeReportAttendance(month, []),
      lessonPlanStats: summarizeReportLessons([]),
      observationStats: summarizeReportObservations([], 0),
      reflection: reflection,
    );
  }

  @override
  Future<void> saveReflection(
    TeacherReportMonth month,
    MonthlyTeacherReflection reflection,
  ) async {
    savedMonth = month.key;
    this.reflection = reflection;
  }
}
