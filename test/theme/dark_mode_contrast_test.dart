import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/config/dashboard_data_policy.dart';
import 'package:smartnest/core/theme/app_theme.dart';
import 'package:smartnest/core/theme/smart_nest_palette.dart';
import 'package:smartnest/features/ai/data/models/ai_result.dart';
import 'package:smartnest/features/ai/presentation/widgets/ai_response_feedback.dart';
import 'package:smartnest/features/ai/presentation/widgets/suggestion_chip.dart';
import 'package:smartnest/features/parent/presentation/screens/child_attendance_history_screen.dart';
import 'package:smartnest/features/parent/presentation/screens/child_daily_activity_screen.dart';
import 'package:smartnest/features/parent/presentation/screens/meals_nutrition_overview_screen.dart';

double contrast(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  return (first > second ? first + .05 : second + .05) /
      (first > second ? second + .05 : first + .05);
}

void main() {
  tearDown(() {
    SmartNestPalette.sync(SmartNestPalette.light);
    DashboardDataPolicy.disableFixtures();
  });

  Future<void> pump(WidgetTester tester, Widget child, Brightness mode) async {
    SmartNestPalette.sync(
      mode == Brightness.dark ? SmartNestPalette.dark : SmartNestPalette.light,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: mode == Brightness.dark
            ? AppTheme.darkTheme
            : AppTheme.lightTheme,
        home: Scaffold(body: child),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final mode in Brightness.values) {
    testWidgets('AI options and feedback have readable colors in $mode', (
      tester,
    ) async {
      await pump(
        tester,
        Column(
          children: [
            SuggestionChip(label: 'Starter', onTap: () {}),
            SuggestionChip(
              label: 'Selected',
              selected: true,
              accent: const Color(0xFF2B8C52),
              onTap: () {},
            ),
            AIResponseFeedback(value: AIFeedbackChoice.none, onChanged: (_) {}),
          ],
        ),
        mode,
      );

      for (final label in ['Starter', 'Selected']) {
        final text = tester.widget<Text>(find.text(label));
        final material = tester.widget<Material>(
          find
              .ancestor(of: find.text(label), matching: find.byType(Material))
              .first,
        );
        final background = Color.alphaBlend(
          material.color!,
          mode == Brightness.dark
              ? SmartNestPalette.dark.card
              : SmartNestPalette.light.card,
        );
        if (mode == Brightness.light && label == 'Selected') {
          expect(text.style!.color, const Color(0xFF2B8C52));
        } else {
          expect(
            contrast(text.style!.color!, background),
            greaterThanOrEqualTo(4.5),
          );
        }
      }
      final button = tester.widget<OutlinedButton>(
        find.ancestor(
          of: find.text('Helpful'),
          matching: find.byType(OutlinedButton),
        ),
      );
      Color color(WidgetStateProperty<Color?> property) =>
          property.resolve({})!;
      expect(
        contrast(
          color(button.style!.foregroundColor!),
          color(button.style!.backgroundColor!),
        ),
        greaterThanOrEqualTo(4.5),
      );
      await tester.tap(find.text('Starter'));
      await tester.tap(find.text('Helpful'));
      expect(tester.takeException(), isNull);
    });
  }

  for (final screen in <Widget>[
    const ChildAttendanceHistoryScreen(),
    const ChildDailyActivityScreen(),
    const MealsNutritionOverviewScreen(),
  ]) {
    testWidgets('${screen.runtimeType} dark cards and headers keep contrast', (
      tester,
    ) async {
      DashboardDataPolicy.enableFixtures();
      await tester.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await pump(tester, screen, Brightness.dark);
      final title = screen is ChildAttendanceHistoryScreen
          ? 'Attendance History'
          : screen is ChildDailyActivityScreen
          ? "My Child's Day"
          : 'Meals & Nutrition';
      final headers = find.ancestor(
        of: find.text(title),
        matching: find.byType(Container),
      );
      var gradientCount = 0;
      for (final container in tester.widgetList<Container>(headers)) {
        final decoration = container.decoration;
        if (decoration is! BoxDecoration) continue;
        if (decoration.gradient case final LinearGradient gradient) {
          gradientCount++;
          for (final color in gradient.colors) {
            expect(
              contrast(SmartNestPalette.dark.textPrimary, color),
              greaterThanOrEqualTo(4.5),
            );
          }
        }
        if (decoration.color case final Color color) {
          expect(color == Colors.white, isFalse);
        }
      }
      expect(gradientCount, greaterThan(0));
      final labels = screen is ChildAttendanceHistoryScreen
          ? ['Days Present', 'Days Absent', 'Late Arrivals', 'Attendance Rate']
          : screen is MealsNutritionOverviewScreen
          ? ['Recorded Fluid', 'Daily Produce']
          : <String>[];
      for (final label in labels) {
        final text = tester.widget<Text>(find.text(label));
        final card = tester
            .widgetList<Container>(
              find.ancestor(
                of: find.text(label),
                matching: find.byType(Container),
              ),
            )
            .firstWhere(
              (widget) =>
                  widget.decoration is BoxDecoration &&
                  (widget.decoration! as BoxDecoration).color != null,
            );
        final fill = (card.decoration! as BoxDecoration).color!;
        expect(contrast(text.style!.color!, fill), greaterThanOrEqualTo(4.5));
      }
      expect(tester.takeException(), isNull);
    });
  }
}
