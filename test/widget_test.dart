import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:remainder/app.dart';
import 'package:remainder/models/reminder.dart';
import 'package:remainder/screens/categories_screen.dart';
import 'package:remainder/screens/create_edit_reminder_sheet.dart';
import 'package:remainder/screens/reminders_home_screen.dart';
import 'package:remainder/screens/settings_screen.dart';
import 'package:remainder/screens/snooze_reschedule_sheet.dart';
import 'package:remainder/state/reminder_store.dart';
import 'package:remainder/widgets/dynamic_reminder_grid.dart';
import 'package:remainder/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const phoneSize = Size(390, 844);

  setUp(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final channelName in const [
      'com.pulse.remainder.remainder/notifications',
      'com.pulse.remainder.remainder/dynamic_icon',
      'com.pulse.remainder.remainder/home_widget',
    ]) {
      messenger.setMockMethodCallHandler(
        MethodChannel(channelName),
        (call) async =>
            call.method == 'consumePendingCompletions' ? const <String>[] : true,
      );
    }
  });

  Future<ReminderStore> createEmptyStore() async {
    SharedPreferences.setMockInitialValues({});
    final store = ReminderStore();
    await store.initialize();
    addTearDown(store.dispose);
    return store;
  }

  Future<void> setPhoneSurface(WidgetTester tester) async {
    tester.view.physicalSize = phoneSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget wrap(Widget child, {ThemeData? theme}) {
    return MaterialApp(
      theme: theme ?? AppTheme.darkTheme,
      home: Scaffold(body: child),
    );
  }

  group('All 5 screens render cleanly at 390x844', () {
    testWidgets('RemindersHomeScreen fresh-start empty state (dark & light)',
        (tester) async {
      await setPhoneSurface(tester);
      final store = await createEmptyStore();

      await tester.pumpWidget(
        wrap(
          RemindersHomeScreen(
            store: store,
            onCreateReminder: () {},
            onEditReminder: (_) {},
            onSnoozeReminder: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('REMAINDER'), findsOneWidget);
      expect(find.text("TODAY'S FOCUS"), findsOneWidget);
      expect(find.text('Fresh start'), findsOneWidget);
      expect(find.text('Create your first reminder'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        wrap(
          RemindersHomeScreen(
            store: store,
            onCreateReminder: () {},
            onEditReminder: (_) {},
            onSnoozeReminder: (_) {},
          ),
          theme: AppTheme.lightTheme,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('CategoriesScreen empty counts state', (tester) async {
      await setPhoneSurface(tester);
      final store = await createEmptyStore();

      await tester.pumpWidget(
        wrap(
          CategoriesScreen(
            store: store,
            onSelectCategory: (_) {},
            onCreateReminder: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Categories'), findsOneWidget);
      expect(find.text('Personal'), findsOneWidget);
      expect(find.text('Work'), findsOneWidget);
      expect(find.text('00'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SettingsScreen shows Reset All Data and hides Load Sample Reminders',
        (tester) async {
      await setPhoneSurface(tester);
      final store = await createEmptyStore();

      await tester.pumpWidget(wrap(SettingsScreen(store: store)));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Exact Alarm Permission'), findsOneWidget);
      expect(find.text('Default Snooze'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Reset All Data'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Load Sample Reminders'), findsNothing);
      expect(find.text('Reset All Data'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('CreateEditReminderSheet', (tester) async {
      await setPhoneSurface(tester);
      final store = await createEmptyStore();

      await tester.pumpWidget(wrap(CreateEditReminderSheet(store: store)));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('New Reminder'), findsOneWidget);
      expect(find.text('Alarm Mode'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SnoozeRescheduleSheet', (tester) async {
      await setPhoneSurface(tester);
      final store = await createEmptyStore();
      final reminder = await store.addReminder(
        title: 'Submit expense report',
        categoryId: 'work',
        dueDate: DateTime.now().add(const Duration(hours: 2)),
      );

      await tester.pumpWidget(
        wrap(SnoozeRescheduleSheet(store: store, reminder: reminder)),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Snooze'), findsOneWidget);
      expect(find.text('+10m'), findsOneWidget);
      expect(find.text('+30m'), findsOneWidget);
      expect(find.text('+1hr'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Interactive smoke tests', () {
    testWidgets('PulseApp navigates across tabs via floating bottom nav',
        (tester) async {
      await setPhoneSurface(tester);
      final store = await createEmptyStore();
      await store.updateSettings(store.settings.copyWith(userName: 'Alex'));

      await tester.pumpWidget(PulseApp(store: store));
      await tester.pumpAndSettle();
      expect(find.text('REMAINDER'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Categories'));
      await tester.pumpAndSettle();
      expect(find.text('Categories'), findsWidgets);

      await tester.tap(find.bySemanticsLabel('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsWidgets);

      expect(tester.takeException(), isNull);
    });

    testWidgets('creating a reminder via CreateEditReminderSheet',
        (tester) async {
      await setPhoneSurface(tester);
      final store = await createEmptyStore();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => PulseApp.openCreateEditSheet(context, store),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.enterText(
        find.byType(TextField).first,
        'Pick up dry cleaning',
      );
      await tester.pump(const Duration(milliseconds: 200));

      final slider = find.text('SLIDE TO SAVE REMINDER');
      await tester.ensureVisible(slider);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.drag(slider, const Offset(300, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(store.reminders.length, 1);
      expect(
        store.reminders.any((r) => r.title == 'Pick up dry cleaning'),
        isTrue,
      );
    });

    testWidgets('snoozing a reminder via SnoozeRescheduleSheet',
        (tester) async {
      await setPhoneSurface(tester);
      final store = await createEmptyStore();
      final target = await store.addReminder(
        title: 'Call Alex',
        categoryId: 'personal',
        dueDate: DateTime.now().add(const Duration(hours: 1)),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => PulseApp.openSnoozeSheet(context, store, target),
                child: const Text('Open Snooze'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Snooze'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('+30m'));
      await tester.pump(const Duration(milliseconds: 200));

      final slider = find.textContaining('SLIDE TO SNOOZE');
      await tester.ensureVisible(slider);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.drag(slider, const Offset(300, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final updated = store.reminders.firstWhere((r) => r.id == target.id);
      expect(updated.isSnoozed, isTrue);
    });

    testWidgets('toggling a setting persists in ReminderStore', (tester) async {
      await setPhoneSurface(tester);
      final store = await createEmptyStore();
      expect(store.settings.masterNotificationsEnabled, isTrue);

      await tester.pumpWidget(wrap(SettingsScreen(store: store)));
      await tester.pumpAndSettle();

      final switches = find.byType(Semantics);
      expect(switches, findsWidgets);
      await tester.tap(find.bySemanticsLabel('Master Notifications'));
      await tester.pumpAndSettle();

      expect(store.settings.masterNotificationsEnabled, isFalse);
    });

    testWidgets('adding a category via CategoriesScreen dialog',
        (tester) async {
      await setPhoneSurface(tester);
      final store = await createEmptyStore();
      final initialCategories = store.categories.length;

      await tester.pumpWidget(
        wrap(
          CategoriesScreen(
            store: store,
            onSelectCategory: (_) {},
            onCreateReminder: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Travel');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      expect(store.categories.length, initialCategories + 1);
      expect(store.categories.any((c) => c.name == 'Travel'), isTrue);
    });

    testWidgets('completing an urgent reminder from RemindersHomeScreen',
        (tester) async {
      await setPhoneSurface(tester);
      final store = await createEmptyStore();
      await store.addReminder(
        title: 'Urgent bill',
        categoryId: 'personal',
        dueDate: DateTime.now().subtract(const Duration(hours: 2)),
        priority: ReminderPriority.urgent,
        alarmMode: true,
      );

      await tester.pumpWidget(
        wrap(
          RemindersHomeScreen(
            store: store,
            onCreateReminder: () {},
            onEditReminder: (_) {},
            onSnoozeReminder: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final slideComplete = find.text('SLIDE TO COMPLETE');
      expect(slideComplete, findsWidgets);
      await tester.drag(slideComplete.first, const Offset(300, 0));
      await tester.pumpAndSettle();

      expect(store.completedCount, 1);
      expect(find.text('Undo'), findsOneWidget);
    });

    testWidgets('DynamicReminderGrid renders static persisted card layouts cleanly',
        (tester) async {
      await setPhoneSurface(tester);
      final store = await createEmptyStore();
      await store.resetToDemoData();

      await tester.pumpWidget(
        wrap(
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: DynamicReminderGrid(
              store: store,
              items: store.reminders.take(5).toList(),
              onEditReminder: (_) {},
              onSnoozeReminder: (_) {},
              onToggleComplete: (_) {},
              onDeleteReminder: (_) {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    });

    testWidgets('card resizing visibly toggles width between Full and Compact for all priorities',
        (tester) async {
      await setPhoneSurface(tester);
      final store = await createEmptyStore();
      final urgent = await store.addReminder(
        title: 'Urgent resize check',
        categoryId: 'personal',
        dueDate: DateTime.now().add(const Duration(hours: 2)),
        priority: ReminderPriority.urgent,
        alarmMode: true,
        cardLayout: ReminderCardLayout.full,
      );

      Widget buildGrid() => wrap(
            SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ListenableBuilder(
                listenable: store,
                builder: (_, __) => DynamicReminderGrid(
                  store: store,
                  items: store.reminders,
                  onEditReminder: (_) {},
                  onSnoozeReminder: (_) {},
                  onToggleComplete: (_) {},
                  onDeleteReminder: (_) {},
                ),
              ),
            ),
          );

      await tester.pumpWidget(buildGrid());
      await tester.pump(const Duration(milliseconds: 200));

      final fullWidth = tester.getSize(find.byType(Dismissible).first).width;
      expect(fullWidth, closeTo(350, 1)); // 390 - 2*20 padding

      // Switch urgent card Full -> Compact (even alone, it MUST resize!)
      await store.updateReminder(
        urgent.copyWith(cardLayout: ReminderCardLayout.compact),
      );
      await tester.pump(const Duration(milliseconds: 200));

      final compactWidth = tester.getSize(find.byType(Dismissible).first).width;
      expect(compactWidth, lessThan(fullWidth * 0.55));
      expect(find.text('SLIDE'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Switch back Compact -> Full
      await store.updateReminder(
        urgent.copyWith(cardLayout: ReminderCardLayout.full),
      );
      await tester.pump(const Duration(milliseconds: 200));

      final restoredWidth =
          tester.getSize(find.byType(Dismissible).first).width;
      expect(restoredWidth, closeTo(350, 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('SettingsScreen shows app logo, developer credit SAISRIRAM S, v2.5.1 and hourly controls',
        (tester) async {
      await setPhoneSurface(tester);
      final store = await createEmptyStore();
      await store.updateSettings(store.settings.copyWith(userName: 'Alex'));

      await tester.pumpWidget(wrap(SettingsScreen(store: store)));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Hourly Random Reminders'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Hourly Random Reminders'), findsOneWidget);
      expect(find.text('±15m'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('SAISRIRAM S'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('REMAINDER'), findsOneWidget);
      expect(find.text('SAISRIRAM S'), findsOneWidget);
      expect(find.text('v2.5.1'), findsOneWidget);
      expect(find.bySemanticsLabel('REMAINDER logo'), findsOneWidget);
      expect(find.bySemanticsLabel('!!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
