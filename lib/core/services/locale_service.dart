// SPDX-License-Identifier: MIT

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../../features/settings/data/models/settings_model.dart';

/// Central reactive service for app locale management and persistence.
class LocaleService {
  LocaleService._internal();
  static final LocaleService instance = LocaleService._internal();

  static const String _prefFileName = 'smartnest_locale.json';

  final ValueNotifier<Locale> localeNotifier = ValueNotifier<Locale>(
    const Locale('en'),
  );

  Locale get currentLocale => localeNotifier.value;
  AppLocale get currentAppLocale =>
      AppLocale.fromString(localeNotifier.value.languageCode);

  /// Initializes the locale from persisted storage or system default.
  Future<void> init() async {
    try {
      final file = File(_prefFileName);
      if (file.existsSync()) {
        final content = file.readAsStringSync();
        final map = jsonDecode(content) as Map<String, dynamic>;
        final code = map['languageCode'] as String?;
        if (code != null) {
          final loaded = AppLocale.fromString(code);
          localeNotifier.value = Locale(loaded.languageCode);
        }
      }
    } catch (_) {
      // Fallback silently to English on error
      localeNotifier.value = const Locale('en');
    }
  }

  /// Sets the application locale and persists it.
  Future<void> setLocale(AppLocale newLocale) async {
    localeNotifier.value = Locale(newLocale.languageCode);
    try {
      final file = File(_prefFileName);
      file.writeAsStringSync(
        jsonEncode({
          'languageCode': newLocale.languageCode,
          'updatedAt': DateTime.now().toIso8601String(),
        }),
      );
    } catch (_) {
      // Non-blocking local persistence
    }
  }

  /// Language hint to append to AI prompts when generating assistant responses.
  String get aiLanguagePromptDirective {
    switch (localeNotifier.value.languageCode) {
      case 'si':
        return '\n\n[භාෂා උපදෙස්: කරුණාකර පිළිතුර ස්වභාවික, නිවැරදි ශ්‍රී ලාංකික සිංහල භාෂාවෙන් පෙරපාසල් දරුවන්ට සහ දෙමාපියන්ට උචිත ලෙස ලබා දෙන්න.]';
      case 'ta':
        return '\n\n[மொழி வழிகாட்டல்: தயவுசெய்து பதிலை இயற்கையான, பிழையற்ற இலங்கைத் தமிழ் மொழியில் முன்பள்ளி குழந்தைகள் மற்றும் பெற்றோருக்கு ஏற்றவாறு வழங்கவும்.]';
      default:
        return '';
    }
  }
}
