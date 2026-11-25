// SPDX-License-Identifier: MIT

import 'package:equatable/equatable.dart';

enum AppThemePreference { system, light, dark }

enum AppLocale { english, sinhala, tamil }

enum NotificationPreferenceKey {
  teacherMessages,
  nurseryAnnouncements,
  classroomActivities,
  events,
  feeReminders,
  noncriticalUpdates,
}

class SettingsModel extends Equatable {
  final String userId;
  final AppLocale locale;
  final AppThemePreference themePreference;
  final Map<NotificationPreferenceKey, bool> notificationPreferences;
  final bool reducedMotion;
  final double textScaleFactor; // 1.0 = normal, >1.0 larger text

  const SettingsModel({
    required this.userId,
    this.locale = AppLocale.english,
    this.themePreference = AppThemePreference.system,
    Map<NotificationPreferenceKey, bool>? notificationPreferences,
    this.reducedMotion = false,
    this.textScaleFactor = 1.0,
  }) : notificationPreferences = notificationPreferences ?? const {
          NotificationPreferenceKey.teacherMessages: true,
          NotificationPreferenceKey.nurseryAnnouncements: true,
          NotificationPreferenceKey.classroomActivities: true,
          NotificationPreferenceKey.events: true,
          NotificationPreferenceKey.feeReminders: true,
          NotificationPreferenceKey.noncriticalUpdates: true,
        };

  SettingsModel copyWith({
    AppLocale? locale,
    AppThemePreference? themePreference,
    Map<NotificationPreferenceKey, bool>? notificationPreferences,
    bool? reducedMotion,
    double? textScaleFactor,
  }) {
    return SettingsModel(
      userId: userId,
      locale: locale ?? this.locale,
      themePreference: themePreference ?? this.themePreference,
      notificationPreferences: notificationPreferences ?? this.notificationPreferences,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      textScaleFactor: textScaleFactor ?? this.textScaleFactor,
    );
  }

  @override
  List<Object?> get props => [
        userId,
        locale,
        themePreference,
        notificationPreferences,
        reducedMotion,
        textScaleFactor,
      ];
}

