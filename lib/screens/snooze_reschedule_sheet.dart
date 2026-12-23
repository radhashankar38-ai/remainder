import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/reminder.dart';
import '../state/reminder_store.dart';
import '../theme/app_theme.dart';
import '../widgets/sheet_slide_action.dart';
import '../widgets/smooth_motion.dart';

enum _SnoozeSelection { plus10m, plus30m, plus1h, tomorrow, nextWeek, custom }

class SnoozeRescheduleSheet extends StatefulWidget {
  const SnoozeRescheduleSheet({
    super.key,
    required this.store,
    required this.reminder,
  });

  final ReminderStore store;
  final Reminder reminder;

  @override
  State<SnoozeRescheduleSheet> createState() => _SnoozeRescheduleSheetState();
}

class _SnoozeRescheduleSheetState extends State<SnoozeRescheduleSheet> {
  late _SnoozeSelection _selection;
  DateTime? _customDateTime;
  bool _applying = false;
  double _scrollOffset = 0.0;

  @override
  void initState() {
    super.initState();
    final defaultMins = widget.store.settings.defaultSnoozeMinutes;
    if (defaultMins == 10) {
      _selection = _SnoozeSelection.plus10m;
    } else if (defaultMins == 60) {
      _selection = _SnoozeSelection.plus1h;
    } else {
      _selection = _SnoozeSelection.plus30m;
    }
  }

  DateTime get _baseTime {
    final now = DateTime.now();
    return widget.reminder.effectiveDueDate.isAfter(now)
        ? widget.reminder.effectiveDueDate
        : now;
  }

  DateTime get _tomorrow9Am {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + 1, 9, 0);
  }

  DateTime get _nextWeek9Am {
    final now = DateTime.now();
    final daysUntilMonday = (DateTime.monday - now.weekday + 7) % 7;
    final offset = daysUntilMonday == 0 ? 7 : daysUntilMonday;
    return DateTime(now.year, now.month, now.day + offset, 9, 0);
  }

  Duration? get _selectedOffset {
    return switch (_selection) {
      _SnoozeSelection.plus10m => const Duration(minutes: 10),
      _SnoozeSelection.plus30m => const Duration(minutes: 30),
      _SnoozeSelection.plus1h => const Duration(hours: 1),
      _ => null,
    };
  }

  DateTime get _targetDateTime {
    return switch (_selection) {
      _SnoozeSelection.plus10m => _baseTime.add(const Duration(minutes: 10)),
      _SnoozeSelection.plus30m => _baseTime.add(const Duration(minutes: 30)),
      _SnoozeSelection.plus1h => _baseTime.add(const Duration(hours: 1)),
      _SnoozeSelection.tomorrow => _tomorrow9Am,
      _SnoozeSelection.nextWeek => _nextWeek9Am,
      _SnoozeSelection.custom => _customDateTime ?? _tomorrow9Am,
    };
  }

  String _formatTime(DateTime dt) {
    return widget.store.settings.use24HourFormat
        ? DateFormat('HH:mm').format(dt)
        : DateFormat('h:mm a').format(dt);
  }

  String _formatShortDate(DateTime dt) => DateFormat('EEE, MMM d').format(dt);

  String get _sliderLabel {
    return switch (_selection) {
      _SnoozeSelection.plus10m => 'Slide to snooze · +10m',
      _SnoozeSelection.plus30m => 'Slide to snooze · +30m',
      _SnoozeSelection.plus1h => 'Slide to snooze · +1hr',
      _SnoozeSelection.tomorrow => 'Slide to reschedule · Tomorrow',
      _SnoozeSelection.nextWeek => 'Slide to reschedule · Next Week',
      _SnoozeSelection.custom =>
        'Slide to move · ${DateFormat('MMM d').format(_targetDateTime)}',
    };
  }

  void _haptic() {
    if (widget.store.settings.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  Future<void> _pickCustomDateTime() async {
    final now = DateTime.now();
    final initial = _customDateTime ?? _tomorrow9Am;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 10),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            alwaysUse24HourFormat: widget.store.settings.use24HourFormat,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _customDateTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
      _selection = _SnoozeSelection.custom;
    });
  }

  Future<void> _applyReschedule() async {
    if (_applying) return;
    setState(() => _applying = true);

    if (widget.store.settings.hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }

    final offset = _selectedOffset;
    final target = _targetDateTime;
    final timeStr = _formatTime(target);
    final dateStr = _formatShortDate(target);

    if (offset != null) {
      await widget.store.snoozeReminder(widget.reminder.id, offset);
    } else {
      await widget.store.rescheduleReminder(widget.reminder.id, target);
    }

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final message = offset != null
        ? 'Snoozed until $timeStr'
        : 'Rescheduled to $dateStr, $timeStr';
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantic = context.semanticColors;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    final t10 = _baseTime.add(const Duration(minutes: 10));
    final t30 = _baseTime.add(const Duration(minutes: 30));
    final t60 = _baseTime.add(const Duration(hours: 1));

    return Container(
      decoration: BoxDecoration(
        color: semantic.einkSheet,
        borderRadius: AppRadii.borderSheetTop,
        border: Border(
          top: BorderSide(color: colors.outlineVariant),
          left: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6)),
          right: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6)),
        ),
      ),
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.metrics.axis == Axis.vertical) {
            final next = notification.metrics.pixels.clamp(0.0, 120.0);
            if ((next - _scrollOffset).abs() >= 0.5) {
              setState(() => _scrollOffset = next);
            }
          }
          return false;
        },
        child: ScrollFadeEdge(
          topFadeStrength: (_scrollOffset / 24.0).clamp(0.0, 1.0),
          topFadeFraction: 0.08,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.pageMargin,
              AppSpacing.md,
              AppSpacing.pageMargin,
              AppSpacing.xl + safeBottom,
            ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.outlineVariant,
                  borderRadius: AppRadii.borderFull,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Header with target reminder summary
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.reminder.title.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          letterSpacing: 1.0,
                          color: widget.reminder.isOverdue
                              ? colors.error
                              : colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Snooze',
                        style: AppTypography.displayLgMobile(colors.onSurface),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Tooltip(
                  message: 'Close snooze sheet',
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
                      child: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // 3-Column Bento Quick Action Tiles
            Row(
              children: [
                Expanded(
                  child: _SnoozeTile(
                    offsetLabel: '+10m',
                    timeLabel: _formatTime(t10),
                    selected: _selection == _SnoozeSelection.plus10m,
                    onTap: () {
                      _haptic();
                      setState(() => _selection = _SnoozeSelection.plus10m);
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: _SnoozeTile(
                    offsetLabel: '+30m',
                    timeLabel: _formatTime(t30),
                    selected: _selection == _SnoozeSelection.plus30m,
                    onTap: () {
                      _haptic();
                      setState(() => _selection = _SnoozeSelection.plus30m);
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: _SnoozeTile(
                    offsetLabel: '+1hr',
                    timeLabel: _formatTime(t60),
                    selected: _selection == _SnoozeSelection.plus1h,
                    onTap: () {
                      _haptic();
                      setState(() => _selection = _SnoozeSelection.plus1h);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // Full-width Quick Reschedule Rows
            _RescheduleRow(
              icon: Icons.wb_sunny_outlined,
              label: 'Tomorrow 9:00 AM',
              trailingText: _formatShortDate(_tomorrow9Am),
              selected: _selection == _SnoozeSelection.tomorrow,
              onTap: () {
                _haptic();
                setState(() => _selection = _SnoozeSelection.tomorrow);
              },
            ),
            const SizedBox(height: AppSpacing.s12),
            _RescheduleRow(
              icon: Icons.date_range_outlined,
              label: 'Next Week',
              trailingText: _formatShortDate(_nextWeek9Am),
              selected: _selection == _SnoozeSelection.nextWeek,
              onTap: () {
                _haptic();
                setState(() => _selection = _SnoozeSelection.nextWeek);
              },
            ),
            const SizedBox(height: AppSpacing.s12),
            _RescheduleRow(
              icon: Icons.edit_calendar_outlined,
              label: 'Pick Custom Date & Time',
              trailingText: _selection == _SnoozeSelection.custom &&
                      _customDateTime != null
                  ? '${_formatShortDate(_customDateTime!)}, ${_formatTime(_customDateTime!)}'
                  : null,
              showChevron: _selection != _SnoozeSelection.custom,
              selected: _selection == _SnoozeSelection.custom,
              onTap: _pickCustomDateTime,
            ),
            const SizedBox(height: AppSpacing.lg),

            // Slide-to-Snooze Confirmation Slider
            SheetSlideAction(
              label: _sliderLabel,
              confirmedLabel: 'Snoozed until ${_formatTime(_targetDateTime)}',
              icon: Icons.snooze_rounded,
              onConfirmed: _applyReschedule,
            ),
          ],
        ),
      ),
      ),
      ),
    );
  }
}

class _SnoozeTile extends StatelessWidget {
  const _SnoozeTile({
    required this.offsetLabel,
    required this.timeLabel,
    required this.selected,
    required this.onTap,
  });

  final String offsetLabel;
  final String timeLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: selected ? colors.primary : colors.surfaceContainerHigh,
      borderRadius: AppRadii.borderLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.borderLg,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  offsetLabel,
                  style: AppTypography.displayLgMobile(
                    selected ? colors.onPrimary : colors.onSurface,
                  ).copyWith(
                    fontSize: 22,
                    height: 28 / 22,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                timeLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.monoSm(
                  selected
                      ? colors.onPrimary.withValues(alpha: 0.75)
                      : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RescheduleRow extends StatelessWidget {
  const _RescheduleRow({
    required this.icon,
    required this.label,
    this.trailingText,
    this.showChevron = false,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String? trailingText;
  final bool showChevron;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    return Material(
      color: selected ? colors.primary : colors.surfaceContainerHigh,
      borderRadius: AppRadii.borderLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.borderLg,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? colors.onPrimary : colors.onSurface,
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: selected ? colors.onPrimary : colors.onSurface,
                  ),
                ),
              ),
              if (trailingText != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(
                  trailingText!,
                  style: AppTypography.monoSm(
                    selected
                        ? colors.onPrimary.withValues(alpha: 0.8)
                        : colors.onSurfaceVariant,
                  ),
                ),
              ],
              if (showChevron)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: selected ? colors.onPrimary : colors.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
