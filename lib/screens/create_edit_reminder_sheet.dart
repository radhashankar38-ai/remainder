import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../models/category.dart';
import '../models/reminder.dart';
import '../state/reminder_store.dart';
import '../theme/app_theme.dart';
import '../widgets/sheet_slide_action.dart';
import '../widgets/smooth_motion.dart';

class CreateEditReminderSheet extends StatefulWidget {
  const CreateEditReminderSheet({
    super.key,
    required this.store,
    this.existingReminder,
    this.initialCategoryId,
  });

  final ReminderStore store;
  final Reminder? existingReminder;
  final String? initialCategoryId;

  @override
  State<CreateEditReminderSheet> createState() =>
      _CreateEditReminderSheetState();
}

class _CreateEditReminderSheetState extends State<CreateEditReminderSheet> {
  static const _uuid = Uuid();
  static const _weekdayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late final TextEditingController _tagController;
  late final TextEditingController _subtaskController;

  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  late bool _hasTime;
  late ReminderPriority _priority;
  late bool _alarmMode;
  late bool _isFlagged;
  late String _categoryId;
  late List<String> _tags;
  late List<Subtask> _subtasks;
  late RecurrenceFrequency _recurrence;
  late int _recurrenceInterval;
  late Set<int> _recurrenceWeekdays;
  ReminderCardLayout? _cardLayout; // null = Auto assign on create

  String? _activeQuickChip;
  String? _titleError;
  bool _isSaving = false;

  bool get _isEditing => widget.existingReminder != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingReminder;
    final settings = widget.store.settings;

    if (existing != null) {
      _titleController = TextEditingController(text: existing.title);
      _notesController = TextEditingController(text: existing.notes);
      final effective = existing.effectiveDueDate;
      _selectedDate = DateTime(effective.year, effective.month, effective.day);
      _selectedTime = TimeOfDay(hour: effective.hour, minute: effective.minute);
      _hasTime = existing.hasTime;
      _priority = existing.priority;
      _alarmMode = existing.alarmMode;
      _isFlagged = existing.isFlagged;
      _categoryId = existing.categoryId;
      _tags = List<String>.from(existing.tags);
      _subtasks = List<Subtask>.from(existing.subtasks);
      _recurrence = existing.recurrence;
      _recurrenceInterval = existing.recurrenceInterval.clamp(1, 365);
      _recurrenceWeekdays = Set<int>.from(existing.recurrenceWeekdays);
      _cardLayout = existing.resolvedCardLayout;
    } else {
      _titleController = TextEditingController();
      _notesController = TextEditingController();
      final now = DateTime.now();
      final defaultTime = DateTime(
        now.year,
        now.month,
        now.day,
        settings.defaultReminderHour,
        settings.defaultReminderMinute,
      );
      final initial = defaultTime.isAfter(now)
          ? defaultTime
          : defaultTime.add(const Duration(days: 1));
      _selectedDate = DateTime(initial.year, initial.month, initial.day);
      _selectedTime = TimeOfDay(hour: initial.hour, minute: initial.minute);
      _hasTime = true;
      _priority = ReminderPriority.medium;
      _alarmMode = false;
      _isFlagged = false;
      _categoryId = widget.initialCategoryId ??
          (widget.store.categories.isNotEmpty
              ? widget.store.categories.first.id
              : 'personal');
      _tags = [];
      _subtasks = [];
      _recurrence = RecurrenceFrequency.none;
      _recurrenceInterval = 1;
      _recurrenceWeekdays = {initial.weekday};
      _cardLayout = null;
      _activeQuickChip = initial.day == now.day ? null : 'tomorrow9';
    }

    _tagController = TextEditingController();
    _subtaskController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _tagController.dispose();
    _subtaskController.dispose();
    super.dispose();
  }

  void _hapticSelection() {
    if (widget.store.settings.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  DateTime get _combinedDateTime => DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _hasTime ? _selectedTime.hour : 23,
        _hasTime ? _selectedTime.minute : 59,
      );

  String _formatDate(DateTime date) => DateFormat('MMM d, y').format(date);

  String _formatTime(TimeOfDay time) {
    final dt = DateTime(2026, 1, 1, time.hour, time.minute);
    return widget.store.settings.use24HourFormat
        ? DateFormat('HH:mm').format(dt)
        : DateFormat('h:mm a').format(dt);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        _activeQuickChip = null;
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            alwaysUse24HourFormat: widget.store.settings.use24HourFormat,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedTime = picked;
        _hasTime = true;
        _activeQuickChip = null;
      });
    }
  }

  void _applyQuickChip(String id) {
    _hapticSelection();
    if (id == 'allday') {
      setState(() {
        _hasTime = false;
        _activeQuickChip = 'allday';
      });
      return;
    }
    final now = DateTime.now();
    final DateTime target;
    switch (id) {
      case '+15m':
        target = now.add(const Duration(minutes: 15));
      case '+1h':
        target = now.add(const Duration(hours: 1));
      case 'tonight8':
        final candidate = DateTime(now.year, now.month, now.day, 20, 0);
        target = candidate.isAfter(now)
            ? candidate
            : candidate.add(const Duration(days: 1));
      case 'tomorrow9':
      default:
        target = DateTime(now.year, now.month, now.day + 1, 9, 0);
    }
    setState(() {
      _selectedDate = DateTime(target.year, target.month, target.day);
      _selectedTime = TimeOfDay(hour: target.hour, minute: target.minute);
      _hasTime = true;
      _activeQuickChip = id;
    });
  }

  void _addTag(String raw) {
    final clean = raw
        .trim()
        .replaceFirst(RegExp(r'^#+'), '')
        .replaceAll(',', '')
        .toLowerCase();
    if (clean.isEmpty) return;
    if (!_tags.contains(clean)) {
      setState(() => _tags.add(clean));
    }
    _tagController.clear();
  }

  void _addSubtask() {
    final title = _subtaskController.text.trim();
    if (title.isEmpty) return;
    _hapticSelection();
    setState(() {
      _subtasks.add(Subtask(id: _uuid.v4(), title: title));
      _subtaskController.clear();
    });
  }

  Future<void> _save() async {
    if (_isSaving) return;
    // Flush any pending tag typed into the tag field
    if (_tagController.text.trim().isNotEmpty) {
      _addTag(_tagController.text);
    }
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = 'Please enter a reminder title');
      return;
    }

    setState(() {
      _titleError = null;
      _isSaving = true;
    });

    if (widget.store.settings.hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }

    final sortedWeekdays = _recurrence == RecurrenceFrequency.weekly
        ? (_recurrenceWeekdays.toList()..sort())
        : const <int>[];

    if (_isEditing) {
      final updated = widget.existingReminder!.copyWith(
        title: title,
        notes: _notesController.text.trim(),
        categoryId: _categoryId,
        dueDate: _combinedDateTime,
        hasTime: _hasTime,
        priority: _priority,
        alarmMode: _alarmMode,
        isFlagged: _isFlagged,
        tags: _tags,
        subtasks: _subtasks,
        recurrence: _recurrence,
        recurrenceInterval: _recurrenceInterval,
        recurrenceWeekdays: sortedWeekdays,
        cardLayout: _cardLayout,
        clearSnoozedUntil: true,
      );
      await widget.store.updateReminder(updated);
    } else {
      await widget.store.addReminder(
        title: title,
        notes: _notesController.text.trim(),
        categoryId: _categoryId,
        dueDate: _combinedDateTime,
        hasTime: _hasTime,
        priority: _priority,
        alarmMode: _alarmMode,
        isFlagged: _isFlagged,
        tags: _tags,
        subtasks: _subtasks,
        recurrence: _recurrence,
        recurrenceInterval: _recurrenceInterval,
        recurrenceWeekdays: sortedWeekdays,
        cardLayout: _cardLayout,
      );
    }

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final label = _isEditing ? 'Reminder updated' : 'Reminder created';
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(label),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final existing = widget.existingReminder;
    if (existing == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Reminder?'),
        content: Text(
          '“${existing.title}” will be removed from your list.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await widget.store.deleteReminder(existing.id);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: const Text('Reminder deleted'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: widget.store.undoDelete,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantic = context.semanticColors;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final categories = widget.store.categories;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.94,
      ),
      decoration: BoxDecoration(
        color: semantic.einkSheet,
        borderRadius: AppRadii.borderSheetTop,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.outlineVariant,
                borderRadius: AppRadii.borderFull,
              ),
            ),
          ),

          // Scrollable content with GPU-fast top fade-out (zero setState per frame)
          Flexible(
            child: ScrollFadeViewport(
              fadeColor: semantic.einkSheet,
              topFadeHeight: 40,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.xs,
                  AppSpacing.pageMargin,
                  AppSpacing.xl + viewInsets.bottom + safeBottom,
                ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  _buildHeader(colors, theme),
                  const SizedBox(height: AppSpacing.lg),

                  // Title & Notes
                  _SectionLabel('TITLE'),
                  const SizedBox(height: AppSpacing.xs),
                  TextField(
                    controller: _titleController,
                    textCapitalization: TextCapitalization.sentences,
                    style: theme.textTheme.bodyLarge,
                    onChanged: (_) {
                      if (_titleError != null) {
                        setState(() => _titleError = null);
                      }
                    },
                    decoration: InputDecoration(
                      hintText: 'What needs to be remembered?',
                      errorText: _titleError,
                      fillColor: colors.surfaceContainer,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  _SectionLabel('NOTES'),
                  const SizedBox(height: AppSpacing.xs),
                  TextField(
                    controller: _notesController,
                    textCapitalization: TextCapitalization.sentences,
                    minLines: 1,
                    maxLines: 3,
                    style: theme.textTheme.bodyMedium,
                    decoration: InputDecoration(
                      hintText: 'Add details or checklist notes',
                      fillColor: colors.surfaceContainer,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Schedule
                  _buildScheduleSection(colors, theme),
                  const SizedBox(height: AppSpacing.lg),

                  // Priority & Alarm Mode
                  _buildPriorityAndAlarmSection(colors, theme),
                  const SizedBox(height: AppSpacing.lg),

                  // Category & #Tags
                  _buildCategoryAndTagsSection(colors, theme, categories),
                  const SizedBox(height: AppSpacing.lg),

                  // Subtasks
                  _buildSubtasksSection(colors, theme),
                  const SizedBox(height: AppSpacing.lg),

                  // Recurrence
                  _buildRecurrenceSection(colors, theme),
                  const SizedBox(height: AppSpacing.lg),

                  // Static Card Layout selector
                  _buildCardLayoutSection(colors, theme),
                  const SizedBox(height: AppSpacing.lg),

                  // Slide to Save
                  SheetSlideAction(
                    label: _isEditing
                        ? 'Slide to save changes'
                        : 'Slide to save reminder',
                    confirmedLabel:
                        _isEditing ? 'Changes saved' : 'Reminder saved',
                    icon: Icons.arrow_forward_rounded,
                    onConfirmed: _save,
                  ),

                  // Delete button when editing
                  if (_isEditing) ...[
                    const SizedBox(height: AppSpacing.s12),
                    TextButton.icon(
                      onPressed: _confirmDelete,
                      icon: Icon(Icons.delete_outline, color: colors.error, size: 18),
                      label: Text(
                        'Delete Reminder',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colors.error,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(ColorScheme colors, ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isEditing ? 'EDIT' : 'COMPOSE',
                style: theme.textTheme.labelSmall?.copyWith(
                  letterSpacing: 1.8,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _isEditing ? 'Edit Reminder' : 'New Reminder',
                style: AppTypography.displayLgMobile(colors.onSurface),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        // Flag toggle
        Tooltip(
          message: _isFlagged ? 'Remove flag' : 'Flag reminder',
          child: InkWell(
            onTap: () {
              _hapticSelection();
              setState(() => _isFlagged = !_isFlagged);
            },
            borderRadius: AppRadii.borderFull,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _isFlagged ? colors.primary : colors.surfaceContainer,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _isFlagged ? colors.primary : colors.outlineVariant,
                ),
              ),
              child: Icon(
                _isFlagged ? Icons.flag_rounded : Icons.flag_outlined,
                size: 19,
                color: _isFlagged ? colors.onPrimary : colors.onSurface,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        // Close button
        Tooltip(
          message: 'Close sheet',
          child: InkWell(
            onTap: () => Navigator.of(context).pop(),
            borderRadius: AppRadii.borderFull,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.surfaceContainer,
                shape: BoxShape.circle,
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Icon(Icons.close_rounded, size: 20, color: colors.onSurface),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleSection(ColorScheme colors, ThemeData theme) {
    final quickChips = const [
      (id: '+15m', label: '+15m'),
      (id: '+1h', label: '+1h'),
      (id: 'tonight8', label: 'Tonight 8 PM'),
      (id: 'tomorrow9', label: 'Tomorrow 9 AM'),
      (id: 'allday', label: 'All day'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionLabel('SCHEDULE'),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _PickerTile(
                icon: Icons.calendar_today_outlined,
                label: _formatDate(_selectedDate),
                onTap: _pickDate,
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: _PickerTile(
                icon: Icons.schedule_rounded,
                label: _hasTime ? _formatTime(_selectedTime) : 'All day',
                onTap: _pickTime,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final chip in quickChips) ...[
                _QuickChip(
                  label: chip.label,
                  selected: _activeQuickChip == chip.id,
                  onTap: () => _applyQuickChip(chip.id),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPriorityAndAlarmSection(ColorScheme colors, ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    const highYellowDark = Color(0xFFFACC15);
    const highYellowLight = Color(0xFFEAB308);
    const onHighYellow = Color(0xFF1F1800);
    const mediumGreenDark = Color(0xFF4ADE80);
    const mediumGreenLight = Color(0xFF22C55E);
    const onMediumGreen = Color(0xFF052E16);

    final highBg = isDark ? highYellowDark : highYellowLight;
    final mediumBg = isDark ? mediumGreenDark : mediumGreenLight;

    Color selectedBorderColor = switch (_priority) {
      ReminderPriority.urgent => colors.error.withValues(alpha: 0.6),
      ReminderPriority.high => highBg.withValues(alpha: 0.6),
      ReminderPriority.medium => mediumBg.withValues(alpha: 0.6),
      ReminderPriority.low => colors.outlineVariant,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionLabel('PRIORITY'),
        const SizedBox(height: AppSpacing.s12),
        // 4-option segmented pill
        AnimatedContainer(
          duration: AppDurations.stateChange,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: colors.surfaceContainer,
            borderRadius: AppRadii.borderFull,
            border: Border.all(color: selectedBorderColor),
          ),
          child: Row(
            children: ReminderPriority.values.map((p) {
              final selected = _priority == p;
              final Color bg = !selected
                  ? Colors.transparent
                  : switch (p) {
                      ReminderPriority.urgent => colors.error,
                      ReminderPriority.high => highBg,
                      ReminderPriority.medium => mediumBg,
                      ReminderPriority.low => colors.primary,
                    };
              final Color fg = !selected
                  ? colors.onSurfaceVariant
                  : switch (p) {
                      ReminderPriority.urgent => colors.onError,
                      ReminderPriority.high => onHighYellow,
                      ReminderPriority.medium => onMediumGreen,
                      ReminderPriority.low => colors.onPrimary,
                    };
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    _hapticSelection();
                    setState(() => _priority = p);
                  },
                  child: AnimatedContainer(
                    duration: AppDurations.stateChange,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: AppRadii.borderFull,
                    ),
                    child: Text(
                      p.label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(color: fg),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        // Alarm Mode bento row
        AnimatedContainer(
          duration: AppDurations.stateChange,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.s12,
          ),
          decoration: BoxDecoration(
            color: _alarmMode
                ? colors.errorContainer
                : colors.surfaceContainerHigh,
            borderRadius: AppRadii.borderLg,
          ),
          child: Row(
            children: [
              Icon(
                _alarmMode
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_none_rounded,
                size: 20,
                color: _alarmMode ? colors.error : colors.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Alarm Mode',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: _alarmMode
                            ? colors.onErrorContainer
                            : colors.onSurface,
                      ),
                    ),
                    Text(
                      'Ring continuously until dismissed',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: _alarmMode
                            ? colors.onErrorContainer.withValues(alpha: 0.8)
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Semantics(
                toggled: _alarmMode,
                label: 'Toggle Alarm Mode',
                child: GestureDetector(
                  onTap: () {
                    _hapticSelection();
                    setState(() => _alarmMode = !_alarmMode);
                  },
                  child: AnimatedContainer(
                    duration: AppDurations.stateChange,
                    width: 48,
                    height: 28,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: _alarmMode
                          ? colors.error
                          : colors.surfaceContainerHighest,
                      borderRadius: AppRadii.borderFull,
                    ),
                    alignment: _alarmMode
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: _alarmMode
                            ? colors.onError
                            : colors.onSurfaceVariant,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryAndTagsSection(
    ColorScheme colors,
    ThemeData theme,
    List<CategoryItem> categories,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionLabel('CATEGORY & TAGS'),
        const SizedBox(height: AppSpacing.s12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final cat in categories) ...[
                _CategoryChip(
                  category: cat,
                  selected: _categoryId == cat.id,
                  onTap: () {
                    _hapticSelection();
                    setState(() => _categoryId = cat.id);
                  },
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        // Tags wrap input
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s12,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: colors.surfaceContainer,
            borderRadius: AppRadii.borderMd,
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final tag in _tags)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHigh,
                    borderRadius: AppRadii.borderFull,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '#$tag',
                        style: AppTypography.monoSm(colors.onSurface),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () => setState(() => _tags.remove(tag)),
                        child: Icon(
                          Icons.close_rounded,
                          size: 14,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 96, maxWidth: 180),
                child: TextField(
                  controller: _tagController,
                  style: theme.textTheme.bodyMedium,
                  textInputAction: TextInputAction.done,
                  onSubmitted: _addTag,
                  onChanged: (value) {
                    if (value.endsWith(',') || value.endsWith(' ')) {
                      _addTag(value);
                    }
                  },
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Add #tag...',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubtasksSection(ColorScheme colors, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _SectionLabel('SUBTASKS'),
            if (_subtasks.isNotEmpty)
              Text(
                '${_subtasks.where((s) => s.isCompleted).length}/${_subtasks.length}',
                style: AppTypography.monoSm(colors.onSurfaceVariant),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.all(AppSpacing.s12),
          decoration: BoxDecoration(
            color: colors.surfaceContainer,
            borderRadius: AppRadii.borderLg,
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Column(
            children: [
              for (final subtask in _subtasks)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          _hapticSelection();
                          setState(() {
                            final idx =
                                _subtasks.indexWhere((s) => s.id == subtask.id);
                            if (idx != -1) {
                              _subtasks[idx] = subtask.copyWith(
                                isCompleted: !subtask.isCompleted,
                              );
                            }
                          });
                        },
                        child: Icon(
                          subtask.isCompleted
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 20,
                          color: subtask.isCompleted
                              ? colors.primary
                              : colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          subtask.title,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            decoration: subtask.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                            color: subtask.isCompleted
                                ? colors.onSurfaceVariant
                                : colors.onSurface,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        icon: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: colors.onSurfaceVariant,
                        ),
                        onPressed: () => setState(() {
                          _subtasks.removeWhere((s) => s.id == subtask.id);
                        }),
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _subtaskController,
                      textCapitalization: TextCapitalization.sentences,
                      style: theme.textTheme.bodyMedium,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _addSubtask(),
                      decoration: const InputDecoration(
                        isDense: true,
                        hintText: 'Add a subtask...',
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 6),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Add subtask',
                    visualDensity: VisualDensity.compact,
                    onPressed: _addSubtask,
                    icon: Icon(Icons.add_circle_outline_rounded,
                        size: 20, color: colors.onSurface),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCardLayoutSection(ColorScheme colors, ThemeData theme) {
    final options = <(ReminderCardLayout?, String, IconData)>[
      if (!_isEditing) (null, 'Auto', Icons.auto_awesome_outlined),
      (ReminderCardLayout.compact, 'Compact', Icons.view_column_outlined),
      (ReminderCardLayout.full, 'Full', Icons.view_stream_outlined),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const _SectionLabel('CARD LAYOUT'),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                'Locked per card · won\'t shift others',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: colors.surfaceContainer,
            borderRadius: AppRadii.borderFull,
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Row(
            children: options.map((entry) {
              final (value, label, icon) = entry;
              final selected = _cardLayout == value;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    _hapticSelection();
                    setState(() => _cardLayout = value);
                  },
                  child: AnimatedContainer(
                    duration: AppDurations.stateChange,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? colors.primary : Colors.transparent,
                      borderRadius: AppRadii.borderFull,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          icon,
                          size: 15,
                          color: selected
                              ? colors.onPrimary
                              : colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: selected
                                ? colors.onPrimary
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildRecurrenceSection(ColorScheme colors, ThemeData theme) {
    final showStepper = _recurrence != RecurrenceFrequency.none;
    final showWeekdays = _recurrence == RecurrenceFrequency.weekly;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: AppRadii.borderLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _SectionLabel('RECURRENCE'),
              const Spacer(),
              if (showStepper) ...[
                Text(
                  'Every',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 6),
                _StepperButton(
                  icon: Icons.remove_rounded,
                  tooltip: 'Decrease interval',
                  onTap: () {
                    _hapticSelection();
                    setState(() {
                      _recurrenceInterval =
                          (_recurrenceInterval - 1).clamp(1, 365);
                    });
                  },
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    '$_recurrenceInterval',
                    style: AppTypography.monoSm(colors.onSurface).copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _StepperButton(
                  icon: Icons.add_rounded,
                  tooltip: 'Increase interval',
                  onTap: () {
                    _hapticSelection();
                    setState(() {
                      _recurrenceInterval =
                          (_recurrenceInterval + 1).clamp(1, 365);
                    });
                  },
                ),
                const SizedBox(width: 6),
                Text(
                  _recurrence.unitLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          // 4-option recurrence selector
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: AppRadii.borderFull,
            ),
            child: Row(
              children: RecurrenceFrequency.values.map((freq) {
                final selected = _recurrence == freq;
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      _hapticSelection();
                      setState(() {
                        _recurrence = freq;
                        if (freq == RecurrenceFrequency.weekly &&
                            _recurrenceWeekdays.isEmpty) {
                          _recurrenceWeekdays = {_selectedDate.weekday};
                        }
                      });
                    },
                    child: AnimatedContainer(
                      duration: AppDurations.stateChange,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: selected ? colors.primary : Colors.transparent,
                        borderRadius: AppRadii.borderFull,
                      ),
                      child: Text(
                        freq.label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: selected
                              ? colors.onPrimary
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          AnimatedSize(
            duration: AppDurations.stateChange,
            curve: AppCurves.emphasized,
            child: !showWeekdays
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(7, (index) {
                        final weekday = index + 1; // ISO 1=Mon..7=Sun
                        final active = _recurrenceWeekdays.contains(weekday);
                        return GestureDetector(
                          onTap: () {
                            _hapticSelection();
                            setState(() {
                              if (active && _recurrenceWeekdays.length > 1) {
                                _recurrenceWeekdays.remove(weekday);
                              } else {
                                _recurrenceWeekdays.add(weekday);
                              }
                            });
                          },
                          child: AnimatedContainer(
                            duration: AppDurations.stateChange,
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: active
                                  ? colors.primary
                                  : Colors.transparent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: active
                                    ? colors.primary
                                    : colors.outlineVariant,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              _weekdayLabels[index],
                              style: AppTypography.monoSm(
                                active
                                    ? colors.onPrimary
                                    : colors.onSurfaceVariant,
                              ).copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.labelSmall?.copyWith(
        letterSpacing: 1.0,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerHigh,
      borderRadius: AppRadii.borderLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.borderLg,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.s12,
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: colors.onSurface),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.monoSm(colors.onSurface),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppDurations.stateChange,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s12,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.primary : Colors.transparent,
          borderRadius: AppRadii.borderFull,
          border: Border.all(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.monoSm(
            selected ? colors.onPrimary : colors.onSurfaceVariant,
          ).copyWith(
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final CategoryItem category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppDurations.stateChange,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s12,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.primary : Colors.transparent,
          borderRadius: AppRadii.borderFull,
          border: Border.all(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              category.iconData,
              size: 16,
              color: selected ? colors.onPrimary : colors.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              category.name,
              style: theme.textTheme.labelMedium?.copyWith(
                color: selected ? colors.onPrimary : colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.borderFull,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: colors.surfaceContainerHigh,
            shape: BoxShape.circle,
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Icon(icon, size: 16, color: colors.onSurface),
        ),
      ),
    );
  }
}
