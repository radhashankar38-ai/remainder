import 'package:flutter/material.dart';
import 'reminder.dart';

enum AppThemeMode {
  system('System'),
  light('Light'),
  dark('Dark');

  const AppThemeMode(this.label);
  final String label;

  ThemeMode get toFlutterThemeMode {
    switch (this) {
      case AppThemeMode.system:
        return ThemeMode.system;
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
    }
  }

  static AppThemeMode fromName(String? value) {
    return AppThemeMode.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AppThemeMode.dark,
    );
  }
}

@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = AppThemeMode.dark,
    this.userName = '',
    this.masterNotificationsEnabled = true,
    this.exactAlarmPermissionGranted = false,
    this.defaultSnoozeMinutes = 10,
    this.defaultReminderHour = 9,
    this.defaultReminderMinute = 0,
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.showCompletedInLists = false,
    this.weekStartsOnMonday = true,
    this.use24HourFormat = false,
    this.defaultSort = ReminderSort.dueTime,
  });

  final AppThemeMode themeMode;
  final String userName;
  final bool masterNotificationsEnabled;
  final bool exactAlarmPermissionGranted;
  final int defaultSnoozeMinutes;
  final int defaultReminderHour;
  final int defaultReminderMinute;
  final bool soundEnabled;
  final bool hapticsEnabled;
  final bool showCompletedInLists;
  final bool weekStartsOnMonday;
  final bool use24HourFormat;
  final ReminderSort defaultSort;

  AppSettings copyWith({
    AppThemeMode? themeMode,
    String? userName,
    bool? masterNotificationsEnabled,
    bool? exactAlarmPermissionGranted,
    int? defaultSnoozeMinutes,
    int? defaultReminderHour,
    int? defaultReminderMinute,
    bool? soundEnabled,
    bool? hapticsEnabled,
    bool? showCompletedInLists,
    bool? weekStartsOnMonday,
    bool? use24HourFormat,
    ReminderSort? defaultSort,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      userName: userName ?? this.userName,
      masterNotificationsEnabled:
          masterNotificationsEnabled ?? this.masterNotificationsEnabled,
      exactAlarmPermissionGranted:
          exactAlarmPermissionGranted ?? this.exactAlarmPermissionGranted,
      defaultSnoozeMinutes: defaultSnoozeMinutes ?? this.defaultSnoozeMinutes,
      defaultReminderHour: defaultReminderHour ?? this.defaultReminderHour,
      defaultReminderMinute:
          defaultReminderMinute ?? this.defaultReminderMinute,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      showCompletedInLists: showCompletedInLists ?? this.showCompletedInLists,
      weekStartsOnMonday: weekStartsOnMonday ?? this.weekStartsOnMonday,
      use24HourFormat: use24HourFormat ?? this.use24HourFormat,
      defaultSort: defaultSort ?? this.defaultSort,
    );
  }

  Map<String, dynamic> toJson() => {
        'themeMode': themeMode.name,
        'userName': userName,
        'masterNotificationsEnabled': masterNotificationsEnabled,
        'exactAlarmPermissionGranted': exactAlarmPermissionGranted,
        'defaultSnoozeMinutes': defaultSnoozeMinutes,
        'defaultReminderHour': defaultReminderHour,
        'defaultReminderMinute': defaultReminderMinute,
        'soundEnabled': soundEnabled,
        'hapticsEnabled': hapticsEnabled,
        'showCompletedInLists': showCompletedInLists,
        'weekStartsOnMonday': weekStartsOnMonday,
        'use24HourFormat': use24HourFormat,
        'defaultSort': defaultSort.name,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        themeMode: AppThemeMode.fromName(json['themeMode'] as String?),
        userName: (json['userName'] as String? ?? '').trim(),
        masterNotificationsEnabled:
            json['masterNotificationsEnabled'] as bool? ?? true,
        exactAlarmPermissionGranted:
            json['exactAlarmPermissionGranted'] as bool? ?? false,
        defaultSnoozeMinutes: json['defaultSnoozeMinutes'] as int? ?? 10,
        defaultReminderHour: json['defaultReminderHour'] as int? ?? 9,
        defaultReminderMinute: json['defaultReminderMinute'] as int? ?? 0,
        soundEnabled: json['soundEnabled'] as bool? ?? true,
        hapticsEnabled: json['hapticsEnabled'] as bool? ?? true,
        showCompletedInLists: json['showCompletedInLists'] as bool? ?? false,
        weekStartsOnMonday: json['weekStartsOnMonday'] as bool? ?? true,
        use24HourFormat: json['use24HourFormat'] as bool? ?? false,
        defaultSort: ReminderSort.fromName(json['defaultSort'] as String?),
      );
}
