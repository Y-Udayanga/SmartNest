import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:smartnest/data/mock/mock_teacher_data.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_reports_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MockTeacherRepository repo;

  setUp(() {
    repo = MockTeacherRepository.instance;
    repo.selectClassroom('class_1');
  });

  Widget createWidgetUnderTest() {
    return const MaterialApp(
      home: TeacherReportsScreen(showAppBarBackButton: true),
    );
  }

  testWidgets('renders monthly report screen header and subtitle',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Verify Title & Subtitle
    expect(find.text('Monthly Classroom Report'), findsWidgets);
    expect(find.text('A month of learning and growth!'), findsOneWidget);

    // Verify Teacher & Classroom context
    expect(find.text('Ms. Nethmi Perera'), findsWidgets);
    expect(find.text('Little Explorers'), findsWidgets);
  });

  testWidgets('displays the 6 classroom overview summary cards',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('Total Students'), findsOneWidget);
    expect(find.text('Scheduled Days'), findsOneWidget);
    expect(find.text('Avg Attendance'), findsOneWidget);
    expect(find.text('Activities Done'), findsOneWidget);
    expect(find.text('Lessons Delivered'), findsOneWidget);
    expect(find.text('Observations'), findsWidgets);
  });

  testWidgets('displays attendance analytics and weekly trends',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('Attendance Analytics'), findsOneWidget);
    expect(find.text('Present'), findsOneWidget);
    expect(find.text('Late'), findsOneWidget);
    expect(find.text('Absent'), findsOneWidget);
    expect(find.text('Weekly Attendance Trends'), findsOneWidget);
  });

  testWidgets('month selector navigates to previous and next months',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Find previous month button
    final prevBtn = find.byTooltip('Previous Month');
    expect(prevBtn, findsOneWidget);
    await tester.tap(prevBtn);
    await tester.pumpAndSettle();

    // Should now show previous month (September 2026)
    final now = DateTime.now();
    final previousMonth = DateTime(now.year, now.month - 1);
    expect(find.text(DateFormat('MMMM yyyy').format(previousMonth)), findsWidgets);

    // Tap next month button to return to October
    final nextBtn = find.byTooltip('Next Month');
    expect(nextBtn, findsOneWidget);
    await tester.tap(nextBtn);
    await tester.pumpAndSettle();

    expect(find.text(DateFormat('MMMM yyyy').format(DateTime.now())), findsWidgets);
  });

  testWidgets('edits and saves teacher reflection in local mock state',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Find Edit Reflection button
    final editBtn = find.byTooltip('Edit Reflection');
    expect(editBtn, findsOneWidget);
    await tester.ensureVisible(editBtn);
    await tester.pumpAndSettle();
    await tester.tap(editBtn);
    await tester.pumpAndSettle();

    // Form modal should open
    expect(find.text('Edit Teacher Reflection'), findsOneWidget);
    expect(find.text('Save Reflection'), findsOneWidget);

    // Tap Save Reflection
    await tester.tap(find.text('Save Reflection'));
    await tester.pumpAndSettle();

    expect(find.text('Monthly reflection saved successfully.'), findsOneWidget);
  });

  testWidgets('opens formal report preview modal',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Find Report Preview action
    final previewBtn = find.byTooltip('Report Preview');
    expect(previewBtn, findsOneWidget);
    await tester.tap(previewBtn);
    await tester.pumpAndSettle();

    // Preview layout with letterhead should display
    expect(find.text('Formal Report Preview'), findsOneWidget);
    expect(find.text('SmartNest Preschool'), findsOneWidget);
    expect(find.text('Attendance Overview'), findsOneWidget);
    expect(find.text('Activities & Lessons Delivered'), findsOneWidget);
  });
}
