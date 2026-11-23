import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/development/data/models/development_models.dart';
import 'package:smartnest/features/development/data/repositories/development_repository.dart';
import 'package:smartnest/features/development/presentation/screens/child_development_dashboard_screen.dart';
import 'package:smartnest/features/development/presentation/screens/development_category_detail_screen.dart';
import 'package:smartnest/features/development/presentation/screens/development_growth_passport_screen.dart';
import 'package:smartnest/features/development/presentation/screens/development_monthly_report_screen.dart';
import 'package:smartnest/features/development/presentation/screens/development_observation_history_screen.dart';
import 'package:smartnest/features/development/presentation/screens/development_progress_charts_screen.dart';

Widget createTestApp(Widget child) {
  return MaterialApp(
    home: child,
  );
}

void main() {
  setUp(() {
    // Reset to child_1 (Amaya Perera) and parent view
    DevelopmentRepository.instance.selectChild('child_1');
    DevelopmentRepository.instance.setEducatorView(false);
  });

  group('DevelopmentRepository Data & Privacy Logic', () {
    test('Initializes with default children and Amaya Perera selected', () {
      final repo = DevelopmentRepository.instance;
      expect(repo.children.length, greaterThanOrEqualTo(2));
      expect(repo.selectedChildId, 'child_1');
      expect(repo.currentChild.name, 'Amaya Perera');
    });

    test('Child switching updates currentChild and statistics correctly', () {
      final repo = DevelopmentRepository.instance;

      // Amaya stats
      final amayaStats = repo.getSummaryStats('child_1');
      expect(amayaStats.categoriesExplored, greaterThan(0));
      expect(amayaStats.learningActivitiesRecorded, greaterThan(0));

      // Switch to Kael
      repo.selectChild('child_2');
      expect(repo.selectedChildId, 'child_2');
      expect(repo.currentChild.name, 'Kael Perera');

      final kaelStats = repo.getSummaryStats('child_2');
      expect(kaelStats, isNotNull);
    });

    test('Privacy filtering: Parent view hides teacher-private observations', () {
      final repo = DevelopmentRepository.instance;

      // Parent View: private observations must be filtered out
      final parentObs = repo.getFilteredObservations('child_1', parentOnly: true);
      for (final obs in parentObs) {
        expect(obs.isParentVisible, isTrue,
            reason: 'Observation ${obs.id} must be parent visible in parent view');
      }

      // Educator View: private observations must be included
      final educatorObs = repo.getFilteredObservations('child_1', parentOnly: false);
      final hasPrivate = educatorObs.any((o) => !o.isParentVisible);
      expect(hasPrivate, isTrue,
          reason: 'Educator view should include private teacher observations');
      expect(educatorObs.length, greaterThan(parentObs.length));
    });

    test('Category summaries are computed for all 8 development domains', () {
      final repo = DevelopmentRepository.instance;
      final summaries = repo.getCategorySummaries('child_1');

      expect(summaries.length, 8);
      final domainNames = summaries.map((s) => s.name).toSet();
      expect(domainNames.contains('Communication & Language'), isTrue);
      expect(domainNames.contains('Social Interaction'), isTrue);
      expect(domainNames.contains('Emotional Expression'), isTrue);
      expect(domainNames.contains('Physical & Motor Activities'), isTrue);
      expect(domainNames.contains('Cognitive Exploration'), isTrue);
      expect(domainNames.contains('Creativity & Imagination'), isTrue);
      expect(domainNames.contains('Independence'), isTrue);
      expect(domainNames.contains('Early Literacy & Numeracy'), isTrue);
    });

    test('Growth Passport entries exist with celebratory keepsake milestones', () {
      final repo = DevelopmentRepository.instance;
      final entries = repo.getPassportEntries('child_1');
      expect(entries.isNotEmpty, isTrue);

      final amayaEntry = entries.firstWhere((e) => e.quoteOrMilestone.contains('Amaya shared a story'));
      expect(amayaEntry, isNotNull);
      expect(amayaEntry.category, DevelopmentCategoryType.communicationAndLanguage);
    });

    test('SmartNest AI learning insight provides demo recommendation', () {
      final repo = DevelopmentRepository.instance;
      final insight = repo.getAiInsight('child_1');
      expect(insight.isDemo, isTrue);
      expect(insight.headline.isNotEmpty, isTrue);
      expect(insight.homeFollowUpSuggestion.isNotEmpty, isTrue);
    });
  });

  group('Child Development Dashboard Screen UI & Interactions', () {
    testWidgets('Renders dashboard header, overview stats, and all sections', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestApp(const ChildDevelopmentDashboardScreen()));
      await tester.pumpAndSettle();

      // 1. Header
      expect(find.text('My Learning Journey'), findsOneWidget);
      expect(find.text('Amaya Perera'), findsOneWidget);
      expect(find.textContaining('4 yrs'), findsOneWidget);
      expect(find.text('Little Explorers'), findsOneWidget);

      // 3. Learning Overview (No overall score displayed!)
      expect(find.text('Learning Overview'), findsOneWidget);
      expect(find.text('Observations'), findsOneWidget);
      expect(find.text('Learning Activities'), findsOneWidget);
      expect(find.text('Recent Milestones'), findsOneWidget);
      expect(find.text('Categories'), findsOneWidget);

      // Verify no numerical score / grade is displayed
      expect(find.textContaining('Overall Developmental Score'), findsNothing);
      expect(find.textContaining('Grade:'), findsNothing);

      // 4. Development Categories
      expect(find.text('Development Categories'), findsOneWidget);
      expect(find.text('Communication & Language'), findsWidgets);
      expect(find.text('Social Interaction'), findsWidgets);
      expect(find.text('Physical & Motor Activities'), findsWidgets);
      expect(find.text('Creativity & Imagination'), findsWidgets);

      // 6. Learning Highlights Carousel
      expect(find.text('Learning Highlights'), findsOneWidget);

      // 7. Growth Passport Preview
      expect(find.text('Growth Passport'), findsWidgets);

      // 8. SmartNest AI Learning Insight Card
      expect(find.text('SmartNest AI Insight'), findsOneWidget);
      expect(find.text('Demo Suggestion'), findsOneWidget);

      // 9. Quick Navigation
      expect(find.text('Quick Navigation'), findsOneWidget);
      expect(find.text('Category Details'), findsOneWidget);
      expect(find.text('Observation History'), findsOneWidget);
      expect(find.text('Progress Charts'), findsOneWidget);
      expect(find.text('Monthly Report'), findsOneWidget);
    });

    testWidgets('Child switching updates dashboard information and records', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestApp(const ChildDevelopmentDashboardScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Amaya Perera'), findsOneWidget);

      // Tap on Child Info card to open Child Switcher Sheet
      await tester.tap(find.text('Amaya Perera'));
      await tester.pumpAndSettle();

      expect(find.text('Select Child Profile'), findsOneWidget);
      expect(find.byKey(const Key('child_option_child_2')), findsOneWidget);

      // Select Kael Perera
      await tester.tap(find.byKey(const Key('child_option_child_2')));
      await tester.pumpAndSettle();

      // Verify header updated to Kael
      expect(find.text('Kael Perera'), findsOneWidget);
      expect(find.text('Tiny Sprouts'), findsOneWidget);
      expect(DevelopmentRepository.instance.selectedChildId, 'child_2');
    });

    testWidgets('Role view toggle switches between Parent View and Teacher View', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestApp(const ChildDevelopmentDashboardScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Parent View'), findsOneWidget);

      // Tap role toggle pill
      await tester.tap(find.text('Parent View'));
      await tester.pumpAndSettle();

      expect(find.text('Teacher View'), findsOneWidget);
      expect(DevelopmentRepository.instance.isEducatorView, isTrue);

      // Tap again to toggle back
      await tester.tap(find.text('Teacher View'));
      await tester.pumpAndSettle();

      expect(find.text('Parent View'), findsOneWidget);
      expect(DevelopmentRepository.instance.isEducatorView, isFalse);
    });

    testWidgets('Quick Navigation navigates to all 5 connected screens', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestApp(const ChildDevelopmentDashboardScreen()));
      await tester.pumpAndSettle();

      // 1. Navigate to Category Details
      await tester.tap(find.byKey(const Key('quick_nav_categories')));
      await tester.pumpAndSettle();
      expect(find.byType(DevelopmentCategoryDetailScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(DevelopmentCategoryDetailScreen))).pop();
      await tester.pumpAndSettle();

      // 2. Navigate to Observation History
      await tester.tap(find.byKey(const Key('quick_nav_history')));
      await tester.pumpAndSettle();
      expect(find.byType(DevelopmentObservationHistoryScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(DevelopmentObservationHistoryScreen))).pop();
      await tester.pumpAndSettle();

      // 3. Navigate to Progress Charts
      await tester.tap(find.byKey(const Key('quick_nav_charts')));
      await tester.pumpAndSettle();
      expect(find.byType(DevelopmentProgressChartsScreen), findsOneWidget);
      expect(find.text('Learning Progress'), findsOneWidget);
      Navigator.of(tester.element(find.byType(DevelopmentProgressChartsScreen))).pop();
      await tester.pumpAndSettle();

      // 4. Navigate to Growth Passport
      await tester.tap(find.byKey(const Key('quick_nav_passport')));
      await tester.pumpAndSettle();
      expect(find.byType(DevelopmentGrowthPassportScreen), findsOneWidget);
      expect(find.text('SMARTNEST PRESCHOOL'), findsOneWidget);
      Navigator.of(tester.element(find.byType(DevelopmentGrowthPassportScreen))).pop();
      await tester.pumpAndSettle();

      // 5. Navigate to Monthly Report
      await tester.tap(find.byKey(const Key('quick_nav_report')));
      await tester.pumpAndSettle();
      expect(find.byType(DevelopmentMonthlyReportScreen), findsOneWidget);
      expect(find.text('Monthly Learning Report'), findsOneWidget);
      Navigator.of(tester.element(find.byType(DevelopmentMonthlyReportScreen))).pop();
      await tester.pumpAndSettle();
    });

    testWidgets('Tapping Category card navigates to Category Details screen', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestApp(const ChildDevelopmentDashboardScreen()));
      await tester.pumpAndSettle();

      // Scroll down to category grid using drag
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -600));
      await tester.pumpAndSettle();

      final categoryCard = find.byKey(const Key('category_card_creativityAndImagination'));
      await tester.tap(categoryCard);
      await tester.pumpAndSettle();

      expect(find.byType(DevelopmentCategoryDetailScreen), findsOneWidget);
      expect(find.text('Creativity & Imagination'), findsWidgets);
    });

    testWidgets('Tapping View All Observations navigates to History screen', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestApp(const ChildDevelopmentDashboardScreen()));
      await tester.pumpAndSettle();

      final scrollable = find.byType(Scrollable).first;
      final viewAllBtn = find.byKey(const Key('btn_view_all_observations'));
      await tester.scrollUntilVisible(viewAllBtn, 300, scrollable: scrollable);
      await tester.pumpAndSettle();

      await tester.tap(viewAllBtn);
      await tester.pumpAndSettle();

      expect(find.byType(DevelopmentObservationHistoryScreen), findsOneWidget);
      expect(find.text('Observation History'), findsOneWidget);
    });

    testWidgets('Observation search filters results and displays empty state when not found', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestApp(const DevelopmentObservationHistoryScreen()));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('observation_search_field')), findsOneWidget);

      // Search for non-existent keyword
      await tester.enterText(find.byKey(const Key('observation_search_field')), 'nonexistentqueryxyz');
      await tester.pumpAndSettle();

      expect(find.text('No Observations Found'), findsOneWidget);
      expect(find.byKey(const Key('empty_state_clear_filters_button')), findsOneWidget);

      // Clear search
      await tester.tap(find.byKey(const Key('empty_state_clear_filters_button')));
      await tester.pumpAndSettle();

      expect(find.text('No Observations Found'), findsNothing);
    });

    testWidgets('Responsive Layout renders cleanly across small and tablet dimensions without overflow', (tester) async {
      // 1. Small phone (360 x 640)
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(createTestApp(const ChildDevelopmentDashboardScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 2. Medium phone (412 x 915)
      tester.view.physicalSize = const Size(412, 915);
      await tester.pumpWidget(createTestApp(const ChildDevelopmentDashboardScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 3. Tablet (800 x 1280)
      tester.view.physicalSize = const Size(800, 1280);
      await tester.pumpWidget(createTestApp(const ChildDevelopmentDashboardScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      tester.view.resetPhysicalSize();
    });
  });
}
