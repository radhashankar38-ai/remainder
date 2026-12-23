import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';
import '../models/reminder.dart';
import 'web_bridge.dart';

/// Represents a reminder or alarm that has just triggered and should be
/// surfaced to the user in-app (and via OS/browser notification).
@immutable
class TriggeredAlert {
  const TriggeredAlert({
    required this.reminder,
    required this.isAlarm,
    required this.isTest,
    required this.triggeredAt,
  });

  final Reminder reminder;
  final bool isAlarm;
  final bool isTest;
  final DateTime triggeredAt;
}

/// Manages real-time reminder checking, alarm playback, browser notifications
/// (on Web/localhost), and native exact alarms (on Android via MethodChannel).
class NotificationAlarmService extends ChangeNotifier {
  NotificationAlarmService();

  static const MethodChannel _channel =
      MethodChannel('com.pulse.remainder.remainder/notifications');
  static const String _firedKeysPrefsKey = 'pulse_fired_alert_keys_v1';

  Timer? _ticker;
  SharedPreferences? _prefs;
  final Set<String> _firedKeys = <String>{};
  final Set<int> _scheduledAndroidIds = <int>{};
  bool _initialized = false;
  int _lastTickMinute = -1;

  /// Invoked when the clock rolls over to a new minute so passive overdue /
  /// midnight transitions keep the dynamic app icon and UI perfectly synced.
  VoidCallback? onMinuteTick;

  TriggeredAlert? _activeBanner;
  TriggeredAlert? _activeAlarm;

  List<Reminder> _reminders = const [];
  AppSettings _settings = const AppSettings();

  TriggeredAlert? get activeBanner => _activeBanner;
  TriggeredAlert? get activeAlarm => _activeAlarm;

  Future<void> initialize({
    required List<Reminder> reminders,
    required AppSettings settings,
  }) async {
    _reminders = reminders;
    _settings = settings;

    if (!_initialized) {
      try {
        _prefs = await SharedPreferences.getInstance();
        final raw = _prefs?.getString(_firedKeysPrefsKey);
        if (raw != null && raw.isNotEmpty) {
          final list = jsonDecode(raw) as List<dynamic>;
          _firedKeys.addAll(list.map((e) => e.toString()));
        }
      } catch (_) {}
      _initialized = true;
    }

    await _syncNativeSchedules();
    _checkDueReminders(allowGraceWindow: true);
    _startTicker();
  }

  void _startTicker() {
    _ticker?.cancel();
    _lastTickMinute = DateTime.now().minute;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = DateTime.now();
      _checkDueReminders(allowGraceWindow: true);
      if (now.minute != _lastTickMinute) {
        _lastTickMinute = now.minute;
        onMinuteTick?.call();
      }
    });
  }

  /// Syncs reminder and settings snapshots after any store mutation.
  void updateSnapshot({
    required List<Reminder> reminders,
    required AppSettings settings,
  }) {
    _reminders = reminders;
    _settings = settings;
    unawaited(_syncNativeSchedules());
    _checkDueReminders(allowGraceWindow: false);
  }

  /// Computes a deterministic integer ID for Android `AlarmManager` requests.
  int _androidIdFor(String reminderId) => reminderId.hashCode & 0x7fffffff;

  /// Computes the exact DateTime at which a reminder should notify.
  DateTime triggerTimeFor(Reminder r) {
    final base = r.effectiveDueDate;
    if (r.hasTime || r.isSnoozed) return base;
    return DateTime(
      base.year,
      base.month,
      base.day,
      _settings.defaultReminderHour,
      _settings.defaultReminderMinute,
    );
  }

  String _triggerKeyFor(Reminder r) {
    return '${r.id}_${triggerTimeFor(r).millisecondsSinceEpoch}_${r.alarmMode ? 1 : 0}';
  }

  Future<void> _persistFiredKeys() async {
    try {
      // Keep only the most recent 200 keys to stay lean.
      final trimmed = _firedKeys.length > 200
          ? _firedKeys.toList().sublist(_firedKeys.length - 200)
          : _firedKeys.toList();
      _firedKeys
        ..clear()
        ..addAll(trimmed);
      await _prefs?.setString(_firedKeysPrefsKey, jsonEncode(trimmed));
    } catch (_) {}
  }

  Future<void> _syncNativeSchedules() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    final desiredIds = <int>{};
    final now = DateTime.now();

    if (_settings.masterNotificationsEnabled) {
      for (final r in _reminders) {
        if (r.isCompleted) continue;
        final trigger = triggerTimeFor(r);
        if (!trigger.isAfter(now)) continue;

        final id = _androidIdFor(r.id);
        desiredIds.add(id);
        try {
          await _channel.invokeMethod<bool>('scheduleReminder', {
            'id': id,
            'triggerAtMillis': trigger.millisecondsSinceEpoch,
            'title': r.alarmMode ? 'ALARM: ${r.title}' : r.title,
            'body': r.notes.isNotEmpty
                ? r.notes
                : (r.alarmMode
                    ? 'Tap to open alarm controls'
                    : 'Reminder due now'),
            'isAlarm': r.alarmMode,
            'soundEnabled': _settings.soundEnabled,
          });
        } on MissingPluginException {
          return;
        } on PlatformException {
          // Ignore individual scheduling errors on unsupported emulators.
        }
      }
    }

    // Cancel stale schedules for completed or deleted reminders.
    final stale = _scheduledAndroidIds.difference(desiredIds).toList();
    for (final id in stale) {
      try {
        await _channel.invokeMethod<bool>('cancelReminder', {'id': id});
      } catch (_) {}
    }
    _scheduledAndroidIds
      ..clear()
      ..addAll(desiredIds);
  }

  void _checkDueReminders({required bool allowGraceWindow}) {
    if (!_settings.masterNotificationsEnabled) return;
    final now = DateTime.now();
    // On app open / tick, fire any reminder that became due within the last
    // 10 minutes and hasn't already fired. On mutation, fire only if due within
    // the last 90 seconds so adding an already-old historical item doesn't spam.
    final grace = allowGraceWindow
        ? const Duration(minutes: 10)
        : const Duration(seconds: 90);

    var firedAny = false;
    for (final r in _reminders) {
      if (r.isCompleted) continue;
      final trigger = triggerTimeFor(r);
      final diff = now.difference(trigger);
      if (diff.isNegative || diff > grace) continue;

      final key = _triggerKeyFor(r);
      if (_firedKeys.contains(key)) continue;

      _firedKeys.add(key);
      firedAny = true;
      _fireReminder(r, isTest: false);
    }

    if (firedAny) {
      unawaited(_persistFiredKeys());
    }
  }

  void _fireReminder(Reminder reminder, {required bool isTest}) {
    final alert = TriggeredAlert(
      reminder: reminder,
      isAlarm: reminder.alarmMode,
      isTest: isTest,
      triggeredAt: DateTime.now(),
    );

    final body = reminder.notes.isNotEmpty
        ? reminder.notes
        : (reminder.alarmMode
            ? 'Alarm is ringing — tap to snooze or complete.'
            : 'Reminder due now');

    if (reminder.alarmMode) {
      _activeAlarm = alert;
      _activeBanner = null;
      if (_settings.soundEnabled) {
        _startAlarmSound();
      }
      _dispatchOsNotification(
        id: _androidIdFor(reminder.id),
        title: '⏰ ${reminder.title}',
        body: body,
        isAlarm: true,
      );
      if (_settings.hapticsEnabled) {
        HapticFeedback.heavyImpact();
      }
    } else {
      _activeBanner = alert;
      if (_settings.soundEnabled) {
        _playNotificationChime();
      }
      _dispatchOsNotification(
        id: _androidIdFor(reminder.id),
        title: reminder.title,
        body: body,
        isAlarm: false,
      );
      if (_settings.hapticsEnabled) {
        HapticFeedback.mediumImpact();
      }
    }
    notifyListeners();
  }

  void _dispatchOsNotification({
    required int id,
    required String title,
    required String body,
    required bool isAlarm,
  }) {
    if (kIsWeb) {
      showWebNotification(
        title: title,
        body: body,
        tag: 'remainder_$id',
        requireInteraction: isAlarm,
      );
      return;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      _channel.invokeMethod<bool>('showNotification', {
        'id': id,
        'title': title,
        'body': body,
        'isAlarm': isAlarm,
        'playSound': _settings.soundEnabled,
      }).catchError((_) => false);
    }
  }

  void _playNotificationChime() {
    if (kIsWeb) {
      playWebChime();
      return;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      _channel.invokeMethod<bool>('playChime').catchError((_) => false);
    }
  }

  void _startAlarmSound() {
    if (kIsWeb) {
      startWebAlarmLoop();
      return;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      _channel.invokeMethod<bool>('startAlarmAudio').catchError((_) => false);
    }
  }

  void _stopAlarmSound() {
    if (kIsWeb) {
      stopWebAlarmLoop();
      return;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      _channel.invokeMethod<bool>('stopAlarmAudio').catchError((_) => false);
    }
  }

  void dismissBanner() {
    if (_activeBanner == null) return;
    _activeBanner = null;
    notifyListeners();
  }

  void dismissAlarm() {
    _stopAlarmSound();
    if (_activeAlarm == null) return;
    _activeAlarm = null;
    notifyListeners();
  }

  /// Triggers a real standard notification preview (banner + sound + OS/browser alert).
  void triggerTestNotification() {
    final now = DateTime.now();
    final sample = Reminder(
      id: '__test_notification__',
      title: 'Test Reminder',
      notes: 'Notifications & sound are working correctly.',
      categoryId: 'personal',
      dueDate: now,
      priority: ReminderPriority.high,
      alarmMode: false,
      createdAt: now,
      updatedAt: now,
    );
    _fireReminder(sample, isTest: true);
  }

  /// Triggers a real Alarm Mode preview (full-screen overlay + looping alarm tone).
  void triggerTestAlarm() {
    final now = DateTime.now();
    final sample = Reminder(
      id: '__test_alarm__',
      title: 'Test Alarm',
      notes: 'Alarm mode is active. Stop or dismiss when ready.',
      categoryId: 'personal',
      dueDate: now,
      priority: ReminderPriority.urgent,
      alarmMode: true,
      createdAt: now,
      updatedAt: now,
    );
    _fireReminder(sample, isTest: true);
  }

  /// Requests OS/browser notification & exact-alarm permissions.
  /// Returns `true` if granted.
  Future<bool> requestPermissions() async {
    if (kIsWeb) {
      final result = await requestWebNotificationPermission();
      return result == 'granted';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final granted =
            await _channel.invokeMethod<bool>('requestPermissions');
        return granted ?? false;
      } catch (_) {
        return false;
      }
    }
    return true;
  }

  /// Checks current OS/browser notification permission status.
  Future<bool> checkPermissions() async {
    if (kIsWeb) {
      return getWebNotificationPermission() == 'granted';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final granted =
            await _channel.invokeMethod<bool>('checkExactAlarmPermission');
        return granted ?? false;
      } catch (_) {
        return false;
      }
    }
    return true;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _stopAlarmSound();
    super.dispose();
  }
}
