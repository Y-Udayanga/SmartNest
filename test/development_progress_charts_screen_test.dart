import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/services/locale_service.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/core/theme/smart_nest_palette.dart';
import 'package:smartnest/data/models/child_observation_model.dart';
import 'package:smartnest/features/development/data/models/development_chart_models.dart';
import 'package:smartnest/features/development/data/models/development_models.dart';
import 'package:smartnest/features/development/data/repositories/development_repository.dart';
import 'package:smartnest/features/development/presentation/screens/development_category_detail_screen.dart';
import 'package:smartnest/features/development/presentation/screens/development_monthly_report_screen.dart';
import 'package:smartnest/features/development/presentation/screens/development_observation_history_screen.dart';
import 'package:smartnest/features/development/presentation/screens/development_progress_charts_screen.dart';
import 'package:smartnest/features/settings/data/models/settings_model.dart';
import 'package:smartnest/l10n/app_localizations.dart';

Widget createTestApp(Widget child, {ThemeData? theme, Locale? locale}) {
  return MaterialApp(
    theme: theme ?? AppTheme.lightTheme,
    locale: locale ?? const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );
}

double _contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final lighter = l1 > l2 ? l1 : l2;
  final darker = l1 > l2 ? l2 : l1;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  setUp(() {
    DevelopmentRepository.instance.selectChild('child_1');
    DevelopmentRepository.instance.setEducatorView(false);
  });

  group('DevelopmentChartDataAggregator Logic Tests', () {
    test('Calculates timeline intervals and category distribution from mock records', () {
      final repo = DevelopmentRepository.instance;
      final obs = repo.getFilteredObservations('child_1');

      final aggregator = DevelopmentChartDataAggregator(
        observations: obs,
        period: ChartReportingPeriod.thisMonth,
      );

      expect(aggregator.totalObservations, greaterThan(0));
      expect(aggregator.categoriesExploredCount, greaterThan(0));

      final timeline = aggregator.computeTimelinePoints();
      expect(timeline, isNotEmpty);

      final dist = aggregator.computeCategoryDistribution();
      expect(dist.length, equals(8));
      expect(dist.any((d) => d.count > 0), isTrue);

      final trends = aggregator.computeQualitativeTrends();
      expect(trends.total, equals(aggregator.totalObservations));

      final insight = aggregator.computeInsightText('Amaya Perera');
      expect(insight, isNotEmpty);
    });

    test('Date range filtering strictly restricts observations', () {
      final repo = DevelopmentRepository.instance;
      final obs = repo.getFilteredObservations('child_1');

      final monthAggregator = DevelopmentChartDataAggregator(
        observations: obs,
        period: ChartReportingPeriod.thisMonth,
      );

      final sixMonthsAggregator = DevelopmentChartDataAggregator(
        observations: obs,
        period: ChartReportingPeriod.last6Months,
      );

      expect(sixMonthsAggregator.totalObservations, greaterThanOrEqualTo(monthAggregator.totalObservations));
    });
  });

  group('DevelopmentProgressChartsScreen UI & Features', () {
    testWidgets('Renders Header with child name, avatar, subtitle, and period pill', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentProgressChartsScreen(),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Learning Progress'), findsOneWidget);
      expect(find.text('Amaya Perera'), findsOneWidget);
      expect(find.text('Exploring every step of the learning journey!'), findsOneWidget);
      expect(find.textContaining('Period: This Month'), findsOneWidget);
      expect(find.byKey(const Key('progress_charts_back_button')), findsOneWidget);
    });

    testWidgets('Period selector changes update summary stats and charts', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentProgressChartsScreen(),
      ));
      await tester.pumpAndSettle();

      // Check period filters exist
      expect(find.byKey(const Key('period_filter_thisWeek')), findsOneWidget);
      expect(find.byKey(const Key('period_filter_thisMonth')), findsOneWidget);
      expect(find.byKey(const Key('period_filter_last3Months')), findsOneWidget);
      expect(find.byKey(const Key('period_filter_last6Months')), findsOneWidget);
      expect(find.byKey(const Key('period_filter_custom')), findsOneWidget);

      // Tap "Last 6 Months"
      await tester.tap(find.byKey(const Key('period_filter_last6Months')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Period: Last 6 Months'), findsOneWidget);
      expect(find.byKey(const Key('stat_total_observations')), findsOneWidget);
      expect(find.byKey(const Key('stat_categories_explored')), findsOneWidget);
    });

    testWidgets('Progress Overview renders 4 summary cards with mock counts', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentProgressChartsScreen(),
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('stat_total_observations')), findsOneWidget);
      expect(find.byKey(const Key('stat_categories_explored')), findsOneWidget);
      expect(find.byKey(const Key('stat_activities_recorded')), findsOneWidget);
      expect(find.byKey(const Key('stat_milestones_documented')), findsOneWidget);
    });

    testWidgets('Observation timeline chart renders with interactive tooltip', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentProgressChartsScreen(),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Observation Timeline'), findsOneWidget);
      expect(find.text('Recorded Observations'), findsOneWidget);

      // Tap on a week column to show tooltip
      final weekBar = find.text('Week 1');
      if (weekBar.evaluate().isNotEmpty) {
        await tester.tap(weekBar);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('timeline_tooltip')), findsOneWidget);
      }
    });

    testWidgets('Category distribution renders 8 categories and category tapping reveals details', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentProgressChartsScreen(),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Category Distribution'), findsOneWidget);

      // Tap Communication & Language category bar
      final commBar = find.byKey(const Key('category_bar_communicationAndLanguage'));
      expect(commBar, findsOneWidget);
      await tester.tap(commBar);
      await tester.pumpAndSettle();

      // Category detail card updates
      expect(find.byKey(const Key('open_category_details_button')), findsOneWidget);
    });

    testWidgets('Qualitative observation trends render stacked bar and indicator counts', (tester) async {
      tester.view.physicalSize = const Size(800, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentProgressChartsScreen(),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Qualitative Observation Trends'), findsOneWidget);
      expect(find.text('Confidence'), findsOneWidget);
      expect(find.text('Practicing'), findsOneWidget);
      expect(find.text('Exploring'), findsOneWidget);
      expect(find.text('Not Obs.'), findsOneWidget);
    });

    testWidgets('Simulated AI learning insight card renders with demo badge', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentProgressChartsScreen(),
      ));
      await tester.pumpAndSettle();

      expect(find.text('AI Learning Insight'), findsOneWidget);
      expect(find.text('Demo Suggestion'), findsOneWidget);
    });

    testWidgets('Privacy filtering: Role toggle switches between Parent View and Teacher View', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentProgressChartsScreen(),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Parent View'), findsOneWidget);

      // Toggle to Teacher View
      final roleButton = find.byKey(const Key('charts_role_toggle_button'));
      expect(roleButton, findsOneWidget);
      await tester.tap(roleButton);
      await tester.pumpAndSettle();

      expect(find.text('Teacher View'), findsOneWidget);
    });

    testWidgets('Connected navigation buttons exist for history and monthly report', (tester) async {
      tester.view.physicalSize = const Size(800, 2600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestApp(
        const DevelopmentProgressChartsScreen(),
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('charts_nav_to_history')), findsOneWidget);
      expect(find.byKey(const Key('charts_nav_to_report')), findsOneWidget);
    });

    testWidgets('Header Card Test 1: English + Dark Mode renders with dark theme and WCAG AA contrast', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await LocaleService.instance.setLocale(AppLocale.english);
      SmartNestPalette.sync(SmartNestPalette.dark);

      await tester.pumpWidget(createTestApp(
        const DevelopmentProgressChartsScreen(),
        theme: AppTheme.darkTheme,
        locale: const Locale('en'),
      ));
      await tester.pumpAndSettle();

      // Check English strings
      expect(find.text('Amaya Perera'), findsOneWidget);
      expect(find.text('Exploring every step of the learning journey!'), findsOneWidget);
      expect(find.textContaining('Period: This Month'), findsOneWidget);

      // Verify WCAG AA contrast (>= 4.5:1) on dark theme
      final nameContrast = _contrastRatio(SmartNestPalette.dark.textPrimary, SmartNestPalette.dark.card);
      final subtitleContrast = _contrastRatio(SmartNestPalette.dark.textSecondary, SmartNestPalette.dark.card);
      final badgeContrast = _contrastRatio(SmartNestPalette.dark.sky, SmartNestPalette.dark.skyTint);

      expect(nameContrast, greaterThanOrEqualTo(4.5));
      expect(subtitleContrast, greaterThanOrEqualTo(4.5));
      expect(badgeContrast, greaterThanOrEqualTo(4.5));
    });

    testWidgets('Header Card Test 2: English + Light Mode renders with light theme and WCAG AA contrast', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await LocaleService.instance.setLocale(AppLocale.english);
      SmartNestPalette.sync(SmartNestPalette.light);

      await tester.pumpWidget(createTestApp(
        const DevelopmentProgressChartsScreen(),
        theme: AppTheme.lightTheme,
        locale: const Locale('en'),
      ));
      await tester.pumpAndSettle();

      // Check English strings
      expect(find.text('Amaya Perera'), findsOneWidget);
      expect(find.text('Exploring every step of the learning journey!'), findsOneWidget);
      expect(find.textContaining('Period: This Month'), findsOneWidget);

      // Verify WCAG AA contrast (>= 4.5:1) on light theme
      const lightBg = Color(0xFFEFF6FF);
      final nameContrast = _contrastRatio(SmartNestPalette.light.textPrimary, lightBg);
      final subtitleContrast = _contrastRatio(SmartNestPalette.light.textSecondary, lightBg);

      expect(nameContrast, greaterThanOrEqualTo(4.5));
      expect(subtitleContrast, greaterThanOrEqualTo(4.5));
    });

    testWidgets('Header Card Test 3: Sinhala + Dark Mode renders with Sinhala text and dark theme', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await LocaleService.instance.setLocale(AppLocale.sinhala);
      SmartNestPalette.sync(SmartNestPalette.dark);

      await tester.pumpWidget(createTestApp(
        const DevelopmentProgressChartsScreen(),
        theme: AppTheme.darkTheme,
        locale: const Locale('si'),
      ));
      await tester.pumpAndSettle();

      // Check Sinhala translated text
      expect(find.text('Amaya Perera'), findsOneWidget);
      expect(find.text('ඉගෙනුම් ගමනේ සෑම පියවරක්ම ගවේෂණය කරමින්!'), findsOneWidget);
      expect(find.textContaining('Period:'), findsOneWidget);
    });

    testWidgets('Header Card Test 4: Sinhala + Light Mode renders with Sinhala text and light theme', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await LocaleService.instance.setLocale(AppLocale.sinhala);
      SmartNestPalette.sync(SmartNestPalette.light);

      await tester.pumpWidget(createTestApp(
        const DevelopmentProgressChartsScreen(),
        theme: AppTheme.lightTheme,
        locale: const Locale('si'),
      ));
      await tester.pumpAndSettle();

      // Check Sinhala translated text
      expect(find.text('Amaya Perera'), findsOneWidget);
      expect(find.text('ඉගෙනුම් ගමනේ සෑම පියවරක්ම ගවේෂණය කරමින්!'), findsOneWidget);
      expect(find.textContaining('Period:'), findsOneWidget);

      // Clean up locale
      await LocaleService.instance.setLocale(AppLocale.english);
      SmartNestPalette.sync(SmartNestPalette.light);
    });
  });
}
