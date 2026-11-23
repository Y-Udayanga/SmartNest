import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/mock/mock_teacher_data.dart';
import 'package:smartnest/features/teacher/presentation/screens/teacher_add_daily_activity_screen.dart';

void main() {
  group('Teacher Add Daily Activity Screen Widget Tests', () {
    late MockTeacherRepository repo;

    setUp(() {
      repo = MockTeacherRepository.instance;
    });

    testWidgets('Renders screen header, templates, categories, and sticky action bar',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherAddDailyActivityScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Header verification
      expect(find.text('Add Daily Activity'), findsOneWidget);
      expect(find.text("Capture today's learning moments!"), findsOneWidget);
      expect(find.text('Little Explorers'), findsOneWidget);

      // Template carousel presence
      expect(find.text('Quick Activity Templates'), findsOneWidget);
      expect(find.text('Morning Circle'), findsOneWidget);
      expect(find.text('Alphabet Recognition'), findsOneWidget);
      expect(find.text('Color Sorting'), findsOneWidget);

      // Form sections
      expect(find.text('Activity Details'), findsOneWidget);
      expect(find.text('Activity Title *'), findsOneWidget);
      expect(find.text('Activity Category *'), findsOneWidget);
      expect(find.text('Time Schedule *'), findsOneWidget);

      // Categories
      expect(find.text('Creative Arts'), findsOneWidget);
      expect(find.text('Learning'), findsOneWidget);
      expect(find.text('Outdoor Play'), findsOneWidget);

      // Sticky Action Buttons
      expect(find.text('Save Draft'), findsOneWidget);
      expect(find.text('Publish (Demo)'), findsOneWidget);
    });

    testWidgets('Applies quick template to populate form fields', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherAddDailyActivityScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap 'Morning Circle' template chip
      final circleTemplate = find.text('Morning Circle');
      expect(circleTemplate, findsOneWidget);
      await tester.tap(circleTemplate);
      await tester.pumpAndSettle();

      // Form fields should now have the populated template content
      expect(find.text('Morning Circle & Weather Discovery'), findsOneWidget);
      expect(find.textContaining('Template applied: "Morning Circle"'), findsOneWidget);
    });

    testWidgets('Validates required title before saving', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherAddDailyActivityScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Form is empty initially; tap 'Save Draft'
      final saveDraftBtn = find.text('Save Draft');
      await tester.tap(saveDraftBtn);
      await tester.pumpAndSettle();

      // Validation error banner appears
      expect(find.text('Please enter an Activity Title.'), findsOneWidget);
    });

    testWidgets('Toggles student participation status and marks all participated',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherAddDailyActivityScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Scroll down to student participation section
      await tester.drag(find.byType(ListView).first, const Offset(0, -800));
      await tester.pumpAndSettle();

      final participationHeader = find.textContaining('Student Participation');
      expect(participationHeader, findsOneWidget);

      // Tap 'All Participated' bulk button
      final allPartBtn = find.text('All Participated');
      expect(allPartBtn, findsOneWidget);
      await tester.tap(allPartBtn);
      await tester.pumpAndSettle();

      expect(find.text('Marked all students as Participated.'), findsOneWidget);

      // Find first student status button for "Partial"
      final firstStudent = repo.allStudents.first;
      final partialBtn = find.byKey(Key('btn_status_partiallyParticipated_${firstStudent.id}'));
      if (partialBtn.evaluate().isNotEmpty) {
        await tester.tap(partialBtn);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('Opens preset photo modal and attaches activity photo', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherAddDailyActivityScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Scroll to photos section
      await tester.drag(find.byType(ListView).first, const Offset(0, -500));
      await tester.pumpAndSettle();

      final browseBtn = find.text('Browse Preset Photos');
      expect(browseBtn, findsOneWidget);

      // Open modal
      await tester.tap(browseBtn);
      await tester.pumpAndSettle();

      // Bottom sheet header
      expect(find.text('Select Activity Photo'), findsOneWidget);
      expect(find.text('Finger Painting & Color Mixing'), findsOneWidget);

      // Select first photo
      await tester.tap(find.text('Finger Painting & Color Mixing'));
      await tester.pumpAndSettle();

      // Modal closed, photo attached
      expect(find.text('Select Activity Photo'), findsNothing);
      expect(find.text('1/4 Photos (Optional)'), findsOneWidget);
    });

    testWidgets('Saves a valid activity and displays in Recent Activities tab',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherAddDailyActivityScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Enter Title
      final titleField = find.widgetWithText(TextField, 'e.g. Alphabet Phonics & Letter Tracing');
      expect(titleField, findsOneWidget);
      await tester.enterText(titleField, 'Sensory Discovery Session');
      await tester.pumpAndSettle();

      // Enter Description
      final descField = find.widgetWithText(TextField, 'Describe learning experiences, interactive prompts, and child engagement...');
      expect(descField, findsOneWidget);
      await tester.enterText(descField, 'Sensory touch and feel exploration with textured fabrics.');
      await tester.pumpAndSettle();

      // Tap Save Draft
      final saveDraftBtn = find.text('Save Draft');
      await tester.tap(saveDraftBtn);
      await tester.pumpAndSettle();

      // Verify success snackbar
      expect(find.textContaining('Saved as Private Draft'), findsOneWidget);

      // Tab automatically navigated to Recent tab
      expect(find.text('Sensory Discovery Session'), findsWidgets);
    });

    testWidgets('Recent activities list displays details in bottom sheet',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: TeacherAddDailyActivityScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Recent tab
      final recentTab = find.textContaining('Recent');
      await tester.tap(recentTab);
      await tester.pumpAndSettle();

      // Recent activities should be visible
      expect(find.text('Morning Circle & Weather Discovery'), findsWidgets);

      // Tap details button
      final infoButtons = find.byTooltip('View Activity Details');
      expect(infoButtons, findsWidgets);
      await tester.tap(infoButtons.first);
      await tester.pumpAndSettle();

      // Details bottom sheet
      final closeBtn = find.text('Close Details');
      expect(closeBtn, findsOneWidget);
      await tester.ensureVisible(closeBtn);
      await tester.pumpAndSettle();
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();

      expect(find.text('Close Details'), findsNothing);
    });
  });
}
