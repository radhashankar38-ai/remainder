import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';
import '../models/category.dart';
import '../models/reminder.dart';

class LocalStorageService {
  static const String _remindersKey = 'pulse_reminders_v2';
  static const String _categoriesKey = 'pulse_categories_v2';
  static const String _settingsKey = 'pulse_settings_v1';
  static const String _seededKey = 'pulse_seeded_v2';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<void> seedIfNeeded() async {
    final prefs = await _getPrefs();
    final alreadySeeded = prefs.getBool(_seededKey) ?? false;
    if (!alreadySeeded) {
      await saveCategories(defaultCategories());
      await saveReminders(const []);
      await saveSettings(const AppSettings());
      await prefs.setBool(_seededKey, true);
    }
  }

  Future<List<Reminder>> loadReminders() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_remindersKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Reminder.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveReminders(List<Reminder> reminders) async {
    final prefs = await _getPrefs();
    final encoded = jsonEncode(reminders.map((r) => r.toJson()).toList());
    await prefs.setString(_remindersKey, encoded);
  }

  Future<List<CategoryItem>> loadCategories() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_categoriesKey);
    if (raw == null || raw.isEmpty) return defaultCategories();
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => CategoryItem.fromJson(e as Map<String, dynamic>))
        .map((c) => c.id == 'work' && c.subtitle == '1 due today'
            ? c.copyWith(subtitle: 'Projects, meetings & deadlines')
            : c)
        .toList();
  }

  Future<void> saveCategories(List<CategoryItem> categories) async {
    final prefs = await _getPrefs();
    final encoded = jsonEncode(categories.map((c) => c.toJson()).toList());
    await prefs.setString(_categoriesKey, encoded);
  }

  Future<AppSettings> loadSettings() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return const AppSettings();
    return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await _getPrefs();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  Future<void> resetAllData() async {
    final prefs = await _getPrefs();
    await saveCategories(defaultCategories());
    await saveReminders(const []);
    await saveSettings(const AppSettings());
    await prefs.setBool(_seededKey, true);
  }

  Future<void> resetToDemoData() async {
    final prefs = await _getPrefs();
    await saveCategories(defaultCategories());
    await saveReminders(defaultReminders());
    await saveSettings(const AppSettings());
    await prefs.setBool(_seededKey, true);
  }

  String exportAllAsJson({
    required List<Reminder> reminders,
    required List<CategoryItem> categories,
    required AppSettings settings,
  }) {
    return const JsonEncoder.withIndent('  ').convert({
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'categories': categories.map((c) => c.toJson()).toList(),
      'reminders': reminders.map((r) => r.toJson()).toList(),
      'settings': settings.toJson(),
    });
  }

  ({
    List<Reminder> reminders,
    List<CategoryItem> categories,
    AppSettings settings,
  }) parseImportJson(String rawJson) {
    final map = jsonDecode(rawJson) as Map<String, dynamic>;
    final categories = (map['categories'] as List<dynamic>? ?? [])
        .map((e) => CategoryItem.fromJson(e as Map<String, dynamic>))
        .toList();
    final reminders = (map['reminders'] as List<dynamic>? ?? [])
        .map((e) => Reminder.fromJson(e as Map<String, dynamic>))
        .toList();
    final settings = map['settings'] != null
        ? AppSettings.fromJson(map['settings'] as Map<String, dynamic>)
        : const AppSettings();
    return (
      reminders: reminders,
      categories: categories,
      settings: settings,
    );
  }

  static List<CategoryItem> defaultCategories() => const [
        CategoryItem(
          id: 'personal',
          name: 'Personal',
          subtitle: 'Bills, errands & daily life',
          iconKey: 'person',
          colorValue: 0xFFFFFFFF,
          isSystem: true,
          sortOrder: 0,
        ),
        CategoryItem(
          id: 'work',
          name: 'Work',
          subtitle: 'Projects, meetings & deadlines',
          iconKey: 'work',
          colorValue: 0xFFD4D4D4,
          isSystem: true,
          sortOrder: 1,
        ),
        CategoryItem(
          id: 'health',
          name: 'Health',
          subtitle: 'Workouts, habits & wellness',
          iconKey: 'favorite',
          colorValue: 0xFFA3A3A3,
          isSystem: true,
          sortOrder: 2,
        ),
        CategoryItem(
          id: 'errands',
          name: 'Errands',
          subtitle: 'Plants & local pickups',
          iconKey: 'shopping_bag',
          colorValue: 0xFF737373,
          isSystem: true,
          sortOrder: 3,
        ),
      ];

  /// Seed reminders matching the Stitch mockups (11 active across 4 categories).
  static List<Reminder> defaultReminders() {
    final now = DateTime.now();
    DateTime atDay(int offsetDays, int hour, int minute) {
      return DateTime(now.year, now.month, now.day + offsetDays, hour, minute);
    }

    return [
      // --- Overdue (2) ---
      Reminder(
        id: 'rem_electric_bill',
        title: 'Pay monthly electric bill',
        notes: 'Auto-pay disabled this month — check meter reading',
        categoryId: 'personal',
        dueDate: atDay(-1, 8, 0),
        priority: ReminderPriority.urgent,
        alarmMode: true,
        isFlagged: true,
        tags: const ['bills'],
        subtasks: const [
          Subtask(id: 'st_1', title: 'Check meter reading'),
          Subtask(id: 'st_2', title: 'Submit payment online'),
        ],
        createdAt: atDay(-4, 10, 0),
        updatedAt: atDay(-1, 8, 0),
      ),
      Reminder(
        id: 'rem_library_books',
        title: 'Return overdue library books',
        notes: 'Drop off at Main Branch return slot before fees accrue',
        categoryId: 'personal',
        dueDate: atDay(-1, 14, 0),
        priority: ReminderPriority.high,
        tags: const ['errands'],
        createdAt: atDay(-5, 9, 30),
        updatedAt: atDay(-1, 14, 0),
      ),

      // --- Today (3 remaining today + electric bill featured = 4 focus items) ---
      Reminder(
        id: 'rem_q4_expense',
        title: 'Submit Q4 expense report',
        notes: 'Attach hotel & flight receipts from Seattle',
        categoryId: 'work',
        dueDate: atDay(0, 17, 0),
        priority: ReminderPriority.high,
        tags: const ['finance', 'q4'],
        subtasks: const [
          Subtask(id: 'st_3', title: 'Attach flight receipt', isCompleted: true),
          Subtask(id: 'st_4', title: 'Attach hotel invoice'),
        ],
        createdAt: atDay(-2, 11, 0),
        updatedAt: atDay(0, 9, 0),
      ),
      Reminder(
        id: 'rem_blood_pressure',
        title: 'Evening blood pressure check',
        notes: 'Rest 5 minutes before taking reading',
        categoryId: 'health',
        dueDate: atDay(0, 18, 30),
        priority: ReminderPriority.medium,
        recurrence: RecurrenceFrequency.daily,
        recurrenceInterval: 1,
        tags: const ['habit'],
        createdAt: atDay(-7, 18, 30),
        updatedAt: atDay(0, 8, 0),
      ),
      Reminder(
        id: 'rem_water_ferns',
        title: 'Water indoor ferns',
        notes: 'Check soil moisture first, mist leaves lightly',
        categoryId: 'errands',
        dueDate: atDay(0, 20, 0),
        priority: ReminderPriority.low,
        recurrence: RecurrenceFrequency.weekly,
        recurrenceInterval: 2,
        tags: const ['home'],
        createdAt: atDay(-14, 20, 0),
        updatedAt: atDay(0, 8, 0),
      ),

      // --- Upcoming (6) ---
      Reminder(
        id: 'rem_passport_renew',
        title: 'Renew passport before summer trip',
        notes: 'Bring old passport, DS-82 form, and 2x2 photo',
        categoryId: 'personal',
        dueDate: atDay(1, 9, 0),
        priority: ReminderPriority.urgent,
        alarmMode: true,
        isFlagged: true,
        tags: const ['travel', 'docs'],
        recurrence: RecurrenceFrequency.weekly,
        recurrenceInterval: 2,
        recurrenceWeekdays: const [1, 3, 5],
        createdAt: atDay(-3, 12, 0),
        updatedAt: atDay(-1, 15, 0),
      ),
      Reminder(
        id: 'rem_design_sync',
        title: 'Prep slides for sprint review',
        notes: 'Highlight Bento UI polish and local storage benchmarks',
        categoryId: 'work',
        dueDate: atDay(1, 11, 0),
        priority: ReminderPriority.high,
        tags: const ['slides'],
        createdAt: atDay(-1, 16, 0),
        updatedAt: atDay(-1, 16, 0),
      ),
      Reminder(
        id: 'rem_dental_check',
        title: 'Book routine dental cleaning',
        notes: 'Call Oakwood Dental for morning slot next month',
        categoryId: 'health',
        dueDate: atDay(2, 10, 30),
        priority: ReminderPriority.medium,
        tags: const ['checkup'],
        createdAt: atDay(-2, 14, 0),
        updatedAt: atDay(-2, 14, 0),
      ),
      Reminder(
        id: 'rem_backup_drive',
        title: 'Run encrypted backup to SSD',
        notes: 'Archive photos and project repositories',
        categoryId: 'personal',
        dueDate: atDay(3, 19, 0),
        priority: ReminderPriority.low,
        recurrence: RecurrenceFrequency.monthly,
        recurrenceInterval: 1,
        tags: const ['backup'],
        createdAt: atDay(-6, 19, 0),
        updatedAt: atDay(-6, 19, 0),
      ),
      Reminder(
        id: 'rem_client_invoice',
        title: 'Send monthly retainer invoice',
        notes: 'Confirm December consulting hours before exporting PDF',
        categoryId: 'work',
        dueDate: atDay(4, 15, 0),
        priority: ReminderPriority.medium,
        recurrence: RecurrenceFrequency.monthly,
        recurrenceInterval: 1,
        tags: const ['finance', 'bills'],
        createdAt: atDay(-5, 11, 30),
        updatedAt: atDay(-5, 11, 30),
      ),
      Reminder(
        id: 'rem_car_service',
        title: 'Schedule tire rotation & oil check',
        notes: 'Check service coupon in email before booking',
        categoryId: 'personal',
        dueDate: atDay(6, 9, 0),
        priority: ReminderPriority.low,
        tags: const ['car'],
        createdAt: atDay(-4, 17, 0),
        updatedAt: atDay(-4, 17, 0),
      ),
    ];
  }
}
