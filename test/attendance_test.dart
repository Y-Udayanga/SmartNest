import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:smartnest/data/mock/mock_parent_data.dart';
import 'package:smartnest/data/models/attendance_model.dart';
import 'package:smartnest/features/parent/presentation/screens/child_attendance_history_screen.dart';

void main() {
  group('Child Attendance Logic Tests', () {
    test('Calculates current month attendance statistics accurately for Amaya', () {
      final repo = MockParentRepository.instance;
      final now = DateTime.now();
      final stats = repo.getMonthlyStats(now, 'child_1');

      expect(stats.daysPresent, 18);
      expect(stats.daysAbsent, 2);
      expect(stats.lateArrivals, 1);
      expect(stats.totalScheduledDays, 21);
      // (18 + 1) / 21 * 100 = 90.47% -> rounds to 90%
      expect(stats.attendancePercentage.toStringAsFixed(0), '90');
      expect(stats.encouragementMessage, contains('Amaya'));
      expect(stats.encouragementMessage, contains('90%'));
    });

    test('Provides multi-month records with date queries', () {
      final repo = MockParentRepository.instance;
      final now = DateTime.now();
      final currentMonthRecords = repo.getAttendanceForMonth(now, 'child_1');
      expect(currentMonthRecords.length, 21);

      final prevMonth = DateTime(now.year, now.month - 1, 1);
      final prevMonthRecords = repo.getAttendanceForMonth(prevMonth, 'child_1');
      expect(prevMonthRecords.length, 20);

      // Verify that late arrival has notes
      final lateRecord = currentMonthRecords.firstWhere(
        (r) => r.status == AttendanceStatus.lateArrival,
      );
      expect(lateRecord.checkInTime, isNotNull);
      expect(lateRecord.remarks, contains('Late arrival'));
    });
  });

  group('Child Attendance History Screen Widget Tests', () {
    testWidgets('Renders all attendance screen sections and UI elements', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ChildAttendanceHistoryScreen(showAppBarBackButton: true),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      // 1. Header elements
      expect(find.text('Attendance History'), findsOneWidget);
      expect(find.text('Every school day counts! 📅'), findsOneWidget);
      expect(find.textContaining('Amaya'), findsWidgets);

      // 2. Attendance Overview 4 summary cards
      expect(find.text('Days Present'), findsOneWidget);
      expect(find.text('Days Absent'), findsOneWidget);
      expect(find.text('Late Arrivals'), findsOneWidget);
      expect(find.text('Attendance Rate'), findsOneWidget);

      // 3. Interactive Monthly Calendar
      final currentMonthHeading = DateFormat('MMMM yyyy').format(DateTime.now());
      expect(find.text(currentMonthHeading), findsWidgets);
      expect(find.text('Mon'), findsOneWidget);
      expect(find.text('Fri'), findsOneWidget);
      expect(find.text('Sat'), findsOneWidget);
      expect(find.text('Sun'), findsOneWidget);

      // 4. Calendar legend
      expect(find.text('Present'), findsWidgets);
      expect(find.text('Late'), findsWidgets);
      expect(find.text('Absent'), findsWidgets);
      expect(find.text('No School / Weekend'), findsOneWidget);

      // 5. Date Attendance Details
      expect(find.text('Date Attendance Details'), findsOneWidget);

      // 6. Attendance Insights
      expect(find.text('Attendance Insights'), findsOneWidget);
      expect(find.text('Monthly Attendance Progress'), findsOneWidget);

      // 7. Filter chips and history list
      expect(find.text('Monthly Records List'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
    });

    testWidgets('Filters work dynamically when selecting filter chips', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 3200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: ChildAttendanceHistoryScreen(showAppBarBackButton: true),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      final absentFilter = find.byKey(const ValueKey('filter_chip_Absent'));
      await tester.tap(absentFilter);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // List should show only 2 logs for Absent
      expect(find.text('2 logs'), findsOneWidget);
    });

    testWidgets('Month navigation controls update month heading', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ChildAttendanceHistoryScreen(showAppBarBackButton: true),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      // Tap previous month
      final prevBtn = find.byTooltip('Previous Month');
      await tester.tap(prevBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final now = DateTime.now();
      final prevMonthDate = DateTime(now.year, now.month - 1, 1);
      final prevMonthExpected = DateFormat('MMMM yyyy').format(prevMonthDate);
      expect(find.text(prevMonthExpected), findsWidgets);
    });
  });
}
