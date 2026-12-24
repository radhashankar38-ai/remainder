import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/app_settings.dart';
import '../models/category.dart';
import '../models/reminder.dart';
import '../services/dynamic_icon_service.dart';
import '../services/home_widget_service.dart';
import '../services/local_storage_service.dart';
import '../services/notification_alarm_service.dart';

class ReminderStore extends ChangeNotifier {
  ReminderStore({
    LocalStorageService? storage,
    NotificationAlarmService? notifications,
  })  : _storage = storage ?? LocalStorageService(),
        notifications = notifications ?? NotificationAlarmService();

  final LocalStorageService _storage;
  final NotificationAlarmService notifications;
  final Uuid _uuid = const Uuid();

  bool _isInitialized = false;
  List<Reminder> _reminders = [];
  List<CategoryItem> _categories = [];
  AppSettings _settings = const AppSettings();

  SmartFilter _activeFilter = SmartFilter.today;
  String? _selectedCategoryId;
  String _searchQuery = '';
  ReminderSort _sortBy = ReminderSort.dueTime;
  ReminderPriority? _priorityFilter;
  String? _tagFilter;

  Reminder? _lastDeletedReminder;
  int? _lastDeletedIndex;
  final Map<String, String> _spawnedRecurringByParent = {};

  // --- Getters ---
  bool get isInitialized => _isInitialized;
  List<Reminder> get reminders => List.unmodifiable(_reminders);
  List<CategoryItem> get categories => List.unmodifiable(_categories);
  AppSettings get settings => _settings;

  SmartFilter get activeFilter => _activeFilter;
  String? get selectedCategoryId => _selectedCategoryId;
  String get searchQuery => _searchQuery;
  ReminderSort get sortBy => _sortBy;
  ReminderPriority? get priorityFilter => _priorityFilter;
  String? get tagFilter => _tagFilter;
  Reminder? get lastDeletedReminder => _lastDeletedReminder;

  List<String> get allTags {
    final set = <String>{};
    for (final r in _reminders) {
      set.addAll(r.tags);
    }
    final list = set.toList()..sort();
    return list;
  }

  int get activeCount => _reminders.where((r) => !r.isCompleted).length;

  int get completedCount => _reminders.where((r) => r.isCompleted).length;

  int get overdueCount => _reminders.where((r) => r.isOverdue).length;

  int get upcomingCount => _reminders.where((r) => r.isUpcoming).length;

  /// Active reminders due today (not overdue unless still today).
  int get todayCount =>
      _reminders.where((r) => !r.isCompleted && r.isDueToday).length;

  /// Total reminders scheduled for today (completed + incomplete).
  int get todayTotalCount => _reminders.where((r) => r.isDueToday).length;

  int get todayCompletedCount =>
      _reminders.where((r) => r.isCompleted && r.isDueToday).length;

  /// Unique reminders in the active daily scope (due today or overdue).
  int get iconScopeTotalCount =>
      _reminders.where((r) => r.isDueToday || r.isOverdue).length;

  int get urgentTodayOrOverdueCount => _reminders
      .where(
        (r) =>
            !r.isCompleted &&
            r.priority == ReminderPriority.urgent &&
            (r.isDueToday || r.isOverdue),
      )
      .length;

  Reminder? get nextDueToday {
    final list = _reminders
        .where((r) => !r.isCompleted && r.isDueToday)
        .toList()
      ..sort((a, b) => a.effectiveDueDate.compareTo(b.effectiveDueDate));
    return list.isEmpty ? null : list.first;
  }

  int activeCountForCategory(String categoryId) => _reminders
      .where((r) => !r.isCompleted && r.categoryId == categoryId)
      .length;

  int dueTodayCountForCategory(String categoryId) => _reminders
      .where(
        (r) => !r.isCompleted && r.categoryId == categoryId && r.isDueToday,
      )
      .length;

  CategoryItem? categoryById(String id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<Reminder> get filteredReminders {
    Iterable<Reminder> result = _reminders;

    // Category scope (overrides smart filter completed/active slightly when inspecting a list)
    if (_selectedCategoryId != null) {
      result = result.where((r) => r.categoryId == _selectedCategoryId);
    }

    // Smart filter
    switch (_activeFilter) {
      case SmartFilter.today:
        result = result.where(
          (r) =>
              (_settings.showCompletedInLists || !r.isCompleted) &&
              (r.isDueToday || r.isOverdue),
        );
      case SmartFilter.upcoming:
        result = result.where(
          (r) =>
              (_settings.showCompletedInLists || !r.isCompleted) &&
              r.isUpcoming,
        );
      case SmartFilter.overdue:
        result = result.where((r) => r.isOverdue);
      case SmartFilter.all:
        if (!_settings.showCompletedInLists) {
          result = result.where((r) => !r.isCompleted);
        }
      case SmartFilter.completed:
        result = result.where((r) => r.isCompleted);
    }

    // Priority filter
    if (_priorityFilter != null) {
      result = result.where((r) => r.priority == _priorityFilter);
    }

    // Tag filter
    if (_tagFilter != null && _tagFilter!.isNotEmpty) {
      result = result.where((r) => r.tags.contains(_tagFilter));
    }

    // Search query (supports "#tag" syntax too)
    final q = _searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      final tagNeedle = q.startsWith('#') ? q.substring(1) : q;
      result = result.where((r) {
        final inTitle = r.title.toLowerCase().contains(q);
        final inNotes = r.notes.toLowerCase().contains(q);
        final inTags = r.tags.any((t) => t.toLowerCase().contains(tagNeedle));
        return inTitle || inNotes || inTags;
      });
    }

    final list = result.toList();
    list.sort((a, b) {
      // Incomplete before completed in mixed views
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      switch (_sortBy) {
        case ReminderSort.dueTime:
          final cmp = a.effectiveDueDate.compareTo(b.effectiveDueDate);
          if (cmp != 0) return cmp;
          return b.priority.index.compareTo(a.priority.index);
        case ReminderSort.priority:
          final cmp = b.priority.index.compareTo(a.priority.index);
          if (cmp != 0) return cmp;
          return a.effectiveDueDate.compareTo(b.effectiveDueDate);
        case ReminderSort.createdAt:
          return b.createdAt.compareTo(a.createdAt);
        case ReminderSort.title:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }
    });
    return list;
  }

  /// Current dynamic status icon state (single source of truth).
  DynamicIconState get iconState => DynamicIconService.currentState;

  // --- Lifecycle ---
  Future<void> initialize() async {
    await _storage.seedIfNeeded();
    _categories = await _storage.loadCategories();
    _categories.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    _reminders = await _storage.loadReminders();
    _settings = await _storage.loadSettings();
    _sortBy = _settings.defaultSort;
    _isInitialized = true;
    final widgetDoneIds = await HomeWidgetService.consumePendingCompletions();
    if (widgetDoneIds.isNotEmpty) {
      var changed = false;
      for (final id in widgetDoneIds) {
        final idx = _reminders.indexWhere((r) => r.id == id && !r.isCompleted);
        if (idx != -1) {
          _reminders[idx] = _reminders[idx].copyWith(
            isCompleted: true,
            updatedAt: DateTime.now(),
          );
          changed = true;
        }
      }
      if (changed) {
        await _storage.saveReminders(_reminders);
      }
    }
    _syncDynamicIcon();
    notifications.onMinuteTick = () {
      final prev = DynamicIconService.currentState;
      _syncDynamicIcon();
      if (DynamicIconService.currentState != prev) {
        notifyListeners();
      }
    };
    notifyListeners();
    await notifications.initialize(
      reminders: List.unmodifiable(_reminders),
      settings: _settings,
    );
  }

  void _syncDynamicIcon() {
    DynamicIconService.sync(
      scopeCompleted: todayCompletedCount,
      scopeTotal: iconScopeTotalCount,
      allCompleted: completedCount,
      allTotal: _reminders.length,
    );
    HomeWidgetService.sync(
      reminders: List.unmodifiable(_reminders),
      todayActive: todayCount,
      todayDone: todayCompletedCount,
      todayTotal: todayTotalCount,
      overdueCount: overdueCount,
      upcomingCount: upcomingCount,
      urgentTodayOrOverdueCount: urgentTodayOrOverdueCount,
      nextDueToday: nextDueToday,
      use24Hour: _settings.use24HourFormat,
    );
  }

  void _syncEffects() {
    _syncDynamicIcon();
    notifications.updateSnapshot(
      reminders: List.unmodifiable(_reminders),
      settings: _settings,
    );
  }

  @override
  void dispose() {
    notifications.dispose();
    super.dispose();
  }

  // --- Filters & Search ---
  void setActiveFilter(SmartFilter filter) {
    if (_activeFilter == filter) return;
    _activeFilter = filter;
    notifyListeners();
  }

  void setSelectedCategory(String? categoryId) {
    if (_selectedCategoryId == categoryId) return;
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setSortBy(ReminderSort sort) {
    if (_sortBy == sort) return;
    _sortBy = sort;
    notifyListeners();
  }

  void setPriorityFilter(ReminderPriority? priority) {
    if (_priorityFilter == priority) return;
    _priorityFilter = priority;
    notifyListeners();
  }

  void setTagFilter(String? tag) {
    if (_tagFilter == tag) return;
    _tagFilter = tag;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _priorityFilter = null;
    _tagFilter = null;
    _selectedCategoryId = null;
    _sortBy = _settings.defaultSort;
    notifyListeners();
  }

  /// Deterministically picks a card layout for a newly created reminder based
  /// on its priority/alarm state and open slots in the existing layout, without
  /// ever altering any existing reminder's saved layout.
  ReminderCardLayout _assignCardLayoutForNew({
    required ReminderPriority priority,
    required bool alarmMode,
    required List<Subtask> subtasks,
    ReminderCardLayout? preferred,
  }) {
    if (preferred != null) {
      return preferred;
    }
    if (priority == ReminderPriority.urgent || alarmMode) {
      return ReminderCardLayout.full;
    }
    if (subtasks.isNotEmpty) {
      return ReminderCardLayout.full;
    }
    // Check if the previous non-completed reminder left an unpaired compact slot
    final existingActive = _reminders.where((r) => !r.isCompleted).toList();
    var trailingCompactRun = 0;
    for (var i = existingActive.length - 1; i >= 0; i--) {
      if (existingActive[i].resolvedCardLayout == ReminderCardLayout.compact) {
        trailingCompactRun++;
      } else {
        break;
      }
    }
    if (trailingCompactRun.isOdd) {
      return ReminderCardLayout.compact;
    }
    return ReminderCardLayout.inferDefault(
      priority: priority,
      alarmMode: alarmMode,
      hasSubtasks: subtasks.isNotEmpty,
    );
  }

  // --- Reminder CRUD ---
  Future<Reminder> addReminder({
    required String title,
    String notes = '',
    required String categoryId,
    required DateTime dueDate,
    bool hasTime = true,
    ReminderPriority priority = ReminderPriority.medium,
    bool alarmMode = false,
    bool isFlagged = false,
    List<String> tags = const [],
    List<Subtask> subtasks = const [],
    RecurrenceFrequency recurrence = RecurrenceFrequency.none,
    int recurrenceInterval = 1,
    List<int> recurrenceWeekdays = const [],
    ReminderCardLayout? cardLayout,
  }) async {
    final now = DateTime.now();
    final assignedLayout = _assignCardLayoutForNew(
      priority: priority,
      alarmMode: alarmMode,
      subtasks: subtasks,
      preferred: cardLayout,
    );
    final reminder = Reminder(
      id: _uuid.v4(),
      title: title.trim(),
      notes: notes.trim(),
      categoryId: categoryId,
      dueDate: dueDate,
      hasTime: hasTime,
      priority: priority,
      alarmMode: alarmMode,
      isFlagged: isFlagged,
      tags: _normalizeTags(tags),
      subtasks: subtasks,
      recurrence: recurrence,
      recurrenceInterval: recurrenceInterval.clamp(1, 365),
      recurrenceWeekdays: recurrenceWeekdays,
      cardLayout: assignedLayout,
      createdAt: now,
      updatedAt: now,
    );
    _reminders.add(reminder);
    notifyListeners();
    _syncEffects();
    await _storage.saveReminders(_reminders);
    return reminder;
  }

  Future<void> updateReminder(Reminder updated) async {
    final index = _reminders.indexWhere((r) => r.id == updated.id);
    if (index == -1) return;
    _reminders[index] = updated.copyWith(
      tags: _normalizeTags(updated.tags),
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    _syncEffects();
    await _storage.saveReminders(_reminders);
  }

  Future<void> toggleComplete(String id) async {
    final index = _reminders.indexWhere((r) => r.id == id);
    if (index == -1) return;
    final current = _reminders[index];
    final nextDone = !current.isCompleted;
    final now = DateTime.now();
    _reminders[index] = current.copyWith(
      isCompleted: nextDone,
      completedAt: nextDone ? now : null,
      clearCompletedAt: !nextDone,
      clearSnoozedUntil: nextDone,
      updatedAt: now,
    );

    if (nextDone && current.recurrence != RecurrenceFrequency.none) {
      // Spawn the next recurring occurrence automatically.
      final nextDue = _computeNextOccurrence(current);
      final nextReminder = current.copyWith(
        id: _uuid.v4(),
        dueDate: nextDue,
        isCompleted: false,
        clearCompletedAt: true,
        clearSnoozedUntil: true,
        subtasks: current.subtasks
            .map((s) => s.copyWith(id: _uuid.v4(), isCompleted: false))
            .toList(),
        createdAt: now,
        updatedAt: now,
      );
      _reminders.add(nextReminder);
      _spawnedRecurringByParent[current.id] = nextReminder.id;
    } else if (!nextDone) {
      // If user undoes completion of a recurring task, remove the auto-spawned copy.
      final spawnedId = _spawnedRecurringByParent.remove(current.id);
      if (spawnedId != null) {
        _reminders.removeWhere((r) => r.id == spawnedId && !r.isCompleted);
      }
    }

    notifyListeners();
    _syncEffects();
    await _storage.saveReminders(_reminders);
  }

  DateTime _computeNextOccurrence(Reminder r) {
    final base = r.dueDate;
    final interval = r.recurrenceInterval.clamp(1, 365);
    switch (r.recurrence) {
      case RecurrenceFrequency.none:
        return base;
      case RecurrenceFrequency.daily:
        return DateTime(
          base.year,
          base.month,
          base.day + interval,
          base.hour,
          base.minute,
        );
      case RecurrenceFrequency.weekly:
        final weekdays = r.recurrenceWeekdays.toList()..sort();
        if (weekdays.isEmpty) {
          return DateTime(
            base.year,
            base.month,
            base.day + 7 * interval,
            base.hour,
            base.minute,
          );
        }
        // Look for another selected weekday later in the same week first.
        for (final wd in weekdays) {
          if (wd > base.weekday) {
            return DateTime(
              base.year,
              base.month,
              base.day + (wd - base.weekday),
              base.hour,
              base.minute,
            );
          }
        }
        // Otherwise jump `interval` weeks to the first selected weekday.
        final daysToWeekStart = base.weekday - 1;
        final monday = DateTime(
          base.year,
          base.month,
          base.day - daysToWeekStart,
          base.hour,
          base.minute,
        );
        return DateTime(
          monday.year,
          monday.month,
          monday.day + (7 * interval) + (weekdays.first - 1),
          base.hour,
          base.minute,
        );
      case RecurrenceFrequency.monthly:
        final targetMonthIndex = (base.month - 1) + interval;
        final targetYear = base.year + (targetMonthIndex ~/ 12);
        final targetMonth = (targetMonthIndex % 12) + 1;
        final lastDayOfMonth = DateTime(targetYear, targetMonth + 1, 0).day;
        final clampedDay = base.day.clamp(1, lastDayOfMonth);
        return DateTime(
          targetYear,
          targetMonth,
          clampedDay,
          base.hour,
          base.minute,
        );
    }
  }

  Future<void> toggleFlag(String id) async {
    final index = _reminders.indexWhere((r) => r.id == id);
    if (index == -1) return;
    final current = _reminders[index];
    _reminders[index] = current.copyWith(
      isFlagged: !current.isFlagged,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    await _storage.saveReminders(_reminders);
  }

  Future<void> snoozeReminder(String id, Duration offset) async {
    final index = _reminders.indexWhere((r) => r.id == id);
    if (index == -1) return;
    final current = _reminders[index];
    final base = current.effectiveDueDate.isAfter(DateTime.now())
        ? current.effectiveDueDate
        : DateTime.now();
    _reminders[index] = current.copyWith(
      snoozedUntil: base.add(offset),
      isCompleted: false,
      clearCompletedAt: true,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    _syncEffects();
    await _storage.saveReminders(_reminders);
  }

  Future<void> rescheduleReminder(
    String id,
    DateTime newDateTime, {
    bool clearSnooze = true,
  }) async {
    final index = _reminders.indexWhere((r) => r.id == id);
    if (index == -1) return;
    final current = _reminders[index];
    _reminders[index] = current.copyWith(
      dueDate: newDateTime,
      snoozedUntil: clearSnooze ? null : current.snoozedUntil,
      clearSnoozedUntil: clearSnooze,
      isCompleted: false,
      clearCompletedAt: true,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    _syncEffects();
    await _storage.saveReminders(_reminders);
  }

  Future<Reminder?> duplicateReminder(String id) async {
    final index = _reminders.indexWhere((r) => r.id == id);
    if (index == -1) return null;
    final original = _reminders[index];
    final now = DateTime.now();
    final copy = original.copyWith(
      id: _uuid.v4(),
      title: '${original.title} (Copy)',
      isCompleted: false,
      clearCompletedAt: true,
      clearSnoozedUntil: true,
      subtasks: original.subtasks
          .map((s) => s.copyWith(id: _uuid.v4(), isCompleted: false))
          .toList(),
      createdAt: now,
      updatedAt: now,
    );
    _reminders.insert(index + 1, copy);
    notifyListeners();
    _syncEffects();
    await _storage.saveReminders(_reminders);
    return copy;
  }

  Future<void> deleteReminder(String id) async {
    final index = _reminders.indexWhere((r) => r.id == id);
    if (index == -1) return;
    _lastDeletedReminder = _reminders[index];
    _lastDeletedIndex = index;
    _reminders.removeAt(index);
    notifyListeners();
    _syncEffects();
    await _storage.saveReminders(_reminders);
  }

  Future<void> undoDelete() async {
    final deleted = _lastDeletedReminder;
    if (deleted == null) return;
    final insertAt = (_lastDeletedIndex ?? _reminders.length)
        .clamp(0, _reminders.length);
    _reminders.insert(insertAt, deleted);
    _lastDeletedReminder = null;
    _lastDeletedIndex = null;
    notifyListeners();
    _syncEffects();
    await _storage.saveReminders(_reminders);
  }

  Future<void> toggleSubtask(String reminderId, String subtaskId) async {
    final index = _reminders.indexWhere((r) => r.id == reminderId);
    if (index == -1) return;
    final current = _reminders[index];
    final updatedSubtasks = current.subtasks
        .map((s) =>
            s.id == subtaskId ? s.copyWith(isCompleted: !s.isCompleted) : s)
        .toList();
    _reminders[index] = current.copyWith(
      subtasks: updatedSubtasks,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    await _storage.saveReminders(_reminders);
  }

  Future<int> clearCompleted() async {
    final before = _reminders.length;
    _reminders.removeWhere((r) => r.isCompleted);
    final removed = before - _reminders.length;
    if (removed > 0) {
      notifyListeners();
      _syncEffects();
      await _storage.saveReminders(_reminders);
    }
    return removed;
  }

  // --- Category CRUD ---
  Future<CategoryItem> addCategory({
    required String name,
    String subtitle = '',
    required String iconKey,
    required int colorValue,
  }) async {
    final category = CategoryItem(
      id: _uuid.v4(),
      name: name.trim(),
      subtitle: subtitle.trim(),
      iconKey: iconKey,
      colorValue: colorValue,
      isSystem: false,
      sortOrder: _categories.length,
    );
    _categories.add(category);
    notifyListeners();
    await _storage.saveCategories(_categories);
    return category;
  }

  Future<void> updateCategory(CategoryItem updated) async {
    final index = _categories.indexWhere((c) => c.id == updated.id);
    if (index == -1) return;
    _categories[index] = updated;
    notifyListeners();
    await _storage.saveCategories(_categories);
  }

  Future<void> deleteCategory(String id, {String fallbackId = 'personal'}) async {
    final index = _categories.indexWhere((c) => c.id == id);
    if (index == -1) return;
    if (_categories[index].isSystem) return;
    _categories.removeAt(index);
    // Reassign reminders from deleted category to fallbackId
    var moved = false;
    for (var i = 0; i < _reminders.length; i++) {
      if (_reminders[i].categoryId == id) {
        _reminders[i] = _reminders[i].copyWith(categoryId: fallbackId);
        moved = true;
      }
    }
    if (_selectedCategoryId == id) {
      _selectedCategoryId = null;
    }
    notifyListeners();
    await _storage.saveCategories(_categories);
    if (moved) await _storage.saveReminders(_reminders);
  }

  // --- Settings ---
  Future<void> updateSettings(AppSettings next) async {
    _settings = next;
    _sortBy = next.defaultSort;
    notifyListeners();
    _syncEffects();
    await _storage.saveSettings(next);
  }

  // --- Data Management ---
  Future<void> resetAllData() async {
    await _storage.resetAllData();
    _categories = await _storage.loadCategories();
    _reminders = await _storage.loadReminders();
    _settings = await _storage.loadSettings();
    _activeFilter = SmartFilter.today;
    _selectedCategoryId = null;
    _searchQuery = '';
    _priorityFilter = null;
    _tagFilter = null;
    _lastDeletedReminder = null;
    _lastDeletedIndex = null;
    _spawnedRecurringByParent.clear();
    _sortBy = _settings.defaultSort;
    notifyListeners();
    _syncEffects();
  }

  Future<void> resetToDemoData() async {
    await _storage.resetToDemoData();
    _categories = await _storage.loadCategories();
    _reminders = await _storage.loadReminders();
    _settings = await _storage.loadSettings();
    _activeFilter = SmartFilter.today;
    _selectedCategoryId = null;
    _searchQuery = '';
    _priorityFilter = null;
    _tagFilter = null;
    _lastDeletedReminder = null;
    _lastDeletedIndex = null;
    _spawnedRecurringByParent.clear();
    _sortBy = _settings.defaultSort;
    notifyListeners();
    _syncEffects();
  }

  String exportJson() => _storage.exportAllAsJson(
        reminders: _reminders,
        categories: _categories,
        settings: _settings,
      );

  Future<void> importJson(String rawJson) async {
    final parsed = _storage.parseImportJson(rawJson);
    if (parsed.categories.isNotEmpty) {
      _categories = parsed.categories;
      await _storage.saveCategories(_categories);
    }
    _reminders = parsed.reminders;
    _settings = parsed.settings;
    if (_selectedCategoryId != null &&
        categoryById(_selectedCategoryId!) == null) {
      _selectedCategoryId = null;
    }
    _lastDeletedReminder = null;
    _lastDeletedIndex = null;
    _spawnedRecurringByParent.clear();
    _sortBy = _settings.defaultSort;
    await _storage.saveReminders(_reminders);
    await _storage.saveSettings(_settings);
    notifyListeners();
    _syncEffects();
  }

  List<String> _normalizeTags(List<String> tags) {
    final seen = <String>{};
    final out = <String>[];
    for (final raw in tags) {
      final clean = raw.trim().replaceFirst(RegExp(r'^#+'), '').toLowerCase();
      if (clean.isNotEmpty && seen.add(clean)) {
        out.add(clean);
      }
    }
    return out;
  }
}
