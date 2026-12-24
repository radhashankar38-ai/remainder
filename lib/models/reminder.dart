import 'package:flutter/foundation.dart';

enum ReminderPriority {
  low('Low'),
  medium('Medium'),
  high('High'),
  urgent('Urgent');

  const ReminderPriority(this.label);
  final String label;

  static ReminderPriority fromName(String? value) {
    return ReminderPriority.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ReminderPriority.medium,
    );
  }
}

enum RecurrenceFrequency {
  none('None', ''),
  daily('Daily', 'days'),
  weekly('Weekly', 'wks'),
  monthly('Monthly', 'mos');

  const RecurrenceFrequency(this.label, this.unitLabel);
  final String label;
  final String unitLabel;

  static RecurrenceFrequency fromName(String? value) {
    return RecurrenceFrequency.values.firstWhere(
      (e) => e.name == value,
      orElse: () => RecurrenceFrequency.none,
    );
  }
}

enum SmartFilter {
  today('Today'),
  upcoming('Upcoming'),
  overdue('Overdue'),
  all('All'),
  completed('Completed');

  const SmartFilter(this.label);
  final String label;
}

enum ReminderSort {
  dueTime('Due Time'),
  priority('Priority'),
  createdAt('Created'),
  title('Title');

  const ReminderSort(this.label);
  final String label;

  static ReminderSort fromName(String? value) {
    return ReminderSort.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ReminderSort.dueTime,
    );
  }
}

/// Persisted static bento layout size assigned per reminder card.
///
/// Stored on each [Reminder] so adding a new card never reshuffles or disturbs
/// the size or position of existing cards.
enum ReminderCardLayout {
  compact('Compact', 2),
  full('Full', 4);

  const ReminderCardLayout(this.label, this.columnSpan);
  final String label;
  final int columnSpan;

  static ReminderCardLayout? fromNameOrNull(String? value) {
    if (value == null) return null;
    for (final e in ReminderCardLayout.values) {
      if (e.name == value) return e;
    }
    return null;
  }

  static ReminderCardLayout inferDefault({
    required ReminderPriority priority,
    required bool alarmMode,
    bool hasSubtasks = false,
  }) {
    if (priority == ReminderPriority.urgent ||
        alarmMode ||
        priority == ReminderPriority.high ||
        hasSubtasks) {
      return ReminderCardLayout.full;
    }
    return ReminderCardLayout.compact;
  }
}

@immutable
class Subtask {
  const Subtask({
    required this.id,
    required this.title,
    this.isCompleted = false,
  });

  final String id;
  final String title;
  final bool isCompleted;

  Subtask copyWith({String? id, String? title, bool? isCompleted}) {
    return Subtask(
      id: id ?? this.id,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'isCompleted': isCompleted,
      };

  factory Subtask.fromJson(Map<String, dynamic> json) => Subtask(
        id: json['id'] as String,
        title: json['title'] as String,
        isCompleted: json['isCompleted'] as bool? ?? false,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Subtask &&
          id == other.id &&
          title == other.title &&
          isCompleted == other.isCompleted;

  @override
  int get hashCode => Object.hash(id, title, isCompleted);
}

@immutable
class Reminder {
  const Reminder({
    required this.id,
    required this.title,
    this.notes = '',
    required this.categoryId,
    required this.dueDate,
    this.hasTime = true,
    this.priority = ReminderPriority.medium,
    this.alarmMode = false,
    this.isCompleted = false,
    this.completedAt,
    this.isFlagged = false,
    this.tags = const [],
    this.subtasks = const [],
    this.recurrence = RecurrenceFrequency.none,
    this.recurrenceInterval = 1,
    this.recurrenceWeekdays = const [],
    this.snoozedUntil,
    this.cardLayout,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String notes;
  final String categoryId;
  final DateTime dueDate;
  final bool hasTime;
  final ReminderPriority priority;
  final bool alarmMode;
  final bool isCompleted;
  final DateTime? completedAt;
  final bool isFlagged;
  final List<String> tags;
  final List<Subtask> subtasks;
  final RecurrenceFrequency recurrence;
  final int recurrenceInterval;
  /// ISO weekday integers: 1 = Monday .. 7 = Sunday.
  final List<int> recurrenceWeekdays;
  final DateTime? snoozedUntil;
  /// Persisted static bento size (null falls back to inferred priority default).
  final ReminderCardLayout? cardLayout;
  final DateTime createdAt;
  final DateTime updatedAt;

  ReminderCardLayout get resolvedCardLayout {
    return cardLayout ??
        ReminderCardLayout.inferDefault(
          priority: priority,
          alarmMode: alarmMode,
          hasSubtasks: subtasks.isNotEmpty,
        );
  }

  DateTime get effectiveDueDate => snoozedUntil ?? dueDate;

  bool get isSnoozed => snoozedUntil != null;

  bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool get isDueToday {
    final now = DateTime.now();
    return isSameDay(effectiveDueDate, now);
  }

  bool get isOverdue {
    if (isCompleted) return false;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    return effectiveDueDate.isBefore(todayStart) ||
        (isDueToday && effectiveDueDate.isBefore(now) && hasTime && !isSnoozed);
  }

  bool get isUpcoming {
    if (isCompleted) return false;
    final now = DateTime.now();
    final tomorrowStart = DateTime(now.year, now.month, now.day + 1);
    return !effectiveDueDate.isBefore(tomorrowStart);
  }

  String get recurrenceShortLabel {
    switch (recurrence) {
      case RecurrenceFrequency.none:
        return '';
      case RecurrenceFrequency.daily:
        return recurrenceInterval == 1 ? 'Daily' : 'Every ${recurrenceInterval}d';
      case RecurrenceFrequency.weekly:
        return recurrenceInterval == 1 ? 'Weekly' : 'Every ${recurrenceInterval}w';
      case RecurrenceFrequency.monthly:
        return recurrenceInterval == 1 ? 'Monthly' : 'Every ${recurrenceInterval}m';
    }
  }

  Reminder copyWith({
    String? id,
    String? title,
    String? notes,
    String? categoryId,
    DateTime? dueDate,
    bool? hasTime,
    ReminderPriority? priority,
    bool? alarmMode,
    bool? isCompleted,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    bool? isFlagged,
    List<String>? tags,
    List<Subtask>? subtasks,
    RecurrenceFrequency? recurrence,
    int? recurrenceInterval,
    List<int>? recurrenceWeekdays,
    DateTime? snoozedUntil,
    bool clearSnoozedUntil = false,
    ReminderCardLayout? cardLayout,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Reminder(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      categoryId: categoryId ?? this.categoryId,
      dueDate: dueDate ?? this.dueDate,
      hasTime: hasTime ?? this.hasTime,
      priority: priority ?? this.priority,
      alarmMode: alarmMode ?? this.alarmMode,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      isFlagged: isFlagged ?? this.isFlagged,
      tags: tags ?? this.tags,
      subtasks: subtasks ?? this.subtasks,
      recurrence: recurrence ?? this.recurrence,
      recurrenceInterval: recurrenceInterval ?? this.recurrenceInterval,
      recurrenceWeekdays: recurrenceWeekdays ?? this.recurrenceWeekdays,
      snoozedUntil:
          clearSnoozedUntil ? null : (snoozedUntil ?? this.snoozedUntil),
      cardLayout: cardLayout ?? this.cardLayout,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'notes': notes,
        'categoryId': categoryId,
        'dueDate': dueDate.toIso8601String(),
        'hasTime': hasTime,
        'priority': priority.name,
        'alarmMode': alarmMode,
        'isCompleted': isCompleted,
        'completedAt': completedAt?.toIso8601String(),
        'isFlagged': isFlagged,
        'tags': tags,
        'subtasks': subtasks.map((s) => s.toJson()).toList(),
        'recurrence': recurrence.name,
        'recurrenceInterval': recurrenceInterval,
        'recurrenceWeekdays': recurrenceWeekdays,
        'snoozedUntil': snoozedUntil?.toIso8601String(),
        'cardLayout': cardLayout?.name,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Reminder.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final priority = ReminderPriority.fromName(json['priority'] as String?);
    final alarmMode = json['alarmMode'] as bool? ?? false;
    final subtasks = (json['subtasks'] as List<dynamic>?)
            ?.map((e) => Subtask.fromJson(e as Map<String, dynamic>))
            .toList() ??
        const [];
    return Reminder(
      id: json['id'] as String,
      title: json['title'] as String,
      notes: json['notes'] as String? ?? '',
      categoryId: json['categoryId'] as String? ?? 'personal',
      dueDate: DateTime.tryParse(json['dueDate'] as String? ?? '') ?? now,
      hasTime: json['hasTime'] as bool? ?? true,
      priority: priority,
      alarmMode: alarmMode,
      isCompleted: json['isCompleted'] as bool? ?? false,
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'] as String)
          : null,
      isFlagged: json['isFlagged'] as bool? ?? false,
      tags: (json['tags'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      subtasks: subtasks,
      recurrence: RecurrenceFrequency.fromName(json['recurrence'] as String?),
      recurrenceInterval: json['recurrenceInterval'] as int? ?? 1,
      recurrenceWeekdays: (json['recurrenceWeekdays'] as List<dynamic>?)
              ?.map((e) => e as int)
              .toList() ??
          const [],
      snoozedUntil: json['snoozedUntil'] != null
          ? DateTime.tryParse(json['snoozedUntil'] as String)
          : null,
      cardLayout: ReminderCardLayout.fromNameOrNull(
        json['cardLayout'] as String?,
      ),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? now,
    );
  }
}
