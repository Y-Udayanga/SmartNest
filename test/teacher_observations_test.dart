import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/mock/mock_teacher_data.dart';
import 'package:smartnest/data/models/child_model.dart';
import 'package:smartnest/data/models/child_observation_model.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_observations_screen.dart';

void main() {
  setUp(() {
    // Reset mock repository observations to predictable initial state
    final repo = MockTeacherRepository.instance;
    repo.observations.clear();
    repo.observations.addAll([
      ChildObservationModel(
        id: 'obs_test_1',
        studentId: 'child_1',
        studentName: 'Amaya Perera',
        studentAvatar: '👧',
        date: DateTime.now().subtract(const Duration(hours: 2)),
        domain: 'Fine Motor Activities',
        title: 'Leaf Tracing & Sharing Glitter',
        description: 'Demonstrated excellent pencil grip while tracing leaf contours.',
        observationNotes:
            'Amaya demonstrated excellent pencil control while tracing leaf contours. She took turns sharing glitter tubes.',
        aiSuggestedSummary:
            'Demonstrated advanced fine motor pincer grasp and proactive sharing behavior.',
        isParentVisible: true,
        indicator: LearningObservationIndicator.showingConfidence,
        categories: const ['Fine Motor Activities', 'Creative Expression'],
        photos: [
          ObservationPhotoAttachment.presetPhotos[0],
        ],
      ),
      ChildObservationModel(
        id: 'obs_test_2',
        studentId: 'child_5',
        studentName: 'Ethan Jayawardena',
        studentAvatar: '👦',
        date: DateTime.now().subtract(const Duration(days: 1)),
        domain: 'Communication & Language',
        title: 'Phonics Letter Sound Recognition',
        description: 'Identified letter sounds during alphabet treasure hunt.',
        observationNotes: 'Quickly identified 5 initial letter sounds during the alphabet treasure hunt.',
        aiSuggestedSummary: 'Strong phonemic awareness and emergent verbal leadership.',
        isParentVisible: false, // Private
        indicator: LearningObservationIndicator.practicing,
        categories: const ['Communication & Language'],
      ),
    ]);
  });

  Widget buildTestWidget({ChildModel? initialStudent}) {
    return MaterialApp(
      home: TeacherObservationsScreen(
        initialStudent: initialStudent,
      ),
    );
  }

  testWidgets('renders screen header with title, subtitle and child avatar', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Child Observations'), findsWidgets);
    expect(find.text('Celebrate every little milestone!'), findsOneWidget);
    expect(find.text('Record Observation'), findsOneWidget);
    expect(find.textContaining('History'), findsOneWidget);
  });

  testWidgets('auto-selects initialStudent when passed from student profile', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final repo = MockTeacherRepository.instance;
    final ethan = repo.allStudents.firstWhere((s) => s.id == 'child_5');

    await tester.pumpWidget(buildTestWidget(initialStudent: ethan));
    await tester.pumpAndSettle();

    expect(find.textContaining('Ethan Jayawardena'), findsWidgets);
    expect(find.textContaining('Little Explorers'), findsWidgets);
  });

  testWidgets('displays all 9 required categories and qualitative indicators', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // Verify 9 categories
    expect(find.text('Communication & Language'), findsWidgets);
    expect(find.text('Creative Expression'), findsWidgets);
    expect(find.text('Social Interaction'), findsWidgets);
    expect(find.text('Emotional Expression'), findsWidgets);
    expect(find.text('Fine Motor Activities'), findsWidgets);
    expect(find.text('Gross Motor Activities'), findsWidgets);
    expect(find.text('Early Mathematics'), findsWidgets);
    expect(find.text('Problem-Solving'), findsWidgets);
    expect(find.text('Independence'), findsWidgets);

    // Verify 4 qualitative indicators
    expect(find.text('Exploring'), findsWidgets);
    expect(find.text('Practicing'), findsWidgets);
    expect(find.text('Showing Confidence'), findsWidgets);
    expect(find.text('Not Observed'), findsWidgets);

    // Verify non-medical disclaimer
    expect(
      find.textContaining('do not constitute medical assessments or standardized percentages'),
      findsOneWidget,
    );
  });

  testWidgets('SmartNest AI Assistant generates deterministic suggestions and applies phrasing', (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // Enter note about drawing
    final textFields = find.byType(TextField);
    // Notes textfield is the 3rd textfield (title, description, notes)
    await tester.enterText(textFields.at(2), 'Amaya likes drawing with crayons.');
    await tester.pumpAndSettle();

    // Scroll to AI Assistant button
    final aiBtn = find.textContaining('Suggest Constructive Phrasing');
    await tester.ensureVisible(aiBtn);
    await tester.tap(aiBtn);
    await tester.pumpAndSettle();

    // AI suggestions should be displayed
    expect(find.textContaining('Constructive Phrasing Suggestion'), findsOneWidget);
    expect(find.textContaining('Amaya showed enthusiasm during drawing activities'), findsOneWidget);
    expect(find.textContaining('Related Home-Learning Activity'), findsOneWidget);

    // Apply to notes
    final applyBtn = find.text('Apply to Notes');
    await tester.ensureVisible(applyBtn);
    await tester.tap(applyBtn);
    await tester.pumpAndSettle();

    expect(find.textContaining('Amaya showed enthusiasm during drawing activities'), findsWidgets);
  });

  testWidgets('defaults new observation to private teacher note and allows saving', (tester) async {
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // Verify default is Private
    expect(find.text('Private Teacher Note (Default)'), findsOneWidget);
    expect(find.text('Parent-Visible Observation'), findsOneWidget);

    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(0), 'Morning Building Blocks Mastery');
    await tester.enterText(textFields.at(2), 'Built a tall multi-level block tower independently.');
    await tester.pumpAndSettle();

    final saveBtn = find.text('Save Observation');
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    // Check saved in repo
    final repo = MockTeacherRepository.instance;
    expect(repo.observations.any((o) => o.title == 'Morning Building Blocks Mastery'), isTrue);
  });

  testWidgets('history tab displays observations, searches and filters by category', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // Switch to History Tab
    final historyTab = find.textContaining('History');
    await tester.tap(historyTab);
    await tester.pumpAndSettle();

    // Toggle child filter to show All Classroom
    final childScopeBtn = find.byIcon(Icons.person_rounded);
    if (childScopeBtn.evaluate().isNotEmpty) {
      await tester.tap(childScopeBtn);
      await tester.pumpAndSettle();
    }

    // Both test observations should be present
    expect(find.text('Leaf Tracing & Sharing Glitter'), findsOneWidget);
    expect(find.text('Phonics Letter Sound Recognition'), findsOneWidget);

    // Search for Leaf
    final searchInput = find.byType(TextField).first;
    await tester.enterText(searchInput, 'Leaf');
    await tester.pumpAndSettle();

    expect(find.text('Leaf Tracing & Sharing Glitter'), findsOneWidget);
    expect(find.text('Phonics Letter Sound Recognition'), findsNothing);
  });

  testWidgets('view full details opens detailed bottom sheet modal', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // Switch to History Tab
    final historyTab = find.textContaining('History');
    await tester.tap(historyTab);
    await tester.pumpAndSettle();

    final viewDetailsBtn = find.text('View Full Details').first;
    await tester.tap(viewDetailsBtn);
    await tester.pumpAndSettle();

    // Detailed sheet elements
    expect(find.text('Teacher Notes'), findsOneWidget);
    expect(find.text('Edit Observation'), findsOneWidget);
    expect(find.text('Make Private'), findsOneWidget);
  });
}
