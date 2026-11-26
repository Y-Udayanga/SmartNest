import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/localization/app_strings.dart';
import 'package:smartnest/core/services/locale_service.dart';
import 'package:smartnest/features/settings/data/models/settings_model.dart';

void main() {
  tearDown(() async {
    await LocaleService.instance.setLocale(AppLocale.english);
  });

  group('AppStrings Sinhala & Tamil completeness', () {
    const criticalPhrases = [
      'Save',
      'Save Draft',
      'Publish',
      'Cancel',
      'Mark Attendance',
      'Present',
      'Absent',
      'Late',
      'Unmarked',
      'Teacher Dashboard',
      'Parent Dashboard',
      'Admin Dashboard',
      'Lesson Plans',
      'Daily Activities',
      'Child Observations',
      'Monthly Report',
      'Meals & Nutrition',
      'Fees & Invoices',
      'Events & Trips',
      'Classroom Management',
      'Staff Management',
      'Student Management',
      'Pending Accounts',
      'AI Teacher Copilot',
      'AI Parent Coach',
      'AI Story Generator',
      'AI Activity Generator',
      'Notifications',
      'Messages',
      'Settings',
      'Emergency Center',
      'Pickup Authorization',
      'Something went wrong',
      'Mark all present',
      'Incomplete Register',
    ];

    test('translates all critical UI phrases into Sinhala', () async {
      await LocaleService.instance.setLocale(AppLocale.sinhala);
      for (final phrase in criticalPhrases) {
        final translated = phrase.tr();
        expect(
          translated,
          isNot(equals(phrase)),
          reason: 'Expected Sinhala translation for "$phrase"',
        );
        expect(translated.trim(), isNotEmpty);
      }
    });

    test('translates all critical UI phrases into Tamil', () async {
      await LocaleService.instance.setLocale(AppLocale.tamil);
      for (final phrase in criticalPhrases) {
        final translated = phrase.tr();
        expect(
          translated,
          isNot(equals(phrase)),
          reason: 'Expected Tamil translation for "$phrase"',
        );
        expect(translated.trim(), isNotEmpty);
      }
    });

    test('translates dynamic patterns, newlines, casing, and punctuation', () async {
      await LocaleService.instance.setLocale(AppLocale.sinhala);
      expect('Good Morning, Amaya!'.tr(), 'සුබ උදෑසනක්, Amaya!');
      expect('Age 4 • Sunflower'.tr(), 'වයස 4 • Sunflower');
      expect('3 unsaved'.tr(), 'සුරැක නොමැති 3');
      expect('Save (5)'.tr(), 'සුරකින්න (5)');
      expect('12 of 15 present'.tr(), '15න් 12 දෙනෙක් පැමිණ ඇත');
      expect('Mark\nAttendance'.tr(), 'පැමිණීම සලකුණු කරන්න');
      expect('Category:'.tr(), 'වර්ගය:');
      expect('SMARTNEST PRESCHOOL'.tr(), 'ස්මාර්ට්නෙස්ට් පෙරපාසල');

      await LocaleService.instance.setLocale(AppLocale.tamil);
      expect('Good Morning, Amaya!'.tr(), 'காலை வணக்கம், Amaya!');
      expect('Age 4 • Sunflower'.tr(), 'வயது 4 • Sunflower');
      expect('3 unsaved'.tr(), 'சேமிக்கப்படாத 3');
      expect('Save (5)'.tr(), 'சேமிக்கவும் (5)');
      expect('12 of 15 present'.tr(), '15 இல் 12 பேர் வருகை');
      expect('Mark\nAttendance'.tr(), 'வருகையைக் குறிக்கவும்');
      expect('Category:'.tr(), 'வகை:');
      expect('SMARTNEST PRESCHOOL'.tr(), 'ஸ்மார்ட்நெஸ்ட் முன்பள்ளி');
    });

    test('returns original English string when locale is English', () async {
      await LocaleService.instance.setLocale(AppLocale.english);
      expect('Mark Attendance'.tr(), 'Mark Attendance');
      expect('Save (5)'.tr(), 'Save (5)');
    });
  });
}
