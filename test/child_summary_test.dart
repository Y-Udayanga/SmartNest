import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/mock/mock_parent_data.dart';
import 'package:smartnest/data/models/child_summary_model.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_child_summary_screen.dart';

void main() {
  group('Child Summary Models and Mock Data Tests', () {
    final repo = MockParentRepository.instance;

    test('PeriodSummaryStats calculates percentage correctly', () {
      const stats = PeriodSummaryStats(
        period: 'This Month',
        daysAttended: 18,
        totalPossibleDays: 20,
        activitiesCount: 26,
        mealsRecorded: 38,
        homeActivitiesCount: 7,
        upcomingEventsCount: 3,
        attendanceRate: 90.0,
      );

      expect(stats.attendanceRatePercentage, '90%');
      expect(stats.daysAttended, 18);
      expect(stats.totalPossibleDays, 20);
    });

    test('getChildSummaryStats returns consistent stats across reporting periods', () {
      final thisWeek = repo.getChildSummaryStats('child_1', 'This Week');
      final thisMonth = repo.getChildSummaryStats('child_1', 'This Month');
      final prevMonth = repo.getChildSummaryStats('child_1', 'Previous Month');

      expect(thisWeek.period, 'This Week');
      expect(thisWeek.daysAttended, greaterThan(0));
      expect(thisWeek.totalPossibleDays, 5);

      expect(thisMonth.period, 'This Month');
      expect(thisMonth.daysAttended, greaterThan(0));
      expect(thisMonth.activitiesCount, greaterThan(thisWeek.activitiesCount));

      expect(prevMonth.period, 'Previous Month');
      expect(prevMonth.daysAttended, greaterThan(0));
    });

    test('getDevelopmentMilestones returns 6 non-clinical learning areas', () {
      final milestones = repo.getDevelopmentMilestones('child_1');

      expect(milestones.length, 6);
      final domains = milestones.map((m) => m.domain).toList();
      expect(domains, contains('Communication'));
      expect(domains, contains('Creativity'));
      expect(domains, contains('Social Interaction'));
      expect(domains, contains('Motor Skills'));
      expect(domains, contains('Early Numeracy'));
      expect(domains, contains('Problem-Solving'));

      for (final m in milestones) {
        expect(['Showing Confidence', 'Practicing', 'Exploring'], contains(m.levelLabel));
        expect(m.progressRatio, inInclusiveRange(0.0, 1.0));
      }
    });

    test('getTeacherJourneyFeedback returns encouraging strengths-based feedback', () {
      final feedback = repo.getTeacherJourneyFeedback('child_1', 'This Month');

      expect(feedback.teacherName, 'Ms. Nethmi');
      expect(feedback.positiveObservation.isNotEmpty, isTrue);
      expect(feedback.skillsToPractice.isNotEmpty, isTrue);
      expect(feedback.parentGuidance.isNotEmpty, isTrue);
    });

    test('getChildAiLearningInsight provides transparent demonstration insight', () {
      final insight = repo.getChildAiLearningInsight('child_1');

      expect(insight.observedInterest.isNotEmpty, isTrue);
      expect(insight.supportingClassroomActivity.isNotEmpty, isTrue);
      expect(insight.recommendedHomeActivity.isNotEmpty, isTrue);
      expect(insight.rationale.isNotEmpty, isTrue);
      expect(insight.continuitySkill.isNotEmpty, isTrue);
    });

    test('getSummaryRecommendedActivities returns 2-3 activities', () {
      final recs = repo.getSummaryRecommendedActivities('child_1');

      expect(recs.length, inInclusiveRange(2, 3));
      for (final r in recs) {
        expect(r.title.isNotEmpty, isTrue);
        expect(r.category.isNotEmpty, isTrue);
      }
    });
  });

  group('ParentChildSummaryScreen Widget Tests', () {
    testWidgets('renders all major summary sections', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: ParentChildSummaryScreen(showAppBarBackButton: false),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Header Title
      expect(find.text("My Child's Journey"), findsOneWidget);
      expect(find.textContaining('milestone & joyful discovery'), findsOneWidget);

      // 2. Child Profile Card
      expect(find.text('Amaya Perera'), findsOneWidget);
      expect(find.textContaining('Little Explorers'), findsOneWidget);
      expect(find.textContaining('Teacher: Ms. Nethmi'), findsOneWidget);
      expect(find.text('Enrolled'), findsOneWidget);
      expect(find.text('Child Interests & Curiosities'), findsOneWidget);
      expect(find.text('Favorite Classroom Activities'), findsOneWidget);

      // 3. Reporting Period Selector
      expect(find.widgetWithText(ChoiceChip, 'This Week'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'This Month'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Previous Month'), findsOneWidget);

      // 4. Period Overview
      expect(find.text('Days Attended'), findsOneWidget);
      expect(find.text('Class Activities'), findsOneWidget);
      expect(find.text('Meals Recorded'), findsOneWidget);
      expect(find.text('Home Activities'), findsWidgets);

      // 5. Learning & Development
      expect(find.text('Learning & Development'), findsOneWidget);
      expect(find.text('Communication'), findsOneWidget);
      expect(find.text('Creativity'), findsWidgets);

      // 6. Attendance Summary
      expect(find.text('Attendance Summary'), findsOneWidget);
      expect(find.text('View Full History'), findsOneWidget);

      // 7. Activity Highlights
      expect(find.text('Activity Highlights'), findsOneWidget);
      expect(find.text('View All Activities'), findsOneWidget);

      // 8. Meals & Wellbeing
      expect(find.text('Meals & Wellbeing'), findsOneWidget);
      expect(find.text('View Nutrition'), findsOneWidget);

      // 9. Teacher Feedback
      expect(find.text('Teacher Reflections'), findsOneWidget);
      expect(find.text('Positive Observations'), findsOneWidget);

      // 10. SmartNest Learning Insights
      expect(find.text('SmartNest Learning Insights'), findsOneWidget);
      expect(find.text('Demonstration'), findsOneWidget);

      // 11. Parent Recommendations
      expect(find.text('Recommended Home Activities'), findsOneWidget);

      // 12. Cross-Screen Navigation Hub
      expect(find.text('Explore Parent Module'), findsOneWidget);
      expect(find.text('Daily Activities'), findsOneWidget);
      expect(find.text('Attendance'), findsWidgets);
      expect(find.text('Fees & Invoices'), findsOneWidget);
    });

    testWidgets('switching reporting period updates the selection', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: ParentChildSummaryScreen(showAppBarBackButton: false),
        ),
      );
      await tester.pumpAndSettle();

      // Tap 'This Week' chip
      await tester.tap(find.widgetWithText(ChoiceChip, 'This Week'));
      await tester.pumpAndSettle();

      expect(find.text('This Week Overview'), findsOneWidget);

      // Tap 'Previous Month' chip
      await tester.tap(find.widgetWithText(ChoiceChip, 'Previous Month'));
      await tester.pumpAndSettle();

      expect(find.text('Previous Month Overview'), findsOneWidget);
    });
  });
}
