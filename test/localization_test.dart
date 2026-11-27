import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/core/services/locale_service.dart';
import 'package:smartnest/features/settings/data/models/settings_model.dart';
import 'package:smartnest/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocaleService Tests', () {
    test('Default locale matches supported locales', () {
      final service = LocaleService.instance;
      expect(service.currentLocale.languageCode, isIn(['en', 'si', 'ta']));
    });

    test('Switching locale updates ValueNotifier and ai prompt directives', () async {
      final service = LocaleService.instance;

      // 1. Sinhala
      await service.setLocale(AppLocale.sinhala);
      expect(service.currentLocale.languageCode, 'si');
      expect(service.localeNotifier.value.languageCode, 'si');
      expect(service.currentAppLocale, AppLocale.sinhala);
      expect(service.aiLanguagePromptDirective, contains('සිංහල'));

      // 2. Tamil
      await service.setLocale(AppLocale.tamil);
      expect(service.currentLocale.languageCode, 'ta');
      expect(service.localeNotifier.value.languageCode, 'ta');
      expect(service.currentAppLocale, AppLocale.tamil);
      expect(service.aiLanguagePromptDirective, contains('தமிழ்'));

      // 3. English
      await service.setLocale(AppLocale.english);
      expect(service.currentLocale.languageCode, 'en');
      expect(service.localeNotifier.value.languageCode, 'en');
      expect(service.currentAppLocale, AppLocale.english);
      expect(service.aiLanguagePromptDirective, isEmpty);
    });
  });

  group('AppLocalizations Trilingual Translation Quality Tests', () {
    test('English translations load correctly', () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      expect(l10n.welcomeBack, 'Welcome Back!');
      expect(l10n.signInButton, 'Sign In');
      expect(l10n.roleParent, 'Parent / Guardian');
      expect(l10n.roleTeacher, 'Teacher / Educator');
      expect(l10n.roleAdmin, 'Nursery Administrator');
      expect(l10n.navAttendance, 'Attendance');
      expect(l10n.feesTitle, 'Fees & Payments');
      expect(l10n.growthPassport, 'Growth Passport');
      expect(l10n.announcementsTitle, 'Announcements');
      expect(l10n.announcementsSubtitle, 'Published notices for this classroom');
      expect(l10n.noAnnouncements, 'No published announcements.');
    });

    test('Sinhala translations use natural Sri Lankan educational terms', () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('si'));
      expect(l10n.welcomeBack, 'නැවත සාදරයෙන් පිළිගනිමු!');
      expect(l10n.signInButton, 'ඇතුල් වන්න');
      expect(l10n.roleParent, 'දෙමව්පියන් / භාරකරු');
      expect(l10n.roleTeacher, 'ගුරුභවතා / ගුරුවරිය');
      expect(l10n.roleAdmin, 'පෙරපාසල් පරිපාලක');
      expect(l10n.navAttendance, 'පැමිණීම');
      expect(l10n.feesTitle, 'ගාස්තු සහ ගෙවීම්');
      expect(l10n.growthPassport, 'වර්ධන වාර්තාව (Growth Passport)');
      expect(l10n.announcementsTitle, 'නිවේදන');
      expect(l10n.announcementsSubtitle, 'මෙම පන්ති කාමරය සඳහා පළ කරන ලද නිවේදන');
      expect(l10n.noAnnouncements, 'පළ කළ නිවේදන කිසිවක් නැත.');
    });

    test('Tamil translations use authentic Sri Lankan educational terms', () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('ta'));
      expect(l10n.welcomeBack, 'மீண்டும் வருக!');
      expect(l10n.signInButton, 'உள்நுழைக');
      expect(l10n.roleParent, 'பெற்றோர் / பாதுகாவலர்');
      expect(l10n.roleTeacher, 'ஆசிரியர் / கல்வியாளர்');
      expect(l10n.roleAdmin, 'பாலர் பள்ளி நிர்வாகி');
      expect(l10n.navAttendance, 'வருகை');
      expect(l10n.feesTitle, 'கட்டணங்கள் மற்றும் கொடுப்பனவுகள்');
      expect(l10n.growthPassport, 'வளர்ச்சி விவரக்குறிப்பு (Growth Passport)');
      expect(l10n.announcementsTitle, 'அறிவிப்புகள்');
      expect(l10n.announcementsSubtitle, 'இந்த வகுப்பறைக்காக வெளியிடப்பட்ட அறிவிப்புகள்');
      expect(l10n.noAnnouncements, 'வெளியிடப்பட்ட அறிவிப்புகள் எதுவும் இல்லை.');
    });
  });

  group('Reactive Multilingual UI Rendering Tests', () {
    testWidgets('App reacts to LocaleService updates dynamically without restart', (tester) async {
      final service = LocaleService.instance;
      await service.setLocale(AppLocale.english);

      Widget createTestWidget() {
        return ValueListenableBuilder<Locale>(
          valueListenable: service.localeNotifier,
          builder: (context, locale, child) {
            return MaterialApp(
              key: ValueKey(locale.languageCode),
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Builder(
                  builder: (context) {
                    final l10n = AppLocalizations.of(context);
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(l10n?.welcomeBack ?? 'Loading...'),
                          Text(l10n?.navAttendance ?? 'Loading...'),
                          Text(l10n?.feesTitle ?? 'Loading...'),
                        ],
                      ),
                    );
                  },
                ),
              ),
            );
          },
        );
      }

      await tester.pumpWidget(createTestWidget());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify English initial rendering
      expect(find.text('Welcome Back!'), findsOneWidget);
      expect(find.text('Attendance'), findsOneWidget);
      expect(find.text('Fees & Payments'), findsOneWidget);

      // Switch to Sinhala dynamically
      await service.setLocale(AppLocale.sinhala);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('නැවත සාදරයෙන් පිළිගනිමු!'), findsOneWidget);
      expect(find.text('පැමිණීම'), findsOneWidget);
      expect(find.text('ගාස්තු සහ ගෙවීම්'), findsOneWidget);

      // Switch to Tamil dynamically
      await service.setLocale(AppLocale.tamil);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('மீண்டும் வருக!'), findsOneWidget);
      expect(find.text('வருகை'), findsOneWidget);
      expect(find.text('கட்டணங்கள் மற்றும் கொடுப்பனவுகள்'), findsOneWidget);

      // Reset to English
      await service.setLocale(AppLocale.english);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Welcome Back!'), findsOneWidget);
    });
  });
}
