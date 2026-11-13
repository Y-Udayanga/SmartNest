import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/models/child_observation_model.dart';
import 'package:smartnest/features/development/data/models/development_models.dart';
import 'package:smartnest/features/development/data/repositories/development_repository.dart';
import 'package:smartnest/features/development/presentation/screens/development_category_detail_screen.dart';
import 'package:smartnest/features/development/presentation/screens/development_observation_history_screen.dart';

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

  group('DevelopmentObservationHistoryScreen UI & Features', () {
    testWidgets('Renders Header with title, child name, avatar, and subtitle', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentObservationHistoryScreen(),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Observation History'), findsOneWidget);
      expect(find.text('Amaya Perera'), findsOneWidget);
      expect(find.text('Every little achievement tells a story.'), findsOneWidget);
      expect(find.byKey(const Key('observation_history_back_button')), findsOneWidget);
    });

    testWidgets('Displays Summary Card with observation count, categories, and latest date', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentObservationHistoryScreen(),
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('stat_total_observations')), findsOneWidget);
      expect(find.byKey(const Key('stat_categories_represented')), findsOneWidget);
      expect(find.byKey(const Key('stat_latest_date')), findsOneWidget);
    });

    testWidgets('Live Search filters observations immediately', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentObservationHistoryScreen(),
      ));
      await tester.pumpAndSettle();

      // Search for "Finger Painting"
      final searchField = find.byKey(const Key('observation_search_field'));
      expect(searchField, findsOneWidget);
      await tester.enterText(searchField, 'Finger Painting');
      await tester.pumpAndSettle();

      expect(find.textContaining('Spontaneous Finger Painting'), findsOneWidget);
      expect(find.textContaining('Collaborative Block Tower'), findsNothing);

      // Clear search
      await tester.enterText(searchField, '');
      await tester.pumpAndSettle();
      expect(find.textContaining('Collaborative Block Tower'), findsOneWidget);
    });

    testWidgets('Category chips filter observations correctly', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentObservationHistoryScreen(),
      ));
      await tester.pumpAndSettle();

      // Select Social Interaction category filter
      final socialChip = find.byKey(const Key('category_filter_socialInteraction'));
      expect(socialChip, findsOneWidget);
      await tester.tap(socialChip);
      await tester.pumpAndSettle();

      // Should show Collaborative Block Tower
      expect(find.textContaining('Collaborative Block Tower'), findsOneWidget);
    });

    testWidgets('Indicator and Date Range filters work together', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentObservationHistoryScreen(),
      ));
      await tester.pumpAndSettle();

      // Select "This Week" date filter
      final thisWeekChip = find.byKey(const Key('date_filter_thisWeek'));
      expect(thisWeekChip, findsOneWidget);
      await tester.tap(thisWeekChip);
      await tester.pumpAndSettle();

      // Select "Showing Confidence" indicator filter
      final confidenceChip = find.byKey(const Key('indicator_filter_showingConfidence'));
      await tester.scrollUntilVisible(confidenceChip, 300, scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.right).at(1));
      expect(confidenceChip, findsOneWidget);
      await tester.tap(confidenceChip);
      await tester.pumpAndSettle();

      // Observation count reflects combined filter
      expect(find.byKey(const Key('stat_total_observations')), findsOneWidget);
      expect(find.byKey(const Key('clear_all_filters_button')), findsOneWidget);

      // Tap clear all filters
      await tester.scrollUntilVisible(find.byKey(const Key('clear_all_filters_button')), 300, scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.right).at(1));
      await tester.tap(find.byKey(const Key('clear_all_filters_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('clear_all_filters_button')), findsNothing);
    });

    testWidgets('Tapping observation card opens full Observation Details Bottom Sheet', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentObservationHistoryScreen(),
      ));
      await tester.pumpAndSettle();

      // Tap first timeline card
      final firstCard = find.byKey(const Key('timeline_card_dev_obs_101'));
      expect(firstCard, findsOneWidget);
      await tester.tap(firstCard);
      await tester.pumpAndSettle();

      // Bottom Sheet should open with details
      expect(find.text('Detailed Observation'), findsOneWidget);
      expect(find.textContaining('Amaya Perera'), findsWidgets);
      expect(find.textContaining('Teacher: Ms. Elena Rostova'), findsOneWidget);
      expect(find.text('Family Visible'), findsOneWidget);
      expect(find.textContaining('Indicator: Showing Confidence'), findsOneWidget);
      expect(find.byKey(const Key('detail_sheet_explore_domain_button')), findsOneWidget);
    });

    testWidgets('Privacy filtering: Parent view hides staff notes, Teacher view reveals them', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentObservationHistoryScreen(),
      ));
      await tester.pumpAndSettle();

      // In parent view, private note is hidden
      expect(find.text('Parent View'), findsOneWidget);
      expect(find.textContaining('Teacher Internal Note: Pencil Grip Transition'), findsNothing);

      // Toggle to Teacher View
      final roleButton = find.byKey(const Key('history_role_toggle_button'));
      expect(roleButton, findsOneWidget);
      await tester.tap(roleButton);
      await tester.pumpAndSettle();

      // Now in Teacher View, private note appears with "Staff Only"
      expect(find.text('Teacher View'), findsOneWidget);
      await tester.scrollUntilVisible(find.textContaining('Teacher Internal Note: Pencil Grip Transition'), 400, scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last);
      expect(find.textContaining('Teacher Internal Note: Pencil Grip Transition'), findsOneWidget);
      expect(find.text('Staff Only'), findsWidgets);
    });

    testWidgets('Empty search results display friendly empty state with Clear button', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentObservationHistoryScreen(),
      ));
      await tester.pumpAndSettle();

      // Search for nonexistent term
      final searchField = find.byKey(const Key('observation_search_field'));
      await tester.enterText(searchField, 'xyzNonExistentKeyword123');
      await tester.pumpAndSettle();

      expect(find.text('No Observations Found'), findsOneWidget);
      expect(find.byKey(const Key('empty_state_clear_filters_button')), findsOneWidget);

      // Tap clear button
      await tester.tap(find.byKey(const Key('empty_state_clear_filters_button')));
      await tester.pumpAndSettle();

      expect(find.text('No Observations Found'), findsNothing);
    });

    testWidgets('Child switching preserves separate observation records', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentObservationHistoryScreen(),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Amaya Perera'), findsOneWidget);

      // Switch to Kael Perera (child_2)
      DevelopmentRepository.instance.selectChild('child_2');
      await tester.pumpAndSettle();

      expect(find.text('Kael Perera'), findsOneWidget);
      expect(find.textContaining('Animal Sound Mimicry'), findsOneWidget);
    });
  });
}
