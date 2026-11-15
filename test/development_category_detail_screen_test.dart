import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/child_observation_model.dart';
import 'package:smartnest/features/development/data/models/development_models.dart';
import 'package:smartnest/features/development/data/repositories/development_repository.dart';
import 'package:smartnest/features/development/presentation/screens/development_category_detail_screen.dart';
import 'package:smartnest/features/development/presentation/screens/development_observation_history_screen.dart';
import 'package:smartnest/features/development/presentation/screens/development_progress_charts_screen.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_home_activity_suggestions_screen.dart';

Widget createTestApp(Widget child) {
  return MaterialApp(
    home: child,
  );
}

void main() {
  setUp(() {
    DevelopmentRepository.instance.selectChild('child_1');
    DevelopmentRepository.instance.setEducatorView(false);
  });

  group('DevelopmentCategoryDetailScreen Repository Logic', () {
    test('All 8 categories return valid classroom activities and home suggestions', () {
      final repo = DevelopmentRepository.instance;
      for (final cat in DevelopmentCategoryType.values) {
        final activities = repo.getCategoryClassroomActivities(cat);
        expect(activities, isNotEmpty, reason: '${cat.name} should have classroom activities');
        expect(activities.first.title, isNotEmpty);
        expect(activities.first.duration, isNotEmpty);
        expect(activities.first.learningFocus, isNotEmpty);

        final homeSuggestions = repo.getCategoryHomeSuggestions(cat);
        expect(homeSuggestions, isNotEmpty, reason: '${cat.name} should have home suggestions');
        expect(homeSuggestions.first.title, isNotEmpty);
        expect(homeSuggestions.first.materials, isNotEmpty);
        expect(homeSuggestions.first.instructions, isNotEmpty);

        final teacherFeedback = repo.getTeacherFeedback('child_1', cat);
        expect(teacherFeedback.teacherName, isNotEmpty);
        expect(teacherFeedback.parentVisibleSummary, isNotEmpty);
        expect(teacherFeedback.educatorReflection, isNotEmpty);
      }
    });

    test('Date filtering logic accurately separates observations by time period', () {
      final repo = DevelopmentRepository.instance;
      const cat = DevelopmentCategoryType.communicationAndLanguage;

      final allObs = repo.getCategoryFilteredObservations(
        'child_1',
        cat,
        dateFilter: DateFilterOption.allRecords,
      );
      final weekObs = repo.getCategoryFilteredObservations(
        'child_1',
        cat,
        dateFilter: DateFilterOption.thisWeek,
      );
      final monthObs = repo.getCategoryFilteredObservations(
        'child_1',
        cat,
        dateFilter: DateFilterOption.thisMonth,
      );
      final prevMonthObs = repo.getCategoryFilteredObservations(
        'child_1',
        cat,
        dateFilter: DateFilterOption.previousMonth,
      );

      expect(allObs.length, greaterThanOrEqualTo(weekObs.length));
      expect(allObs.length, greaterThanOrEqualTo(monthObs.length));
      expect(allObs.length, greaterThanOrEqualTo(prevMonthObs.length));
    });

    test('Category overview stats accurately reflect mock records', () {
      final repo = DevelopmentRepository.instance;
      const cat = DevelopmentCategoryType.creativityAndImagination;

      final stats = repo.getCategoryOverviewStats('child_1', cat);
      expect(stats['observationCount'], greaterThan(0));
      expect(stats['activityCount'], greaterThan(0));
      expect(stats['latestDate'], isNotNull);
      expect(stats['latestIndicator'], isA<LearningObservationIndicator>());
    });

    test('Parent visibility rule hides private staff notes in parent view', () {
      final repo = DevelopmentRepository.instance;
      const cat = DevelopmentCategoryType.physicalAndMotor;

      // In parent mode
      repo.setEducatorView(false);
      final parentVisibleObs = repo.getCategoryFilteredObservations('child_1', cat);
      expect(parentVisibleObs.any((o) => !o.isParentVisible), isFalse);

      // In educator mode
      repo.setEducatorView(true);
      final educatorObs = repo.getCategoryFilteredObservations('child_1', cat);
      expect(educatorObs.length, greaterThanOrEqualTo(parentVisibleObs.length));
    });
  });

  group('DevelopmentCategoryDetailScreen UI & Interaction Tests', () {
    testWidgets('Renders Category Header with name, description, child info, and tabs', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentCategoryDetailScreen(
          initialCategory: DevelopmentCategoryType.communicationAndLanguage,
        ),
      ));
      await tester.pumpAndSettle();

      // Category Name
      expect(find.text('Communication & Language'), findsWidgets);

      // Child Info
      expect(find.textContaining('Amaya Perera'), findsOneWidget);

      // Parent-friendly description without diagnostic jargon
      expect(
        find.textContaining('Exploring words, listening, storytelling'),
        findsOneWidget,
      );

      // Horizontal Category Tabs
      expect(find.byKey(const Key('category_tab_communicationAndLanguage')), findsOneWidget);
      expect(find.byKey(const Key('category_tab_socialInteraction')), findsOneWidget);
      await tester.scrollUntilVisible(find.byKey(const Key('category_tab_creativityAndImagination')), 250, scrollable: find.byType(Scrollable).first);
      expect(find.byKey(const Key('category_tab_creativityAndImagination')), findsOneWidget);
    });

    testWidgets('Switching category tabs dynamically updates content and preserves child context', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentCategoryDetailScreen(
          initialCategory: DevelopmentCategoryType.communicationAndLanguage,
        ),
      ));
      await tester.pumpAndSettle();

      // Switch to Creativity & Imagination tab
      final creativityTab = find.byKey(const Key('category_tab_creativityAndImagination'));
      await tester.scrollUntilVisible(creativityTab, 250, scrollable: find.byType(Scrollable).first);
      expect(creativityTab, findsOneWidget);
      await tester.tap(creativityTab);
      await tester.pumpAndSettle();

      // Verify category updated
      expect(find.text('Creativity & Imagination'), findsWidgets);
      expect(find.textContaining('Expressing ideas through art'), findsOneWidget);

      // Verify child context preserved
      expect(find.textContaining('Amaya Perera'), findsOneWidget);
    });

    testWidgets('Date filter chips update observation records and overview statistics', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentCategoryDetailScreen(
          initialCategory: DevelopmentCategoryType.communicationAndLanguage,
        ),
      ));
      await tester.pumpAndSettle();

      // Verify date filter options exist
      expect(find.byKey(const Key('date_filter_allRecords')), findsOneWidget);
      expect(find.byKey(const Key('date_filter_thisWeek')), findsOneWidget);
      expect(find.byKey(const Key('date_filter_thisMonth')), findsOneWidget);
      expect(find.byKey(const Key('date_filter_previousMonth')), findsOneWidget);

      // Tap "This Week" filter
      await tester.tap(find.byKey(const Key('date_filter_thisWeek')));
      await tester.pumpAndSettle();

      // Overview card displays updated filter
      expect(find.byKey(const Key('stat_recorded_observations')), findsOneWidget);
      expect(find.byKey(const Key('stat_classroom_activities')), findsOneWidget);
    });

    testWidgets('Qualitative learning indicators guide expands and displays all 4 indicators', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentCategoryDetailScreen(
          initialCategory: DevelopmentCategoryType.communicationAndLanguage,
        ),
      ));
      await tester.pumpAndSettle();

      final guideTile = find.byKey(const Key('qualitative_indicators_guide_tile'));
      expect(guideTile, findsOneWidget);

      // Expand guide
      await tester.tap(guideTile);
      await tester.pumpAndSettle();

      // Verify all 4 indicators are present and explained
      expect(find.text('Exploring'), findsWidgets);
      expect(find.text('Practicing'), findsWidgets);
      expect(find.text('Showing Confidence'), findsWidgets);
      expect(find.text('Not Observed'), findsWidgets);
      expect(find.textContaining('SmartNest observations celebrate'), findsOneWidget);
    });

    testWidgets('Displays classroom activity examples and home learning ideas', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentCategoryDetailScreen(
          initialCategory: DevelopmentCategoryType.communicationAndLanguage,
        ),
      ));
      await tester.pumpAndSettle();

      // Classroom activity examples
      await tester.scrollUntilVisible(find.textContaining('Classroom Activity Examples'), 400, scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first);
      expect(find.textContaining('Classroom Activity Examples'), findsOneWidget);

      // Home learning ideas
      await tester.scrollUntilVisible(find.byKey(const Key('open_home_activities_button')), 400, scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first);
      expect(find.textContaining('Home Learning Ideas'), findsOneWidget);
      expect(find.textContaining('Materials:'), findsWidgets);
      expect(find.byKey(const Key('open_home_activities_button')), findsOneWidget);
    });

    testWidgets('Teacher feedback card displays summary and respects role visibility', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentCategoryDetailScreen(
          initialCategory: DevelopmentCategoryType.communicationAndLanguage,
        ),
      ));
      await tester.pumpAndSettle();

      // Teacher Feedback Title & Family Summary
      expect(find.text('Teacher Feedback & Reflections'), findsOneWidget);
      expect(find.text('Family Summary'), findsOneWidget);

      // Toggle role to Educator View
      final roleButton = find.byKey(const Key('category_role_toggle_button'));
      expect(roleButton, findsOneWidget);
      await tester.tap(roleButton);
      await tester.pumpAndSettle();

      // Should now show Educator View / Staff Note
      expect(find.text('Educator View'), findsOneWidget);
      expect(find.text('Staff Note'), findsOneWidget);
    });

    testWidgets('Empty filter state displays informative message and reset button', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Switch to child_3 (Liam) and Independence (has 0 records)
      DevelopmentRepository.instance.selectChild('child_3');

      await tester.pumpWidget(createTestApp(
        const DevelopmentCategoryDetailScreen(
          initialCategory: DevelopmentCategoryType.independence,
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.textContaining('No Observations'), findsOneWidget);
      expect(find.byKey(const Key('reset_date_filter_button')), findsOneWidget);
    });

    testWidgets('Quick navigation buttons exist for connected screens', (tester) async {
      tester.view.physicalSize = const Size(800, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentCategoryDetailScreen(
          initialCategory: DevelopmentCategoryType.communicationAndLanguage,
        ),
      ));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.byKey(const Key('nav_to_observation_history')), 400, scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first);
      expect(find.byKey(const Key('nav_to_observation_history')), findsOneWidget);
      expect(find.byKey(const Key('nav_to_progress_charts')), findsOneWidget);
    });
  });
}
