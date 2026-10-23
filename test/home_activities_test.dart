import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/data/mock/mock_parent_data.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_home_activity_suggestions_screen.dart';

void main() {
  group('Parent Home Activities Suggestion Logic Tests', () {
    final repo = MockParentRepository.instance;

    test('MockParentRepository provides at least 10 realistic home activities', () {
      final activities = repo.homeActivities;
      expect(activities.length, greaterThanOrEqualTo(10));
    });

    test('Activities cover all required 7 preschool developmental categories', () {
      final categories = repo.homeActivities.map((a) => a.category).toSet();
      expect(categories, contains('Creativity'));
      expect(categories, contains('Language'));
      expect(categories, contains('Mathematics'));
      expect(categories, contains('Motor Skills'));
      expect(categories, contains('Nature'));
      expect(categories, contains('Music'));
      expect(categories, contains('Social Skills'));
    });

    test('Every activity contains complete instructions, safety notes, materials, and learning goals', () {
      for (final a in repo.homeActivities) {
        expect(a.id, isNotEmpty);
        expect(a.title, isNotEmpty);
        expect(a.ageRange, isNotEmpty);
        expect(a.duration, isNotEmpty);
        expect(a.materials, isNotEmpty);
        expect(a.instructions, isNotEmpty);
        expect(a.learningObjectives, isNotEmpty);
        expect(a.safetyNotes, isNotEmpty);
        expect(a.parentGuidance, isNotEmpty);
        expect(a.recommendationReason, isNotEmpty);
      }
    });

    test('getFeaturedAiRecommendation returns personalized suggestion for Amaya', () {
      final featured = repo.getFeaturedAiRecommendation('child_1');
      expect(featured, isNotNull);
      expect(featured!.title, 'Rainbow Color Sorting');
      expect(featured.category, 'Creativity');
      expect(featured.recommendationReason, contains('Amaya'));
    });

    test('getHomeActivitiesByCategory filters correctly and All returns complete list', () {
      final all = repo.getHomeActivitiesByCategory('All');
      expect(all.length, repo.homeActivities.length);

      final mathOnly = repo.getHomeActivitiesByCategory('Mathematics');
      expect(mathOnly.every((a) => a.category == 'Mathematics'), isTrue);
      expect(mathOnly, isNotEmpty);

      final natureOnly = repo.getHomeActivitiesByCategory('Nature');
      expect(natureOnly.every((a) => a.category == 'Nature'), isTrue);
      expect(natureOnly, isNotEmpty);
    });
  });

  group('Parent Home Activity Suggestions Widget Tests', () {
    testWidgets('Renders header, child avatar, and personalized AI recommendation card', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));

      await tester.pumpWidget(
        const MaterialApp(
          home: ParentHomeActivitySuggestionsScreen(showAppBarBackButton: true),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Header
      expect(find.text('Learn & Play at Home'), findsOneWidget);
      expect(find.textContaining('Little activities, big discoveries!'), findsOneWidget);
      expect(find.text('Amaya Perera'), findsOneWidget);

      // Verify AI recommendation section
      expect(find.textContaining('Recommended for Amaya'), findsOneWidget);
      expect(find.textContaining('Amaya practiced identifying colors'), findsOneWidget);
      expect(find.text('SmartNest AI Suggestion'), findsOneWidget);

      // Verify Category filter chips exist
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Creativity'), findsWidgets);
      expect(find.text('Mathematics'), findsWidgets);
    });

    testWidgets('Tapping category chip filters visible activity cards', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));

      await tester.pumpWidget(
        const MaterialApp(
          home: ParentHomeActivitySuggestionsScreen(showAppBarBackButton: true),
        ),
      );
      await tester.pumpAndSettle();

      // Find the Creativity filter chip (first one in horizontal scroll) and tap it
      final creativityChip = find.text('Creativity').first;
      await tester.tap(creativityChip);
      await tester.pumpAndSettle();

      // "Rainbow Color Sorting" (Creativity) should be visible
      expect(find.text('Rainbow Color Sorting'), findsWidgets);

      // Math specific activities ("Counting with Toys") should not be in the filtered list
      expect(find.text('Counting with Toys'), findsNothing);
    });

    testWidgets('Tapping an activity card opens detailed instruction modal sheet', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));

      await tester.pumpWidget(
        const MaterialApp(
          home: ParentHomeActivitySuggestionsScreen(showAppBarBackButton: true),
        ),
      );
      await tester.pumpAndSettle();

      // Tap on Rainbow Color Sorting card
      final cardFinder = find.text('Rainbow Color Sorting');
      expect(cardFinder, findsWidgets);
      await tester.tap(cardFinder.first);
      await tester.pumpAndSettle();

      // Verify Modal Sheet Details
      expect(find.text('Materials Needed'), findsOneWidget);
      expect(find.text('Step-by-Step Instructions'), findsOneWidget);
      expect(find.text('Learning Outcomes'), findsOneWidget);
      expect(find.text('Parent Guidance'), findsOneWidget);
      expect(find.textContaining('Safety Precaution:'), findsOneWidget);

      // Verify materials are shown
      expect(find.textContaining('Colored construction paper'), findsWidgets);

      // Verify initial state inside modal shows 'Completed (Tap to undo)' (since ha_1 is pre-marked)
      final completedBtn = find.text('Completed (Tap to undo)');
      expect(completedBtn, findsOneWidget);
      await tester.tap(completedBtn);
      await tester.pumpAndSettle();

      // After tap, modal button toggles to 'Mark as Completed'
      expect(
        find.descendant(of: find.byType(BottomSheet), matching: find.text('Mark as Completed')),
        findsOneWidget,
      );
    });
  });
}
