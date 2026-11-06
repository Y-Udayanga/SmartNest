import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/mock/mock_teacher_data.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_daily_activities_screen.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_add_daily_activity_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MockTeacherRepository repo;

  setUp(() {
    repo = MockTeacherRepository.instance;
    repo.selectClassroom('class_1');
  });

  Widget createWidgetUnderTest() {
    return const MaterialApp(
      home: TeacherDailyActivitiesScreen(showAppBarBackButton: true),
    );
  }

  testWidgets('renders screen header with title, subtitle, classroom and illustrations',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Verify Title & Subtitle
    expect(find.text('Classroom Activities'), findsWidgets);
    expect(find.text('Making learning fun every day!'), findsOneWidget);
    expect(find.text('Classroom Activities & Schedule'), findsOneWidget);

    // Verify Classroom context
    expect(find.text('Little Explorers'), findsWidgets);

    // Verify Illustration
    expect(find.text('🎨'), findsWidgets);
  });

  testWidgets('displays dynamic overview summary cards with counters',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Verify metric card labels
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Upcoming'), findsWidgets);
    expect(find.text('Ongoing'), findsWidgets);
    expect(find.text('Completed'), findsWidgets);

    // Total should match repo count
    final totalCountStr = repo.totalPlannedActivitiesCount.toString();
    expect(find.text(totalCountStr), findsWidgets);
  });

  testWidgets('displays example activities with status chips, teacher and prep progress',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Verify example activities from prompt
    expect(find.text('Rainbow Painting'), findsOneWidget);
    expect(find.text('Alphabet Treasure Hunt'), findsOneWidget);

    // Verify teacher and classroom info
    expect(find.textContaining('Ms. Nethmi Perera'), findsWidgets);
    expect(find.textContaining('Materials Prep:'), findsWidgets);
  });

  testWidgets('tabs filter activities dynamically by status',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Tap Ongoing tab
    final ongoingTab = find.widgetWithText(ChoiceChip, 'Ongoing');
    await tester.tap(ongoingTab);
    await tester.pumpAndSettle();

    expect(find.text('Alphabet Treasure Hunt'), findsOneWidget);
    expect(find.text('Rainbow Painting'), findsNothing);

    // Tap Completed tab
    final completedTab = find.widgetWithText(ChoiceChip, 'Completed');
    await tester.tap(completedTab);
    await tester.pumpAndSettle();

    expect(find.text('Rainbow Painting'), findsOneWidget);
    expect(find.text('Alphabet Treasure Hunt'), findsNothing);
  });

  testWidgets('toggles preparation checklist item in activity details modal',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Tap on Rainbow Painting card to open details bottom sheet
    await tester.tap(find.text('Rainbow Painting'));
    await tester.pumpAndSettle();

    // Details modal should display
    expect(find.text('Activity Description'), findsOneWidget);
    expect(find.text('Preparation Checklist'), findsOneWidget);
    expect(find.text('Colored paper'), findsOneWidget);
    expect(find.text('Safety scissors'), findsOneWidget);

    // Toggle checklist item
    final checkbox = find.widgetWithText(CheckboxListTile, 'Colored paper');
    expect(checkbox, findsOneWidget);
    await tester.ensureVisible(checkbox);
    await tester.pumpAndSettle();
    await tester.tap(checkbox);
    await tester.pumpAndSettle();

    // Verify repository checklist state was updated
    final act = repo.plannedActivities.firstWhere((a) => a.id == 'act_1');
    final item = act.preparationChecklist.firstWhere((i) => i.label == 'Colored paper');
    expect(item.isCompleted, isFalse);
  });

  testWidgets('starts an upcoming activity transitioning it to ongoing',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Tap Upcoming tab first so upcoming activities appear at the top
    final upcomingTab = find.widgetWithText(ChoiceChip, 'Upcoming');
    await tester.tap(upcomingTab);
    await tester.pumpAndSettle();

    // Find Nature Walk's Start Activity button
    final startButton = find.widgetWithText(ElevatedButton, 'Start Activity');
    expect(startButton, findsWidgets);
    await tester.ensureVisible(startButton.first);
    await tester.pumpAndSettle();
    await tester.tap(startButton.first);
    await tester.pumpAndSettle();
    expect(find.textContaining('is now ongoing!'), findsOneWidget);
  });

  testWidgets('record daily activity navigates to prefilled Add Daily Activity screen',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Find "Record Daily Activity" button on completed card
    final recordBtn = find.widgetWithText(ElevatedButton, 'Record Daily Activity');
    expect(recordBtn, findsWidgets);

    await tester.tap(recordBtn.first);
    await tester.pumpAndSettle();

    // Should navigate to TeacherAddDailyActivityScreen with prefilled data
    expect(find.byType(TeacherAddDailyActivityScreen), findsOneWidget);
    expect(find.text('Add Daily Activity'), findsOneWidget);
    expect(find.text('Rainbow Painting'), findsOneWidget);
  });
}
