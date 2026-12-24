import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/category.dart';
import '../models/reminder.dart';
import '../theme/app_theme.dart';
import 'smooth_motion.dart';

String formatReminderDueLabel(
  Reminder reminder, {
  required bool use24Hour,
}) {
  final dt = reminder.effectiveDueDate;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(dt.year, dt.month, dt.day);
  final diffDays = target.difference(today).inDays;

  final String dayPart;
  if (diffDays == 0) {
    dayPart = 'Today';
  } else if (diffDays == -1) {
    dayPart = 'Yesterday';
  } else if (diffDays == 1) {
    dayPart = 'Tomorrow';
  } else if (diffDays > 1 && diffDays < 7) {
    dayPart = DateFormat('EEE').format(dt);
  } else {
    dayPart = DateFormat('MMM d').format(dt);
  }

  if (!reminder.hasTime) return dayPart;
  final timeFmt = use24Hour ? DateFormat('HH:mm') : DateFormat('h:mm a');
  return '$dayPart, ${timeFmt.format(dt)}';
}

String formatUrgentOverdueHeader(
  Reminder reminder, {
  required bool use24Hour,
}) {
  final parts = <String>[];
  if (reminder.isOverdue) {
    parts.add('OVERDUE');
  } else if (reminder.isSnoozed) {
    parts.add('SNOOZED');
  }
  final due = formatReminderDueLabel(reminder, use24Hour: use24Hour)
      .replaceFirst(', ', ' ')
      .toUpperCase();
  parts.add(due);
  if (reminder.alarmMode) {
    parts.add('ALARM');
  }
  return parts.join(' · ');
}

/// Shared priority color palette matching the Create/Edit sheet.
@immutable
class PriorityCardPalette {
  const PriorityCardPalette({
    required this.background,
    required this.foreground,
    required this.muted,
    required this.border,
    required this.badgeBackground,
    required this.badgeForeground,
    required this.isColored,
  });

  final Color background;
  final Color foreground;
  final Color muted;
  final Color border;
  final Color badgeBackground;
  final Color badgeForeground;
  final bool isColored;
}

Color priorityAccentColor(ReminderPriority priority, Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  return switch (priority) {
    ReminderPriority.urgent =>
      isDark ? AppColors.darkError : AppColors.lightError,
    ReminderPriority.high =>
      isDark ? const Color(0xFFFACC15) : const Color(0xFFEAB308),
    ReminderPriority.medium =>
      isDark ? const Color(0xFF4ADE80) : const Color(0xFF22C55E),
    ReminderPriority.low =>
      isDark ? AppColors.darkOnSurfaceVariant : AppColors.lightOnSurfaceVariant,
  };
}

Color priorityAccentForeground(
  ReminderPriority priority,
  Brightness brightness,
) {
  final isDark = brightness == Brightness.dark;
  return switch (priority) {
    ReminderPriority.urgent =>
      isDark ? AppColors.darkOnError : AppColors.lightOnError,
    ReminderPriority.high => const Color(0xFF1F1800),
    ReminderPriority.medium => const Color(0xFF052E16),
    ReminderPriority.low =>
      isDark ? AppColors.darkOnPrimary : AppColors.lightOnPrimary,
  };
}

PriorityCardPalette priorityCardPalette(
  BuildContext context,
  ReminderPriority priority, {
  required bool isCompleted,
}) {
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final brightness = theme.brightness;

  if (isCompleted) {
    return PriorityCardPalette(
      background: scheme.surfaceContainerHigh,
      foreground: scheme.onSurfaceVariant,
      muted: scheme.onSurfaceVariant.withValues(alpha: 0.78),
      border: scheme.outlineVariant,
      badgeBackground: scheme.surfaceContainerHighest,
      badgeForeground: scheme.onSurfaceVariant,
      isColored: false,
    );
  }

  switch (priority) {
    case ReminderPriority.high:
      final bg = priorityAccentColor(priority, brightness);
      const fg = Color(0xFF1F1800);
      return PriorityCardPalette(
        background: bg,
        foreground: fg,
        muted: fg.withValues(alpha: 0.74),
        border: fg.withValues(alpha: 0.28),
        badgeBackground: fg.withValues(alpha: 0.14),
        badgeForeground: fg,
        isColored: true,
      );
    case ReminderPriority.medium:
      final bg = priorityAccentColor(priority, brightness);
      const fg = Color(0xFF052E16);
      return PriorityCardPalette(
        background: bg,
        foreground: fg,
        muted: fg.withValues(alpha: 0.74),
        border: fg.withValues(alpha: 0.28),
        badgeBackground: fg.withValues(alpha: 0.14),
        badgeForeground: fg,
        isColored: true,
      );
    case ReminderPriority.urgent:
      final semantics = context.semanticColors;
      final bg = semantics.urgentCard;
      final fg = semantics.onUrgentCard;
      return PriorityCardPalette(
        background: bg,
        foreground: fg,
        muted: fg.withValues(alpha: 0.85),
        border: fg.withValues(alpha: 0.30),
        badgeBackground: fg,
        badgeForeground: bg,
        isColored: true,
      );
    case ReminderPriority.low:
      return PriorityCardPalette(
        background: scheme.surfaceContainerHigh,
        foreground: scheme.onSurface,
        muted: scheme.onSurfaceVariant,
        border: scheme.outlineVariant,
        badgeBackground: scheme.surfaceContainerHighest,
        badgeForeground: scheme.onSurfaceVariant,
        isColored: false,
      );
  }
}

/// Circular completion checkbox matching the mockup's monochrome ring.
class ReminderCheckCircle extends StatelessWidget {
  const ReminderCheckCircle({
    super.key,
    required this.isCompleted,
    required this.onTap,
    required this.semanticLabel,
    this.priority,
    this.overrideColor,
    this.overrideCheckColor,
  });

  final bool isCompleted;
  final VoidCallback onTap;
  final String semanticLabel;
  final ReminderPriority? priority;
  final Color? overrideColor;
  final Color? overrideCheckColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final borderColor = overrideColor ??
        (isCompleted
            ? scheme.primary
            : switch (priority) {
                ReminderPriority.urgent => scheme.error,
                ReminderPriority.high =>
                  priorityAccentColor(ReminderPriority.high, theme.brightness),
                ReminderPriority.medium => priorityAccentColor(
                    ReminderPriority.medium,
                    theme.brightness,
                  ),
                _ => scheme.outline,
              });

    final fillColor = isCompleted
        ? (overrideColor ?? scheme.primary)
        : Colors.transparent;
    final checkColor = overrideCheckColor ?? scheme.onPrimary;

    return Semantics(
      button: true,
      checked: isCompleted,
      label: semanticLabel,
      child: InkResponse(
        onTap: onTap,
        radius: 20,
        child: AnimatedContainer(
          duration: AppDurations.stateChange,
          curve: Curves.easeOut,
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fillColor,
            border: Border.all(color: borderColor, width: 2),
          ),
          child: isCompleted
              ? Icon(Icons.check_rounded, size: 15, color: checkColor)
              : null,
        ),
      ),
    );
  }
}

/// Solid red urgent / overdue card with interactive Slide-to-Complete slider.
class HomeUrgentReminderCard extends StatelessWidget {
  const HomeUrgentReminderCard({
    super.key,
    required this.reminder,
    required this.category,
    required this.use24Hour,
    required this.hapticsEnabled,
    required this.onTap,
    required this.onLongPress,
    required this.onComplete,
    required this.onSnooze,
    this.compact = false,
  });

  final Reminder reminder;
  final CategoryItem? category;
  final bool use24Hour;
  final bool hapticsEnabled;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onComplete;
  final VoidCallback onSnooze;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final semantics = context.semanticColors;
    final theme = Theme.of(context);
    final bg = semantics.urgentCard;
    final fg = semantics.onUrgentCard;

    return SmoothPressScale(
      scale: 0.985,
      hoverScale: 1.008,
      child: Material(
        color: bg,
        borderRadius: AppRadii.borderLg,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: AppRadii.borderLg,
          child: Padding(
            padding: EdgeInsets.all(compact ? AppSpacing.md : AppSpacing.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatUrgentOverdueHeader(
                            reminder,
                            use24Hour: use24Hour,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: fg.withValues(alpha: 0.9),
                            letterSpacing: 0.9,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          reminder.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: fg,
                            height: 1.25,
                          ),
                        ),
                        if (reminder.notes.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            reminder.notes,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: fg.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: fg,
                      borderRadius: AppRadii.borderFull,
                    ),
                    child: Text(
                      reminder.priority == ReminderPriority.urgent
                          ? 'Urgent'
                          : 'Overdue',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: bg,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _SlideToCompleteTrack(
                label: compact ? 'Slide' : 'Slide to complete',
                compact: compact,
                thumbColor: fg,
                thumbIconColor: bg,
                trackColor: Colors.black.withValues(alpha: 0.28),
                trackBorderColor: fg.withValues(alpha: 0.30),
                textColor: fg,
                hapticsEnabled: hapticsEnabled,
                onComplete: onComplete,
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _SlideToCompleteTrack extends StatefulWidget {
  const _SlideToCompleteTrack({
    required this.label,
    required this.thumbColor,
    required this.thumbIconColor,
    required this.trackColor,
    required this.trackBorderColor,
    required this.textColor,
    required this.hapticsEnabled,
    required this.onComplete,
    this.compact = false,
  });

  final String label;
  final Color thumbColor;
  final Color thumbIconColor;
  final Color trackColor;
  final Color trackBorderColor;
  final Color textColor;
  final bool hapticsEnabled;
  final VoidCallback onComplete;
  final bool compact;

  @override
  State<_SlideToCompleteTrack> createState() => _SlideToCompleteTrackState();
}

class _SlideToCompleteTrackState extends State<_SlideToCompleteTrack> {
  double _dragOffset = 0;
  bool _isDragging = false;
  bool _completed = false;
  bool _nudging = false;

  @override
  void didUpdateWidget(covariant _SlideToCompleteTrack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.label != widget.label) {
      _dragOffset = 0;
      _isDragging = false;
      _completed = false;
    }
  }

  void _nudgeHint(double maxTravel) {
    if (_completed || _isDragging || _nudging || maxTravel <= 0) return;
    setState(() {
      _nudging = true;
      _dragOffset = 16.0.clamp(0.0, maxTravel * 0.25);
    });
    Future<void>.delayed(const Duration(milliseconds: 180), () {
      if (!mounted || _isDragging || _completed) return;
      setState(() {
        _dragOffset = 0;
        _nudging = false;
      });
    });
  }

  void _triggerComplete() {
    if (_completed) return;
    setState(() {
      _isDragging = false;
      _completed = true;
    });
    if (widget.hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
    Future<void>.delayed(const Duration(milliseconds: 160), () {
      if (mounted) {
        widget.onComplete();
        // Reset state in case the user presses Undo and the widget stays mounted.
        Future<void>.delayed(const Duration(milliseconds: 220), () {
          if (mounted && _completed) {
            setState(() {
              _completed = false;
              _dragOffset = 0;
            });
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final trackHeight = widget.compact ? 40.0 : 44.0;
    final thumbSize = widget.compact ? 32.0 : 36.0;
    const horizontalPad = 4.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxTravel = (constraints.maxWidth - thumbSize - horizontalPad * 2)
            .clamp(0.0, double.infinity);
        final progress =
            maxTravel == 0 ? 0.0 : (_dragOffset / maxTravel).clamp(0.0, 1.0);
        final effectiveOffset = _completed ? maxTravel : _dragOffset;

        return Semantics(
          button: true,
          label: widget.label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _nudgeHint(maxTravel),
            onHorizontalDragStart: (_) {
              if (_completed) return;
              setState(() {
                _isDragging = true;
                _nudging = false;
              });
            },
            onHorizontalDragUpdate: (details) {
              if (_completed) return;
              setState(() {
                _dragOffset =
                    (_dragOffset + details.delta.dx).clamp(0.0, maxTravel);
              });
            },
            onHorizontalDragEnd: (_) {
              if (_completed) return;
              if (maxTravel > 0 && _dragOffset / maxTravel >= 0.72) {
                _triggerComplete();
              } else {
                setState(() {
                  _isDragging = false;
                  _dragOffset = 0;
                });
              }
            },
            onHorizontalDragCancel: () {
              if (!_completed) {
                setState(() {
                  _isDragging = false;
                  _dragOffset = 0;
                });
              }
            },
            child: Container(
              width: double.infinity,
              height: trackHeight,
              padding: const EdgeInsets.all(horizontalPad),
              decoration: BoxDecoration(
                color: widget.trackColor,
                borderRadius: AppRadii.borderFull,
                border: Border.all(color: widget.trackBorderColor),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Padding(
                    padding: EdgeInsets.only(
                      left: thumbSize + 10,
                      right: 28,
                    ),
                    child: Opacity(
                      opacity: _completed ? 1.0 : (1.0 - progress * 0.7),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _completed
                              ? 'COMPLETED'
                              : (constraints.maxWidth < 210
                                  ? 'SLIDE'
                                  : widget.label.toUpperCase()),
                          maxLines: 1,
                          style: AppTypography.monoSm(widget.textColor).copyWith(
                            letterSpacing: 1.0,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (!_completed)
                    Positioned(
                      right: AppSpacing.sm,
                      child: Opacity(
                        opacity: (1.0 - progress).clamp(0.0, 1.0),
                        child: Icon(
                          Icons.double_arrow_rounded,
                          size: 16,
                          color: widget.textColor.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                  AnimatedPositioned(
                    duration: _isDragging
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: AppCurves.emphasized,
                    left: effectiveOffset,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: thumbSize,
                      height: thumbSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.thumbColor,
                      ),
                      child: Icon(
                        _completed
                            ? Icons.check_rounded
                            : Icons.arrow_forward_rounded,
                        size: 18,
                        color: widget.thumbIconColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Full-width elevated reminder card with priority badge and Snooze pill.
class HomeFullWidthReminderCard extends StatelessWidget {
  const HomeFullWidthReminderCard({
    super.key,
    required this.reminder,
    required this.category,
    required this.use24Hour,
    required this.onTap,
    required this.onLongPress,
    required this.onToggleComplete,
    required this.onSnooze,
  });

  final Reminder reminder;
  final CategoryItem? category;
  final bool use24Hour;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onToggleComplete;
  final VoidCallback onSnooze;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dueLabel = formatReminderDueLabel(reminder, use24Hour: use24Hour);
    final catName = category?.name ?? 'Personal';
    final isDone = reminder.isCompleted;
    final palette = priorityCardPalette(
      context,
      reminder.priority,
      isCompleted: isDone,
    );

    final completedSubtasks =
        reminder.subtasks.where((s) => s.isCompleted).length;
    final showPriorityBadge = !isDone &&
        (reminder.priority == ReminderPriority.high ||
            reminder.priority == ReminderPriority.medium ||
            reminder.priority == ReminderPriority.urgent);

    return SmoothPressScale(
      scale: 0.985,
      hoverScale: 1.008,
      child: Material(
        color: palette.background,
        borderRadius: AppRadii.borderLg,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: AppRadii.borderLg,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: ReminderCheckCircle(
                      isCompleted: isDone,
                      priority: reminder.priority,
                      overrideColor: palette.isColored ? palette.foreground : null,
                      overrideCheckColor:
                          palette.isColored ? palette.background : null,
                      onTap: onToggleComplete,
                      semanticLabel: isDone
                          ? 'Mark ${reminder.title} incomplete'
                          : 'Complete ${reminder.title}',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                reminder.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: palette.foreground,
                                  decoration: isDone
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                              ),
                            ),
                            if (showPriorityBadge) ...[
                              const SizedBox(width: AppSpacing.sm),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.badgeBackground,
                                  borderRadius: AppRadii.borderFull,
                                ),
                                child: Text(
                                  reminder.priority.label,
                                  style: AppTypography.monoSm(
                                    palette.badgeForeground,
                                  ).copyWith(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ] else if (reminder.isFlagged) ...[
                              const SizedBox(width: AppSpacing.sm),
                              Icon(
                                Icons.flag_rounded,
                                size: 16,
                                color: palette.isColored
                                    ? palette.foreground
                                    : scheme.primary,
                              ),
                            ],
                          ],
                        ),
                        if (reminder.notes.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            reminder.notes,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.muted,
                            ),
                          ),
                        ],
                        if (reminder.subtasks.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs + 2),
                          Text(
                            '$completedSubtasks/${reminder.subtasks.length} subtasks',
                            style: AppTypography.monoSm(palette.muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s12),
              Padding(
                padding: const EdgeInsets.only(left: 36),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: 6,
                  children: [
                    Text(
                      reminder.isSnoozed
                          ? 'Snoozed · $dueLabel · $catName'
                          : '$dueLabel · $catName',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.monoSm(
                        reminder.isOverdue && !isDone && !palette.isColored
                            ? scheme.error
                            : palette.muted,
                      ),
                    ),
                    if (!isDone)
                      InkWell(
                        onTap: onSnooze,
                        borderRadius: AppRadii.borderFull,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: AppRadii.borderFull,
                            border: Border.all(color: palette.border),
                          ),
                          child: Text(
                            'Snooze',
                            style: AppTypography.monoSm(palette.foreground),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

/// Compact half-width bento card used in side-by-side 2-column rows.
class HomeCompactBentoCard extends StatelessWidget {
  const HomeCompactBentoCard({
    super.key,
    required this.reminder,
    required this.category,
    required this.use24Hour,
    required this.onTap,
    required this.onLongPress,
    required this.onToggleComplete,
  });

  final Reminder reminder;
  final CategoryItem? category;
  final bool use24Hour;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onToggleComplete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDone = reminder.isCompleted;
    final palette = priorityCardPalette(
      context,
      reminder.priority,
      isCompleted: isDone,
    );
    final dueLabel = formatReminderDueLabel(reminder, use24Hour: use24Hour);
    final catName = category?.name ?? 'Personal';
    final badgeLabel = reminder.recurrenceShortLabel.isNotEmpty
        ? reminder.recurrenceShortLabel
        : (reminder.isFlagged
            ? 'Flagged'
            : (palette.isColored ? reminder.priority.label : ''));

    return SmoothPressScale(
      scale: 0.975,
      hoverScale: 1.012,
      child: Material(
        color: palette.background,
        borderRadius: AppRadii.borderLg,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: AppRadii.borderLg,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ReminderCheckCircle(
                    isCompleted: isDone,
                    priority: reminder.priority,
                    overrideColor: palette.isColored ? palette.foreground : null,
                    overrideCheckColor:
                        palette.isColored ? palette.background : null,
                    onTap: onToggleComplete,
                    semanticLabel: isDone
                        ? 'Mark ${reminder.title} incomplete'
                        : 'Complete ${reminder.title}',
                  ),
                  if (badgeLabel.isNotEmpty)
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.xs),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: palette.isColored
                                ? palette.badgeBackground
                                : Colors.transparent,
                            borderRadius: AppRadii.borderFull,
                          ),
                          child: Text(
                            badgeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.monoSm(
                              palette.isColored
                                  ? palette.badgeForeground
                                  : palette.muted,
                            ).copyWith(
                              fontSize: 11,
                              fontWeight: palette.isColored
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.s12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reminder.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: palette.foreground,
                      decoration: isDone
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                  if (reminder.notes.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      reminder.notes,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(
                '$dueLabel · $catName',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.monoSm(
                  reminder.isOverdue && !isDone && !palette.isColored
                      ? scheme.error
                      : palette.muted,
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
