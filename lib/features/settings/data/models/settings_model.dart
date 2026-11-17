// SPDX-License-Identifier: MIT

import 'package:equatable/equatable.dart';

enum AppThemePreference {
  system,
  light,
  dark;

  static AppThemePreference fromString(String? raw) {
    if (raw == null) return AppThemePreference.system;
    return AppThemePreference.values.firstWhere(
      (t) => t.name.toLowerCase() == raw.toLowerCase(),
      orElse: () => AppThemePreference.system,
    );
  }
}

enum AppLocale {
  english('en'),
  sinhala('si'),
  tamil('ta');

  const AppLocale(this.languageCode);
  final String languageCode;

  static AppLocale fromString(String? raw) {
    if (raw == null) return AppLocale.english;
    final lower = raw.toLowerCase().trim();
    return AppLocale.values.firstWhere(
      (l) => l.name.toLowerCase() == lower || l.languageCode == lower,
      orElse: () => AppLocale.english, // Safe fallback to English
    );
  }
}

enum NotificationPreferenceKey {
  teacherMessages,
  nurseryAnnouncements,
  classroomActivities,
  events,
  feeReminders,
  noncriticalUpdates;

  static NotificationPreferenceKey fromString(String raw) {
    return NotificationPreferenceKey.values.firstWhere(
      (k) => k.name.toLowerCase() == raw.toLowerCase(),
      orElse: () => NotificationPreferenceKey.noncriticalUpdates,
    );
  }
}

/// Non-sensitive user preference settings persisted at `users/{uid}/settings/main`.
///
/// Sensitive account attributes (roles, nursery membership, credentials)
/// are excluded and must never be stored or modified through this model.
class SettingsModel extends Equatable {
  final String userId;
  final AppLocale locale;
  final AppThemePreference themePreference;
  final Map<NotificationPreferenceKey, bool> notificationPreferences;
  final bool reducedMotion;
  final double textScaleFactor; // Clamped between 0.8 and 2.0
  final DateTime? updatedAt;

  const SettingsModel({
    required this.userId,
    this.locale = AppLocale.english,
    this.themePreference = AppThemePreference.system,
    Map<NotificationPreferenceKey, bool>? notificationPreferences,
    this.reducedMotion = false,
    this.textScaleFactor = 1.0,
    this.updatedAt,
  }) : notificationPreferences =
           notificationPreferences ??
           const {
             NotificationPreferenceKey.teacherMessages: true,
             NotificationPreferenceKey.nurseryAnnouncements: true,
             NotificationPreferenceKey.classroomActivities: true,
             NotificationPreferenceKey.events: true,
             NotificationPreferenceKey.feeReminders: true,
             NotificationPreferenceKey.noncriticalUpdates: true,
           };

  SettingsModel copyWith({
    String? userId,
    AppLocale? locale,
    AppThemePreference? themePreference,
    Map<NotificationPreferenceKey, bool>? notificationPreferences,
    bool? reducedMotion,
    double? textScaleFactor,
    DateTime? updatedAt,
  }) {
    return SettingsModel(
      userId: userId ?? this.userId,
      locale: locale ?? this.locale,
      themePreference: themePreference ?? this.themePreference,
      notificationPreferences:
          notificationPreferences ?? this.notificationPreferences,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      textScaleFactor: textScaleFactor ?? this.textScaleFactor,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'locale': locale.name,
      'themePreference': themePreference.name,
      'notificationPreferences': notificationPreferences.map(
        (key, value) => MapEntry(key.name, value),
      ),
      'reducedMotion': reducedMotion,
      'textScaleFactor': textScaleFactor.clamp(0.8, 2.0),
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
    };
  }

  factory SettingsModel.fromMap(
    Map<String, dynamic> map, [
    String? targetUserId,
  ]) {
    final rawUserId = (map['userId'] ?? targetUserId ?? '') as String;
    final locale = AppLocale.fromString(map['locale'] as String?);
    final theme = AppThemePreference.fromString(
      (map['theme'] ?? map['themePreference']) as String?,
    );
    final reducedMotion = (map['reducedMotion'] as bool?) ?? false;

    final rawScale = map['textScaleFactor'];
    double scale = 1.0;
    if (rawScale is num) {
      scale = rawScale.toDouble().clamp(0.8, 2.0);
    }

    final rawNotifs = map['notificationPreferences'];
    final notifs = <NotificationPreferenceKey, bool>{};
    for (final key in NotificationPreferenceKey.values) {
      notifs[key] = true; // default enabled
    }
    if (rawNotifs is Map) {
      rawNotifs.forEach((k, v) {
        if (v is bool) {
          final prefKey = NotificationPreferenceKey.values.firstWhere(
            (pk) => pk.name.toLowerCase() == k.toString().toLowerCase(),
            orElse: () => NotificationPreferenceKey.noncriticalUpdates,
          );
          notifs[prefKey] = v;
        }
      });
    }

    final rawUpdated = map['updatedAt'];
    final updatedAt = rawUpdated is DateTime
        ? rawUpdated
        : DateTime.tryParse(rawUpdated?.toString() ?? '');

    return SettingsModel(
      userId: rawUserId,
      locale: locale,
      themePreference: theme,
      notificationPreferences: notifs,
      reducedMotion: reducedMotion,
      textScaleFactor: scale,
      updatedAt: updatedAt,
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
    updatedAt,
  ];
}
