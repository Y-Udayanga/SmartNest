import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:smartnest/data/mock/mock_teacher_data.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_attendance_marking_screen.dart';

void main() {
  setUp(() {
    MockTeacherRepository.instance.selectClassroom('class_1');
  });

  group('Teacher Attendance Marking Screen Widget Tests', () {
    testWidgets('Renders header banner, calendar icon, date selector and summary cards', (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1000));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherAttendanceMarkingScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // 1. Header
      expect(find.text('Mark Attendance'), findsOneWidget);
      expect(find.text('Class: Little Explorers'), findsOneWidget);
      expect(find.byIcon(Icons.calendar_month_rounded), findsOneWidget);

      // 2. Date Selector merged into header card
      final formattedToday = DateFormat('MMM d, y').format(DateTime.now());
      expect(find.text(formattedToday), findsOneWidget);
      expect(find.text('TODAY'), findsOneWidget);

      // 3. Summary Metrics
      expect(find.text('Total'), findsAtLeastNWidgets(1));
      expect(find.text('Present'), findsAtLeastNWidgets(1));
      expect(find.text('Late'), findsAtLeastNWidgets(1));
      expect(find.text('Absent'), findsAtLeastNWidgets(1));
      expect(find.text('Unmarked'), findsAtLeastNWidgets(1));

      // 4. Quick Actions in sticky bottom bar
      expect(find.text('Mark all present'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets('Toggles student status, flags unsaved changes, and allows resetting', (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1000));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherAttendanceMarkingScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Amaya Perera'), findsOneWidget);

      // Find Absent status button for Amaya (child_1) and tap it
      final absentBtn = find.byKey(const Key('btn_absent_child_1'));
      expect(absentBtn, findsOneWidget);

      await tester.tap(absentBtn);
      await tester.pump(const Duration(milliseconds: 300));

      // Verify Unsaved badge appears near title
      expect(find.text('1 unsaved'), findsOneWidget);
      expect(find.text('Save (1)'), findsOneWidget);

      // Tap Reset button to revert changes
      final resetButton = find.byIcon(Icons.undo_rounded);
      expect(resetButton, findsOneWidget);
      await tester.tap(resetButton);
      await tester.pump(const Duration(milliseconds: 300));

      // Verify reverted
      expect(find.text('1 unsaved'), findsNothing);
      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets('Bulk marks all present with confirmation dialog', (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1000));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherAttendanceMarkingScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Tap Mark all present button
      final markAllButton = find.text('Mark all present');
      expect(markAllButton, findsOneWidget);
      await tester.tap(markAllButton);
      await tester.pump(const Duration(milliseconds: 300));

      // Confirmation dialog appears
      expect(find.text('Mark All as Present?'), findsOneWidget);
      expect(find.text('Confirm All Present'), findsOneWidget);

      // Tap Confirm
      await tester.tap(find.text('Confirm All Present'));
      await tester.pump(const Duration(milliseconds: 300));

      // All 24 should now be present
      expect(find.text('24'), findsAtLeastNWidgets(2)); // Total and Present
      expect(find.text('Save (24)'), findsOneWidget);
    });

    testWidgets('Saves attendance to repository and updates shared state', (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1000));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherAttendanceMarkingScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Change Liam Fernando (child_3) to Present
      final liamPresentBtn = find.byKey(const Key('btn_present_child_3'));
      expect(liamPresentBtn, findsOneWidget);

      await tester.tap(liamPresentBtn);
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Save (1)'), findsOneWidget);

      // Tap Save button
      await tester.tap(find.text('Save (1)'));
      await tester.pump(const Duration(milliseconds: 300));

      // If incomplete register confirmation dialog appears, confirm save as unmarked
      if (find.text('Save as Unmarked').evaluate().isNotEmpty) {
        await tester.tap(find.text('Save as Unmarked'));
        await tester.pump(const Duration(milliseconds: 300));
      }

      // SnackBar displayed and unsaved cleared
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(find.text('1 unsaved'), findsNothing);
    });

    testWidgets('Navigates historical dates with previous day button and prevents future marking', (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1000));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherAttendanceMarkingScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Next button should be disabled because we are at Today
      final nextIcon = find.byIcon(Icons.chevron_right_rounded);
      final nextButton = tester.widget<IconButton>(find.ancestor(of: nextIcon, matching: find.byType(IconButton)));
      expect(nextButton.onPressed, isNull);

      // Tap previous day button
      final prevButton = find.byTooltip('Previous Day');
      expect(prevButton, findsOneWidget);
      await tester.tap(prevButton);
      await tester.pump(const Duration(milliseconds: 300));

      // Verify date changed to yesterday
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final formattedYesterday = DateFormat('MMM d, y').format(yesterday);
      expect(find.text(formattedYesterday), findsOneWidget);
      expect(find.text('Historical Register Record • 24 students'), findsOneWidget);
    });

    testWidgets('Opens Late Arrival & Absence Details Sheet and edits details', (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherAttendanceMarkingScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap tune / edit icon on the first student card
      final editButtons = find.byTooltip('Edit Arrival & Remarks');
      expect(editButtons, findsWidgets);
      await tester.tap(editButtons.first);
      await tester.pumpAndSettle();

      // Verify dialog elements
      expect(find.text('Select Status'), findsOneWidget);
      expect(find.text('Arrival Time'), findsOneWidget);
      expect(find.text('Teacher Notes / Remarks'), findsOneWidget);

      final updateBtn = find.text('Update Child Record');
      expect(updateBtn, findsOneWidget);
      await tester.ensureVisible(updateBtn);
      await tester.pumpAndSettle();
      await tester.tap(updateBtn);
      await tester.pumpAndSettle();

      // Sheet dismissed
      expect(find.text('Select Status'), findsNothing);
    });
  });
}
