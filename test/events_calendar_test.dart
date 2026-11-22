import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:smartnest/data/mock/mock_parent_data.dart';
import 'package:smartnest/features/parent/presentation/screens/parent_events_calendar_screen.dart';

void main() {
  group('Parent Events & Calendar Logic Tests', () {
    final repo = MockParentRepository.instance;

    test('MockParentRepository provides comprehensive upcoming preschool events', () {
      final events = repo.upcomingEvents;
      expect(events.length, greaterThanOrEqualTo(6));

      for (final event in events) {
        expect(event.id, isNotEmpty);
        expect(event.title, isNotEmpty);
        expect(event.description, isNotEmpty);
        expect(event.location, isNotEmpty);
        expect(event.category, isNotEmpty);
        expect(event.timeString, isNotEmpty);
      }
    });

    test('Events cover required categories: Celebrations, Parent Meetings, Holidays, Educational, School Events', () {
      final categories = repo.upcomingEvents.map((e) => e.category).toSet();
      expect(categories, contains('Celebrations'));
      expect(categories, contains('Parent Meetings'));
      expect(categories, contains('Holidays'));
      expect(categories, contains('Educational Programs'));
      expect(categories, contains('School Events'));
    });

    test('Category filtering query returns accurate subset of events', () {
      final meetings = repo.getFilteredEvents('Meetings', null, false);
      expect(meetings.every((e) => e.category == 'Parent Meetings'), isTrue);
      expect(meetings, isNotEmpty);

      final holidays = repo.getFilteredEvents('Holidays', null, false);
      expect(holidays.every((e) => e.category == 'Holidays'), isTrue);
      expect(holidays, isNotEmpty);

      final all = repo.getFilteredEvents('All', null, false);
      expect(all.length, repo.upcomingEvents.length);
    });

    test('Nursery Announcements cover uniform reminders, holidays, materials, and orientations', () {
      final announcements = repo.nurseryAnnouncements;
      expect(announcements.length, greaterThanOrEqualTo(4));

      final categories = announcements.map((a) => a.category).toSet();
      expect(categories, contains('Uniform Reminder'));
      expect(categories, contains('Holiday Notice'));
      expect(categories, contains('Special Activity Materials'));
      expect(categories, contains('Parent Orientation'));
    });

    test('PreschoolEvent copyWith updates RSVP status and reminder preferences cleanly', () {
      final original = repo.upcomingEvents.first;
      final updated = original.copyWith(
        parentRsvpStatus: 'Going',
        reminderPreference: '2 hours before',
      );

      expect(updated.parentRsvpStatus, 'Going');
      expect(updated.reminderPreference, '2 hours before');
      expect(updated.title, original.title);
      expect(updated.id, original.id);
    });
  });

  group('Parent Events & Calendar Screen Widget Tests', () {
    testWidgets('Renders header with title, subtitle, child avatar, and calendar view', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));

      await tester.pumpWidget(
        const MaterialApp(
          home: ParentEventsCalendarScreen(showAppBarBackButton: true),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Header Elements
      expect(find.descendant(of: find.byType(SingleChildScrollView), matching: find.text('Events & Calendar')), findsOneWidget);
      expect(find.textContaining('Wonderful moments ahead!'), findsOneWidget);
      expect(find.text('Amaya Perera'), findsOneWidget);

      // Verify View Switcher Buttons
      expect(find.text('Calendar View'), findsOneWidget);
      expect(find.text('List View'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);

      // Verify Weekday Labels
      expect(find.text('Mon'), findsOneWidget);
      expect(find.text('Wed'), findsOneWidget);
      expect(find.text('Fri'), findsOneWidget);
      expect(find.text('Sun'), findsOneWidget);

      // Verify Category Legend
      expect(find.text('Celebration'), findsOneWidget);
      expect(find.text('Meeting'), findsOneWidget);
      expect(find.text('Holiday'), findsOneWidget);

      // Verify Announcements Section
      expect(find.text('Nursery Announcements'), findsOneWidget);
      expect(find.textContaining('Uniform Reminder:'), findsOneWidget);
    });

    testWidgets('Toggles smoothly between Calendar View and List View', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));

      await tester.pumpWidget(
        const MaterialApp(
          home: ParentEventsCalendarScreen(showAppBarBackButton: true),
        ),
      );
      await tester.pumpAndSettle();

      // Currently in Calendar View (calendar grid is visible)
      expect(find.text('Mon'), findsOneWidget);

      // Tap 'List View'
      final listViewBtn = find.text('List View');
      await tester.tap(listViewBtn);
      await tester.pumpAndSettle();

      // Calendar grid weekdays should no longer be rendered
      expect(find.text('Mon'), findsNothing);
      expect(find.text('All Scheduled Events'), findsOneWidget);

      // Switch back to Calendar View
      final calViewBtn = find.text('Calendar View');
      await tester.tap(calViewBtn);
      await tester.pumpAndSettle();

      expect(find.text('Mon'), findsOneWidget);
    });

    testWidgets('Month navigation buttons change displayed month', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));

      await tester.pumpWidget(
        const MaterialApp(
          home: ParentEventsCalendarScreen(showAppBarBackButton: true),
        ),
      );
      await tester.pumpAndSettle();

      final currentMonthName = DateFormat('MMMM yyyy').format(DateTime.now());
      expect(find.text(currentMonthName), findsWidgets);

      // Tap Next Month button
      final nextMonthBtn = find.byTooltip('Next Month');
      expect(nextMonthBtn, findsOneWidget);
      await tester.tap(nextMonthBtn);
      await tester.pumpAndSettle();

      final nextMonth = DateTime(DateTime.now().year, DateTime.now().month + 1, 1);
      final nextMonthName = DateFormat('MMMM yyyy').format(nextMonth);
      expect(find.text(nextMonthName), findsWidgets);

      // Tap Today button to jump back
      final todayBtn = find.text('Today');
      await tester.tap(todayBtn);
      await tester.pumpAndSettle();

      expect(find.text(currentMonthName), findsWidgets);
    });

    testWidgets('Tapping event card opens details modal with schedule and interactive RSVP', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));

      await tester.pumpWidget(
        const MaterialApp(
          home: ParentEventsCalendarScreen(showAppBarBackButton: true),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to List View to ensure all events are visible for testing
      await tester.tap(find.text('List View'));
      await tester.pumpAndSettle();

      // Find and tap on the Art Exhibition event card
      final eventCard = find.textContaining("Children's Art Exhibition");
      expect(eventCard, findsWidgets);
      await tester.tap(eventCard.first);
      await tester.pumpAndSettle();

      // Modal sheet should now be visible
      expect(find.text('About this Event'), findsOneWidget);
      expect(find.text('Program Schedule'), findsOneWidget);
      expect(find.text('Materials & Preparation'), findsOneWidget);
      expect(find.text('Event Reminder'), findsOneWidget);
      expect(find.text('RSVP Response'), findsOneWidget);

      // Tap 'Maybe' RSVP option inside modal
      final maybeBtn = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Maybe'),
      );
      expect(maybeBtn, findsOneWidget);
      await tester.ensureVisible(maybeBtn);
      await tester.tap(maybeBtn);
      await tester.pumpAndSettle();

      // Verify RSVP update snackbar / state reflects
      expect(find.textContaining('RSVP for'), findsOneWidget);

      // Close modal
      final doneBtn = find.widgetWithText(ElevatedButton, 'Done');
      expect(doneBtn, findsOneWidget);
      await tester.tap(doneBtn);
      await tester.pumpAndSettle();
    });

    testWidgets('Tapping announcement opens full notice dialog', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));

      await tester.pumpWidget(
        const MaterialApp(
          home: ParentEventsCalendarScreen(showAppBarBackButton: true),
        ),
      );
      await tester.pumpAndSettle();

      // Tap on the Uniform Reminder announcement
      final annCard = find.textContaining('Uniform Reminder:');
      expect(annCard, findsWidgets);
      await tester.ensureVisible(annCard.first);
      await tester.pumpAndSettle();
      await tester.tap(annCard.first);
      await tester.pumpAndSettle();

      // Verify modal notice is open
      final announcement = MockParentRepository.instance.nurseryAnnouncements.firstWhere((a) => a.title.startsWith('Uniform Reminder:'));
      expect(find.text(announcement.fullContent), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
    });
  });
}
