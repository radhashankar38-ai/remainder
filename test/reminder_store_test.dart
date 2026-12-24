import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:remainder/models/app_settings.dart';
import 'package:remainder/models/reminder.dart';
import 'package:remainder/services/dynamic_icon_service.dart';
import 'package:remainder/services/notification_alarm_service.dart';
import 'package:remainder/state/reminder_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('LocalStorageService & ReminderStore', () {
    test('starts fresh with 4 default categories and zero reminders', () async {
      final store = ReminderStore();
      await store.initialize();

      expect(store.isInitialized, isTrue);
      expect(store.categories.length, 4);
      expect(store.reminders, isEmpty);
      expect(store.activeCount, 0);
      expect(store.completedCount, 0);
      expect(store.overdueCount, 0);
      expect(store.upcomingCount, 0);
      expect(store.activeCountForCategory('personal'), 0);
      expect(store.activeCountForCategory('work'), 0);
      expect(store.activeCountForCategory('health'), 0);
      expect(store.activeCountForCategory('errands'), 0);
    });

    test('resetToDemoData loads sample reminders and resetAllData clears them',
        () async {
      final store = ReminderStore();
      await store.initialize();
      expect(store.reminders, isEmpty);

      await store.resetToDemoData();
      expect(store.reminders.length, 11);
      expect(store.categories.length, 4);
      expect(store.activeCountForCategory('personal'), 5);
      expect(store.activeCountForCategory('work'), 3);
      expect(store.activeCountForCategory('health'), 2);
      expect(store.activeCountForCategory('errands'), 1);

      await store.resetAllData();
      expect(store.reminders, isEmpty);
      expect(store.categories.length, 4);
      expect(store.lastDeletedReminder, isNull);
    });

    test('reminder CRUD: add, update, duplicate, delete, undo', () async {
      final store = ReminderStore();
      await store.initialize();

      final added = await store.addReminder(
        title: 'Buy coffee beans',
        notes: 'Light roast whole bean',
        categoryId: 'errands',
        dueDate: DateTime.now().add(const Duration(hours: 2)),
        priority: ReminderPriority.high,
        tags: const ['#Coffee', 'groceries', 'coffee'],
        subtasks: const [Subtask(id: 'sub_1', title: 'Check grind size')],
      );

      expect(store.reminders.length, 1);
      expect(added.tags, ['coffee', 'groceries']);

      await store.updateReminder(
        added.copyWith(title: 'Buy Ethiopian coffee beans'),
      );
      expect(
        store.reminders.firstWhere((r) => r.id == added.id).title,
        'Buy Ethiopian coffee beans',
      );

      final copy = await store.duplicateReminder(added.id);
      expect(copy, isNotNull);
      expect(copy!.title, 'Buy Ethiopian coffee beans (Copy)');
      expect(store.reminders.length, 2);

      await store.deleteReminder(copy.id);
      expect(store.reminders.length, 1);
      expect(store.lastDeletedReminder?.id, copy.id);

      await store.undoDelete();
      expect(store.reminders.length, 2);
      expect(store.reminders.any((r) => r.id == copy.id), isTrue);
    });

    test('completion toggle and clearCompleted persist across reload', () async {
      final store = ReminderStore();
      await store.initialize();
      final target = await store.addReminder(
        title: 'Pay rent',
        categoryId: 'personal',
        dueDate: DateTime.now().add(const Duration(hours: 1)),
      );

      await store.toggleComplete(target.id);
      expect(
        store.reminders.firstWhere((r) => r.id == target.id).isCompleted,
        isTrue,
      );
      expect(store.completedCount, 1);

      final reloaded = ReminderStore();
      await reloaded.initialize();
      expect(reloaded.completedCount, 1);
      expect(
        reloaded.reminders.firstWhere((r) => r.id == target.id).isCompleted,
        isTrue,
      );

      final removed = await reloaded.clearCompleted();
      expect(removed, 1);
      expect(reloaded.completedCount, 0);
    });

    test('snooze and reschedule update effectiveDueDate', () async {
      final store = ReminderStore();
      await store.initialize();
      final target = await store.addReminder(
        title: 'Call dentist',
        categoryId: 'health',
        dueDate: DateTime.now().add(const Duration(hours: 1)),
      );

      await store.snoozeReminder(target.id, const Duration(minutes: 30));
      final snoozed = store.reminders.firstWhere((r) => r.id == target.id);
      expect(snoozed.isSnoozed, isTrue);
      expect(snoozed.snoozedUntil, isNotNull);

      final newDate = DateTime.now().add(const Duration(days: 2));
      await store.rescheduleReminder(target.id, newDate);
      final rescheduled = store.reminders.firstWhere((r) => r.id == target.id);
      expect(rescheduled.isSnoozed, isFalse);
      expect(rescheduled.effectiveDueDate, newDate);
    });

    test('toggleSubtask flips subtask completion', () async {
      final store = ReminderStore();
      await store.initialize();
      final withSubtasks = await store.addReminder(
        title: 'Pack bags',
        categoryId: 'personal',
        dueDate: DateTime.now().add(const Duration(days: 1)),
        subtasks: const [Subtask(id: 'sub_a', title: 'Passport')],
      );
      final sub = withSubtasks.subtasks.first;

      await store.toggleSubtask(withSubtasks.id, sub.id);
      final after = store.reminders
          .firstWhere((r) => r.id == withSubtasks.id)
          .subtasks
          .firstWhere((s) => s.id == sub.id)
          .isCompleted;
      expect(after, isTrue);
    });

    test('categories CRUD protects system categories and reassigns on delete',
        () async {
      final store = ReminderStore();
      await store.initialize();

      // Cannot delete system category
      await store.deleteCategory('personal');
      expect(store.categoryById('personal'), isNotNull);

      final custom = await store.addCategory(
        name: 'Reading',
        subtitle: 'Books & articles',
        iconKey: 'book',
        colorValue: 0xFF79DB8D,
      );
      expect(store.categories.length, 5);

      await store.updateCategory(custom.copyWith(name: 'Books'));
      expect(store.categoryById(custom.id)?.name, 'Books');

      final rem = await store.addReminder(
        title: 'Finish chapter 4',
        categoryId: custom.id,
        dueDate: DateTime.now().add(const Duration(days: 1)),
      );

      await store.deleteCategory(custom.id, fallbackId: 'personal');
      expect(store.categoryById(custom.id), isNull);
      expect(
        store.reminders.firstWhere((r) => r.id == rem.id).categoryId,
        'personal',
      );
    });

    test('settings persistence and export/import JSON round-trip', () async {
      final store = ReminderStore();
      await store.initialize();

      final updatedSettings = store.settings.copyWith(
        themeMode: AppThemeMode.light,
        defaultSnoozeMinutes: 15,
        use24HourFormat: true,
        weekStartsOnMonday: false,
        defaultSort: ReminderSort.priority,
      );
      await store.updateSettings(updatedSettings);

      final reloaded = ReminderStore();
      await reloaded.initialize();
      expect(reloaded.settings.themeMode, AppThemeMode.light);
      expect(reloaded.settings.defaultSnoozeMinutes, 15);
      expect(reloaded.settings.use24HourFormat, isTrue);
      expect(reloaded.settings.weekStartsOnMonday, isFalse);
      expect(reloaded.settings.defaultSort, ReminderSort.priority);

      final exported = reloaded.exportJson();
      await reloaded.resetAllData();
      expect(reloaded.settings.themeMode, AppThemeMode.dark);

      await reloaded.importJson(exported);
      expect(reloaded.settings.themeMode, AppThemeMode.light);
      expect(reloaded.settings.defaultSnoozeMinutes, 15);
    });

    test('search query supports #tag filtering', () async {
      final store = ReminderStore();
      await store.initialize();
      await store.addReminder(
        title: 'Pay electric bill',
        categoryId: 'personal',
        dueDate: DateTime.now().add(const Duration(days: 1)),
        tags: const ['bills'],
      );
      store.setActiveFilter(SmartFilter.all);
      store.setSearchQuery('#bills');

      final results = store.filteredReminders;
      expect(results, isNotEmpty);
      expect(results.every((r) => r.tags.contains('bills')), isTrue);
    });

    test('DynamicIconService resolves strictly to none (??), partial (?!), done (!!)', () {
      expect(
        DynamicIconService.resolveState(
          scopeCompleted: 0,
          scopeTotal: 3,
          allCompleted: 0,
          allTotal: 3,
        ),
        DynamicIconState.none,
      );
      expect(
        DynamicIconService.resolveState(
          scopeCompleted: 1,
          scopeTotal: 3,
          allCompleted: 1,
          allTotal: 3,
        ),
        DynamicIconState.partial,
      );
      expect(
        DynamicIconService.resolveState(
          scopeCompleted: 3,
          scopeTotal: 3,
          allCompleted: 3,
          allTotal: 3,
        ),
        DynamicIconState.done,
      );
      // Falls back to global counts when daily scope is empty.
      expect(
        DynamicIconService.resolveState(
          scopeCompleted: 0,
          scopeTotal: 0,
          allCompleted: 0,
          allTotal: 2,
        ),
        DynamicIconState.none,
      );
      expect(
        DynamicIconService.resolveState(
          scopeCompleted: 0,
          scopeTotal: 0,
          allCompleted: 1,
          allTotal: 2,
        ),
        DynamicIconState.partial,
      );
      expect(
        DynamicIconService.resolveState(
          scopeCompleted: 0,
          scopeTotal: 0,
          allCompleted: 0,
          allTotal: 0,
        ),
        DynamicIconState.done,
      );
    });

    test('completing a recurring reminder spawns the next occurrence and undo cleans it up', () async {
      final store = ReminderStore();
      await store.initialize();
      final due = DateTime(2026, 12, 22, 9, 0);
      final rec = await store.addReminder(
        title: 'Take vitamins',
        categoryId: 'health',
        dueDate: due,
        recurrence: RecurrenceFrequency.daily,
        recurrenceInterval: 1,
        subtasks: const [Subtask(id: 's1', title: 'Vitamin D', isCompleted: true)],
      );

      await store.toggleComplete(rec.id);
      expect(store.reminders.length, 2);
      final next = store.reminders.firstWhere((r) => r.id != rec.id);
      expect(next.isCompleted, isFalse);
      expect(next.dueDate, DateTime(2026, 12, 23, 9, 0));
      expect(next.subtasks.first.isCompleted, isFalse);

      // Undo removes auto-spawned occurrence
      await store.toggleComplete(rec.id);
      expect(store.reminders.length, 1);
      expect(store.reminders.first.isCompleted, isFalse);
    });

    test('hourly random notification engine respects variance and active window', () {
      final base = DateTime(2026, 12, 24, 14, 0);
      final rng = Random(42);
      for (var i = 0; i < 30; i++) {
        final next = NotificationAlarmService.computeNextHourlyRandomTime(
          from: base,
          varianceMinutes: 15,
          startHour: 8,
          endHour: 22,
          random: rng,
        );
        final diffMins = next.difference(base).inMinutes;
        expect(diffMins, inInclusiveRange(45, 75));
      }

      // Late night rolls forward into next morning's active window
      final lateNight = DateTime(2026, 12, 24, 22, 30);
      final rolled = NotificationAlarmService.computeNextHourlyRandomTime(
        from: lateNight,
        varianceMinutes: 10,
        startHour: 8,
        endHour: 22,
        random: Random(7),
      );
      expect(rolled.day, 25);
      expect(rolled.hour, 8);
      expect(rolled.minute, inInclusiveRange(0, 10));
    });

    test('AppSettings persists hourly random reminder preferences', () async {
      final store = ReminderStore();
      await store.initialize();
      await store.updateSettings(
        store.settings.copyWith(
          hourlyRandomEnabled: true,
          hourlyRandomVarianceMinutes: 20,
          hourlyRandomStartHour: 9,
          hourlyRandomEndHour: 21,
        ),
      );
      final reloaded = ReminderStore();
      await reloaded.initialize();
      expect(reloaded.settings.hourlyRandomEnabled, isTrue);
      expect(reloaded.settings.hourlyRandomVarianceMinutes, 20);
      expect(reloaded.settings.hourlyRandomStartHour, 9);
      expect(reloaded.settings.hourlyRandomEndHour, 21);
      store.dispose();
      reloaded.dispose();
    });

    test('assigns static cardLayout on create without disturbing existing cards',
        () async {
      final store = ReminderStore();
      await store.initialize();

      final first = await store.addReminder(
        title: 'First low task',
        categoryId: 'personal',
        dueDate: DateTime.now().add(const Duration(hours: 2)),
        priority: ReminderPriority.low,
      );
      expect(first.cardLayout, ReminderCardLayout.compact);

      final second = await store.addReminder(
        title: 'Second high task pairs into open slot',
        categoryId: 'work',
        dueDate: DateTime.now().add(const Duration(hours: 3)),
        priority: ReminderPriority.high,
      );
      expect(second.cardLayout, ReminderCardLayout.compact);

      final urgentAuto = await store.addReminder(
        title: 'Urgent auto defaults full',
        categoryId: 'personal',
        dueDate: DateTime.now().add(const Duration(hours: 4)),
        priority: ReminderPriority.urgent,
        alarmMode: true,
      );
      expect(urgentAuto.cardLayout, ReminderCardLayout.full);

      final urgentCompact = await store.addReminder(
        title: 'Urgent can also be compact',
        categoryId: 'personal',
        dueDate: DateTime.now().add(const Duration(hours: 5)),
        priority: ReminderPriority.urgent,
        alarmMode: true,
        cardLayout: ReminderCardLayout.compact,
      );
      expect(urgentCompact.cardLayout, ReminderCardLayout.compact);
      expect(urgentCompact.resolvedCardLayout, ReminderCardLayout.compact);

      // Existing reminders stay completely untouched
      expect(
        store.reminders.firstWhere((r) => r.id == first.id).cardLayout,
        ReminderCardLayout.compact,
      );
      expect(
        store.reminders.firstWhere((r) => r.id == second.id).cardLayout,
        ReminderCardLayout.compact,
      );
      store.dispose();
    });
  });
}
