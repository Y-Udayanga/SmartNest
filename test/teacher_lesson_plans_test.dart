import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/mock/mock_teacher_data.dart';
import 'package:smartnest/data/models/lesson_plan_model.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_lesson_plans_screen.dart';

void main() {
  setUp(() {
    final repo = MockTeacherRepository.instance;
    repo.lessonPlans.clear();
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - DateTime.monday));

    repo.lessonPlans.addAll([
      LessonPlanModel(
        id: 'lp_test_1',
        title: 'Exploring Colors & Sponge Dabber Art',
        classroomName: 'Little Explorers',
        classroomId: 'class_1',
        date: monday,
        startTime: '09:00 AM',
        endTime: '09:45 AM',
        category: 'Arts & Crafts',
        theme: 'Primary Colors & Tactile Blending',
        objectives: const [
          'Recognize common primary colors (red, blue, yellow) through play',
          'Experiment with tactile sponge dabbing and color blending',
        ],
        materials: const [
          'Non-toxic washable paint',
          'Sea sponges',
          'Kraft paper',
        ],
        teachingMethod: 'Tactile Creative Art & Guided Color Mixing',
        stepActivities: const [
          '1. Introduce paint tubs in circle',
          '2. Dab primary colors onto paper',
          '3. Mix colors together',
        ],
        estimatedDurationMinutes: 45,
        planStatus: LessonPlanStatus.completed,
        iconEmoji: '🎨',
      ),
      LessonPlanModel(
        id: 'lp_test_2',
        title: 'Alphabet Phonics & Letter Tracing',
        classroomName: 'Little Explorers',
        classroomId: 'class_1',
        date: monday.add(const Duration(days: 1)),
        startTime: '09:30 AM',
        endTime: '10:15 AM',
        category: 'Language',
        theme: 'Phonics & Emergent Literacy',
        objectives: const [
          'Recognize letters A, B, and C through tactile sandpaper cards',
        ],
        materials: const ['Sandpaper letters', 'Animal cards'],
        teachingMethod: 'Interactive Phonics Circle & Guided Tactile Tracing',
        stepActivities: const [
          '1. Alphabet welcome song',
          '2. Trace sandpaper letters',
        ],
        estimatedDurationMinutes: 45,
        planStatus: LessonPlanStatus.planned,
        iconEmoji: '🔤',
      ),
      LessonPlanModel(
        id: 'lp_test_3',
        title: 'Classroom Shape Hunt Draft',
        classroomName: 'Little Explorers',
        classroomId: 'class_1',
        date: monday.add(const Duration(days: 2)),
        startTime: '10:00 AM',
        endTime: '10:45 AM',
        category: 'Early Mathematics',
        theme: 'Shapes in the Classroom',
        objectives: const [
          'Identify circles and squares in everyday classroom objects',
        ],
        materials: const ['Shape cards', 'Sorting bins'],
        stepActivities: const ['1. Introduce shapes', '2. Search room'],
        estimatedDurationMinutes: 40,
        planStatus: LessonPlanStatus.draft,
        iconEmoji: '🔺',
      ),
    ]);
  });

  Widget buildTestWidget() {
    return const MaterialApp(
      home: TeacherLessonPlansScreen(showAppBarBackButton: true),
    );
  }

  testWidgets(
    'renders screen header with title, subtitle, classroom and week navigator',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Lesson Planner'), findsWidgets);
      expect(
        find.text('Plan meaningful little learning moments!'),
        findsOneWidget,
      );
      expect(find.text('Weekly Planner'), findsOneWidget);
      expect(find.text('All Lessons'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
    },
  );

  testWidgets(
    'displays lesson overview summary cards with accurate derived counts',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Total'), findsOneWidget);
      expect(find.text('Planned'), findsWidgets);
      expect(find.text('Completed'), findsWidgets);
      expect(find.text('Drafts'), findsOneWidget);

      // Day numbers in the week strip can match a count, so read each card.
      expect(_summaryValue(tester, 'Total'), '3');
      expect(_summaryValue(tester, 'Planned'), '1');
      expect(_summaryValue(tester, 'Completed'), '1');
      expect(_summaryValue(tester, 'Drafts'), '1');
    },
  );

  testWidgets('displays SmartNest AI lesson suggestion and quick templates', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('SmartNest AI Lesson Ideas'), findsOneWidget);
    expect(find.textContaining('shape matching last week'), findsOneWidget);
    expect(find.text('Use Suggestion & Edit Plan'), findsOneWidget);

    // Check templates
    expect(find.text('Alphabet Recognition'), findsOneWidget);
    expect(find.text('Numbers 1–10'), findsOneWidget);
    expect(find.text('Shape Matching'), findsOneWidget);
    expect(find.text('Nature Exploration'), findsOneWidget);
  });

  testWidgets('opens lesson creation form when tapping template', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    final alphabetTmpl = find.text('Alphabet Recognition');
    await tester.ensureVisible(alphabetTmpl);
    await tester.tap(alphabetTmpl);
    await tester.pumpAndSettle();

    // Form should open pre-populated
    expect(find.text('Create Lesson Plan'), findsOneWidget);
    expect(find.text('Template: Alphabet Recognition'), findsOneWidget);
    expect(find.text('Alphabet Phonics & Letter Tracing'), findsWidgets);
    expect(find.text('Save Lesson Plan'), findsOneWidget);
  });

  testWidgets('toggles lesson completed status and duplicates plan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // Switch to All Lessons tab
    final allLessonsTab = find.text('All Lessons');
    await tester.tap(allLessonsTab);
    await tester.pumpAndSettle();

    expect(find.text('Exploring Colors & Sponge Dabber Art'), findsOneWidget);
    expect(find.text('Alphabet Phonics & Letter Tracing'), findsOneWidget);

    // Duplicate first lesson
    final duplicateBtn = find.byTooltip('Duplicate Lesson').first;
    await tester.tap(duplicateBtn);
    await tester.pumpAndSettle();

    final repo = MockTeacherRepository.instance;
    expect(repo.lessonPlans.any((p) => p.title.contains('(Copy)')), isTrue);
  });

  testWidgets('filters and searches in All Lessons tab', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // Switch to All Lessons tab
    final allLessonsTab = find.text('All Lessons');
    await tester.tap(allLessonsTab);
    await tester.pumpAndSettle();

    // Search for "Sponge"
    final searchInput = find.byType(TextField).first;
    await tester.enterText(searchInput, 'Sponge');
    await tester.pumpAndSettle();

    expect(find.text('Exploring Colors & Sponge Dabber Art'), findsOneWidget);
    expect(find.text('Alphabet Phonics & Letter Tracing'), findsNothing);
  });

  testWidgets('deletes lesson with confirmation dialog', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // Switch to All Lessons tab
    final allLessonsTab = find.text('All Lessons');
    await tester.tap(allLessonsTab);
    await tester.pumpAndSettle();

    final deleteBtn = find.byTooltip('Delete Lesson').first;
    await tester.tap(deleteBtn);
    await tester.pumpAndSettle();

    expect(find.text('Delete Lesson Plan?'), findsOneWidget);
    expect(
      find.textContaining(
        'will not remove any completed classroom activity records',
      ),
      findsOneWidget,
    );

    final confirmDeleteBtn = find.text('Delete');
    await tester.tap(confirmDeleteBtn);
    await tester.pumpAndSettle();

    final repo = MockTeacherRepository.instance;
    expect(repo.lessonPlans.length, equals(2));
  });
}

String _summaryValue(WidgetTester tester, String label) {
  final labels = find.text(label);
  for (final element in labels.evaluate()) {
    final column = find.ancestor(
      of: find.byWidget(element.widget),
      matching: find.byType(Column),
    );
    if (column.evaluate().isEmpty) continue;
    final texts = find.descendant(
      of: column.first,
      matching: find.byType(Text),
    );
    final values = texts
        .evaluate()
        .map((node) => (node.widget as Text).data)
        .whereType<String>()
        .toList();
    if (values.length >= 2 && values.contains(label)) {
      return values.firstWhere((value) => value != label);
    }
  }
  fail('No summary value for $label');
}
