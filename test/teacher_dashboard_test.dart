import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/mock/mock_teacher_data.dart';
import 'package:smartnest/data/models/attendance_model.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_main_scaffold.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_home_dashboard_screen.dart';

void main() {
  group('Teacher Repository & Data Model Tests', () {
    test('Verifies initial classroom state and attendance calculation', () {
      final repo = MockTeacherRepository.instance;
      expect(repo.teacher.name, 'Nethmi Perera');
      expect(repo.currentClassroom.name, 'Little Explorers');
      expect(repo.totalStudentsCount, 24);

      // Verify prompt's expected attendance: 21 Present, 2 Absent, 1 Late
      expect(repo.presentCount, 21);
      expect(repo.absentCount, 2);
      expect(repo.lateCount, 1);
      expect(repo.unmarkedCount, 0);

      // (21 + 1) / 24 * 100 = 91.666%
      expect(repo.attendancePercentage, closeTo(91.66, 0.1));
    });

    test('Updates student attendance and triggers reactive updates', () {
      final repo = MockTeacherRepository.instance;
      final studentId = 'child_1'; // Amaya Perera

      repo.updateStudentAttendance(
        studentId,
        AttendanceStatus.lateArrival,
        checkInTime: '9:25 AM',
        temp: 36.8,
        teacherNote: 'Rain delay',
      );

      final record = repo.getStudentAttendance(studentId);
      expect(record?.status, AttendanceStatus.lateArrival);
      expect(record?.checkInTime, '9:25 AM');
      expect(record?.morningTemperatureCelsius, 36.8);

      // Restore Amaya to present
      repo.updateStudentAttendance(
        studentId,
        AttendanceStatus.present,
        checkInTime: '8:15 AM',
        temp: 36.6,
      );
      expect(repo.getStudentAttendance(studentId)?.status, AttendanceStatus.present);
    });

    test('Toggles pending teacher task completion state', () {
      final repo = MockTeacherRepository.instance;
      final task = repo.tasks.first;
      final initialStatus = task.isCompleted;

      repo.toggleTask(task.id);
      expect(repo.tasks.first.isCompleted, !initialStatus);

      // Toggle back
      repo.toggleTask(task.id);
      expect(repo.tasks.first.isCompleted, initialStatus);
    });

    test('Switches classroom and updates student count', () {
      final repo = MockTeacherRepository.instance;
      repo.selectClassroom('class_2'); // Tiny Sprouts
      expect(repo.currentClassroom.name, 'Tiny Sprouts');

      // Switch back to Little Explorers
      repo.selectClassroom('class_1');
      expect(repo.currentClassroom.name, 'Little Explorers');
      expect(repo.totalStudentsCount, 24);
    });
  });

  group('Teacher Home Dashboard Screen Widget Tests', () {
    testWidgets('Renders all primary sections on the Teacher Home Dashboard', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherMainScaffold(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // 1. Welcome Header
      expect(find.text('SmartNest'), findsWidgets);
      expect(find.textContaining('Good Morning, Ms. Nethmi!'), findsOneWidget);
      expect(find.textContaining('Ready for learning'), findsOneWidget);

      // 2. Classroom Overview Card
      expect(find.text('Little Explorers'), findsWidgets);
      expect(find.textContaining('SmartNest Preschool'), findsWidgets);
      expect(find.text('Today\'s Roll Call'), findsOneWidget);

      // 3. Dashboard Summary Cards
      expect(find.text('Total Students'), findsWidgets);
      expect(find.text('Attendance'), findsWidgets);
      expect(find.text('Planned Activities'), findsWidgets);
      expect(find.text('Observations'), findsWidgets);

      // 4. Quick Actions Grid
      expect(find.text('Mark\nAttendance'), findsOneWidget);
      expect(find.text('View\nStudents'), findsOneWidget);
      expect(find.text('Add Daily\nActivity'), findsOneWidget);
      expect(find.text('Child\nObservation'), findsOneWidget);
      expect(find.text('Lesson\nPlans'), findsOneWidget);

      // 5. Today's Schedule Timeline
      expect(find.text('Today\'s Schedule'), findsOneWidget);
      expect(find.text('Morning Circle'), findsOneWidget);
      expect(find.text('Alphabet Learning'), findsOneWidget);

      // 6. Attendance Preview
      expect(find.text('Class Attendance Today'), findsOneWidget);

      // 7. SmartNest Teaching Insight
      expect(find.text('SmartNest AI Teaching Insight'), findsOneWidget);

      // 8. Pending Teacher Tasks
      expect(find.text('Teacher Tasks for Today'), findsOneWidget);

      // 9. Bottom Navigation Bar items
      expect(find.text('Home'), findsWidgets);
      expect(find.text('Students'), findsWidgets);
      expect(find.text('Activities'), findsWidgets);
      expect(find.text('Plans'), findsWidgets);
      expect(find.text('Reports'), findsWidgets);
    });

    testWidgets('Navigates through bottom navigation tabs', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherMainScaffold(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Tap Students tab
      await tester.tap(find.byIcon(Icons.groups_outlined));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Classroom Students'), findsOneWidget);

      // Tap Activities tab
      await tester.tap(find.byIcon(Icons.palette_outlined));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Classroom Activities & Schedule'), findsOneWidget);

      // Tap Plans tab
      await tester.tap(find.byIcon(Icons.menu_book_outlined));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Lesson Plan Management'), findsOneWidget);

      // Tap Reports tab
      await tester.tap(find.byIcon(Icons.analytics_outlined));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Monthly Classroom Report'), findsOneWidget);

      // Tap back to Home
      await tester.tap(find.byIcon(Icons.home_outlined));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Good Morning, Ms. Nethmi!'), findsOneWidget);
    });
  });
}
