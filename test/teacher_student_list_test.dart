import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/mock/mock_teacher_data.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_student_detail_screen.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_student_list_screen.dart';

void main() {
  setUp(() {
    // Reset repository state to primary classroom 'class_1'
    MockTeacherRepository.instance.selectClassroom('class_1');
  });

  group('Classroom / Student List Screen Widget Tests', () {
    testWidgets('Renders header, illustration, assigned classrooms and overview cards', (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1000));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherStudentListScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // 1. Screen Header
      expect(find.text('My Classroom'), findsOneWidget);
      expect(find.text('Little Explorers'), findsAtLeastNWidgets(1));
      expect(find.text('24 Students Enrolled'), findsOneWidget);

      // 2. Classroom Selector shows assigned classes
      expect(find.text('Little Explorers'), findsAtLeastNWidgets(1));
      expect(find.text('Tiny Sprouts'), findsOneWidget);

      // 3. Student Overview Cards
      expect(find.text("TODAY'S ATTENDANCE OVERVIEW"), findsOneWidget);
      expect(find.text('Total'), findsOneWidget);
      expect(find.text('Present'), findsAtLeastNWidgets(1));
      expect(find.text('Absent'), findsAtLeastNWidgets(1));
      expect(find.text('Unmarked'), findsOneWidget);

      // Values for Little Explorers
      expect(find.text('24'), findsAtLeastNWidgets(1)); // Total
      expect(find.text('21'), findsOneWidget); // Present
      expect(find.text('2'), findsOneWidget); // Absent
      expect(find.text('0'), findsOneWidget); // Unmarked
    });

    testWidgets('Switches assigned classroom and dynamically updates students and metrics', (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1000));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherStudentListScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Initial classroom is Little Explorers
      expect(find.text('Amaya Perera'), findsOneWidget);

      // Switch to Tiny Sprouts via selector
      final tinySproutsTab = find.text('Tiny Sprouts');
      expect(tinySproutsTab, findsOneWidget);
      await tester.tap(tinySproutsTab, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));

      // Verifies repo updated
      final repo = MockTeacherRepository.instance;
      expect(repo.currentClassroom.name, 'Tiny Sprouts');
      expect(repo.totalStudentsCount, 7);

      // Overview cards update to Tiny Sprouts (4 Present, 1 Absent, 1 Late, 1 Unmarked)
      expect(find.text('7 Students Enrolled'), findsOneWidget);
      expect(find.text('4'), findsOneWidget); // Present
      expect(find.text('1'), findsAtLeastNWidgets(2)); // Absent & Unmarked

      // Tiny Sprouts student appears
      expect(find.text('Maya De Mel'), findsOneWidget);
      expect(find.text('Amaya Perera'), findsNothing);
    });

    testWidgets('Searches students in real-time by name and displays empty state on miss', (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1000));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherStudentListScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Enter search for "Amaya"
      final searchField = find.byType(TextField);
      expect(searchField, findsOneWidget);

      await tester.enterText(searchField, 'Amaya');
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Amaya Perera'), findsOneWidget);
      expect(find.text('Liam Fernando'), findsNothing);

      // Enter non-matching query
      await tester.enterText(searchField, 'UnknownChildXYZ');
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('No Students Found'), findsOneWidget);
      expect(find.text('Reset Search & Filters'), findsOneWidget);

      // Tap Reset button
      await tester.tap(find.text('Reset Search & Filters'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Amaya Perera'), findsOneWidget);
      expect(find.text('Liam Fernando'), findsOneWidget);
    });

    testWidgets('Searches students by student display ID', (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1000));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherStudentListScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'SN-001');
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Amaya Perera'), findsOneWidget);
      expect(find.text('SN-001'), findsAtLeastNWidgets(1));
      expect(find.text('Liam Fernando'), findsNothing);
    });

    testWidgets('Filters students by attendance status chip', (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1000));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherStudentListScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Tap "Absent" filter chip
      final absentChip = find.widgetWithText(FilterChip, 'Absent');
      expect(absentChip, findsOneWidget);

      await tester.tap(absentChip, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));

      // In Little Explorers, Liam Fernando is absent
      expect(find.text('Liam Fernando'), findsOneWidget);
      // Amaya is present, so should not appear under Absent
      expect(find.text('Amaya Perera'), findsNothing);
    });

    testWidgets('Navigates to Student Detail Screen on card tap and shows student profile', (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1000));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherStudentListScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Find first "View Details" button
      final viewDetailsButton = find.widgetWithText(ElevatedButton, 'View Details').first;
      expect(viewDetailsButton, findsOneWidget);

      await tester.tap(viewDetailsButton, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify we are on Student Detail Screen
      expect(find.byType(TeacherStudentDetailScreen), findsOneWidget);
      expect(find.text('Amaya Perera'), findsAtLeastNWidgets(1));
      expect(find.text('ID: SN-001'), findsAtLeastNWidgets(1));
      expect(find.text('STUDENT QUICK ACTIONS'), findsOneWidget);

      // Verify 4 quick actions are available
      expect(find.text('Attendance'), findsAtLeastNWidgets(1));
      expect(find.text('Observation'), findsOneWidget);
      expect(find.text('Record Act.'), findsOneWidget);
      expect(find.text('Summary'), findsOneWidget);

      // Verify profile sections
      expect(find.text('Classroom & Family Info'), findsOneWidget);
      expect(find.text('Dietary / Allergy Precaution'), findsOneWidget);
      expect(find.text('Recent Attendance Summary'), findsOneWidget);
      expect(find.text('Recent Activities Summary'), findsOneWidget);
      expect(find.text('Teacher Observations'), findsOneWidget);
    });
  });
}
