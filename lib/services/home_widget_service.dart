import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/reminder.dart';

/// Pushes lightweight snapshots to both Android home screen AppWidgets:
/// 1. `RemainderWidgetProvider` (Bento Focus overview — 1×2..4×4)
/// 2. `ReminderCardWidgetProvider` (Priority Reminder Cards — 1×2..4×4)
class HomeWidgetService {
  HomeWidgetService._();

  static const MethodChannel _channel =
      MethodChannel('com.pulse.remainder.remainder/home_widget');

  static String _formatDueHeader(Reminder r, {required bool use24Hour}) {
    final dt = r.effectiveDueDate;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diffDays = target.difference(today).inDays;

    final String dayPart;
    if (diffDays == 0) {
      dayPart = 'TODAY';
    } else if (diffDays == -1) {
      dayPart = 'YESTERDAY';
    } else if (diffDays == 1) {
      dayPart = 'TOMORROW';
    } else if (diffDays > 1 && diffDays < 7) {
      dayPart = DateFormat('EEE').format(dt).toUpperCase();
    } else {
      dayPart = DateFormat('MMM d').format(dt).toUpperCase();
    }

    final parts = <String>[];
    if (r.isOverdue) {
      parts.add('OVERDUE');
    } else if (r.isSnoozed) {
      parts.add('SNOOZED');
    }
    if (r.hasTime) {
      final timeFmt = use24Hour ? DateFormat('HH:mm') : DateFormat('h:mm a');
      parts.add('$dayPart ${timeFmt.format(dt)}');
    } else {
      parts.add(dayPart);
    }
    if (r.alarmMode) {
      parts.add('ALARM');
    }
    return parts.join(' · ');
  }

  /// Drains reminder IDs marked complete directly from the Reminder Card widget.
  static Future<List<String>> consumePendingCompletions() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const [];
    }
    try {
      final list = await _channel.invokeMethod<List<dynamic>>(
        'consumePendingCompletions',
      );
      return list?.whereType<String>().toList() ?? const [];
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }

  static Future<void> sync({
    required List<Reminder> reminders,
    required int todayActive,
    required int todayDone,
    required int todayTotal,
    required int overdueCount,
    required int upcomingCount,
    required int urgentTodayOrOverdueCount,
    required Reminder? nextDueToday,
    required bool use24Hour,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    final isFreshStart = reminders.isEmpty;
    final headline = isFreshStart
        ? 'Fresh start'
        : (todayActive == 0 ? 'All caught up' : 'Stay on track');

    String subtitle;
    if (isFreshStart) {
      subtitle = 'Tap + to add your first task';
    } else {
      final parts = <String>[];
      if (urgentTodayOrOverdueCount > 0) {
        parts.add(
          urgentTodayOrOverdueCount == 1
              ? '1 urgent alarm'
              : '$urgentTodayOrOverdueCount urgent alarms',
        );
      }
      final timeFmt = use24Hour ? DateFormat('HH:mm') : DateFormat('h:mm a');
      if (nextDueToday != null) {
        parts.add('Next at ${timeFmt.format(nextDueToday.effectiveDueDate)}');
      } else if (todayActive == 0) {
        parts.add(
          overdueCount > 0
              ? '$overdueCount overdue awaiting action'
              : 'Nothing else due today',
        );
      }
      subtitle = parts.isEmpty ? 'Stay focused today' : parts.join(' · ');
    }

    final activeSorted = reminders.where((r) => !r.isCompleted).toList()
      ..sort((a, b) => a.effectiveDueDate.compareTo(b.effectiveDueDate));
    final timeFmt = use24Hour ? DateFormat('HH:mm') : DateFormat('h:mm a');
    final dateFmt = DateFormat('EEE, MMM d');

    final previewItems = activeSorted.take(3).map((r) {
      final dt = r.effectiveDueDate;
      final due = r.hasTime ? timeFmt.format(dt) : dateFmt.format(dt);
      return {
        'title': r.title,
        'due': due,
        'priority': r.priority.name,
        'isOverdue': r.isOverdue,
      };
    }).toList();

    final cardItems = activeSorted.take(12).map((r) {
      return {
        'id': r.id,
        'title': r.title,
        'notes': r.notes,
        'dueHeader': _formatDueHeader(r, use24Hour: use24Hour),
        'priority': r.priority.name,
        'isOverdue': r.isOverdue,
        'isToday': r.isDueToday,
        'alarmMode': r.alarmMode,
      };
    }).toList();

    final payload = {
      'totalReminders': reminders.length,
      'todayActive': todayActive,
      'todayDone': todayDone,
      'todayTotal': todayTotal,
      'overdueCount': overdueCount,
      'upcomingCount': upcomingCount,
      'headline': headline,
      'subtitle': subtitle,
      'progressPercent': todayTotal <= 0
          ? 0
          : ((todayDone / todayTotal) * 100).round().clamp(0, 100),
      'previewJson': jsonEncode(previewItems),
      'cardsJson': jsonEncode(cardItems),
    };

    try {
      await _channel.invokeMethod<bool>('updateWidget', payload);
    } on MissingPluginException {
      // Ignore in test harnesses or unsupported hosts.
    } on PlatformException catch (e) {
      debugPrint('HomeWidgetService error: ${e.message}');
    }
  }
}
