import 'package:flutter/material.dart';
import '../models/reminder.dart';
import '../state/reminder_store.dart';
import '../theme/app_theme.dart';
import 'home_reminder_cards.dart';

/// Renders reminders in a **static**, deterministic bento grid where each
/// card's layout ([ReminderCardLayout.compact] or [ReminderCardLayout.full])
/// is stored directly on the [Reminder].
///
/// Adding a new reminder never reshuffles or disturbs existing cards:
/// - Urgent / alarm reminders always receive full-width rows so the
///   Slide-to-Complete track stays wide, centered, and completely readable.
/// - Adjacent `compact` cards pair symmetrically into equal-height 2-column
///   rows (`IntrinsicHeight`) with zero empty black gaps.
/// - A single unpaired `compact` card gracefully spans full width so there is
///   never an awkward blank half-row; adding another `compact` card pairs them
///   side-by-side without moving any earlier row.
class DynamicReminderGrid extends StatelessWidget {
  const DynamicReminderGrid({
    super.key,
    required this.store,
    required this.items,
    required this.onEditReminder,
    required this.onSnoozeReminder,
    required this.onToggleComplete,
    required this.onDeleteReminder,
  });

  final ReminderStore store;
  final List<Reminder> items;
  final ValueChanged<Reminder> onEditReminder;
  final ValueChanged<Reminder> onSnoozeReminder;
  final ValueChanged<Reminder> onToggleComplete;
  final ValueChanged<Reminder> onDeleteReminder;

  bool _isUrgentCard(Reminder reminder) {
    return !reminder.isCompleted &&
        (reminder.priority == ReminderPriority.urgent ||
            (reminder.isOverdue && reminder.alarmMode));
  }

  Widget _swipeable(BuildContext context, Reminder reminder, Widget child) {
    final scheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey('dismiss_${reminder.id}'),
      direction: DismissDirection.horizontal,
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          onSnoozeReminder(reminder);
          return false;
        }
        return true;
      },
      onDismissed: (_) => onDeleteReminder(reminder),
      background: Container(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: AppRadii.borderLg,
        ),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Icon(Icons.snooze_rounded, color: scheme.onSurface),
      ),
      secondaryBackground: Container(
        decoration: BoxDecoration(
          color: AppColors.lightError,
          borderRadius: AppRadii.borderLg,
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      child: child,
    );
  }

  Widget _buildCard(
    BuildContext context,
    Reminder reminder, {
    required bool fullWidth,
  }) {
    final use24 = store.settings.use24HourFormat;
    final haptics = store.settings.hapticsEnabled;
    final category = store.categoryById(reminder.categoryId);

    if (_isUrgentCard(reminder)) {
      return _swipeable(
        context,
        reminder,
        HomeUrgentReminderCard(
          reminder: reminder,
          category: category,
          use24Hour: use24,
          hapticsEnabled: haptics,
          compact: !fullWidth,
          onTap: () => onEditReminder(reminder),
          onLongPress: () => onSnoozeReminder(reminder),
          onComplete: () => onToggleComplete(reminder),
          onSnooze: () => onSnoozeReminder(reminder),
        ),
      );
    }

    if (fullWidth) {
      return _swipeable(
        context,
        reminder,
        HomeFullWidthReminderCard(
          reminder: reminder,
          category: category,
          use24Hour: use24,
          onTap: () => onEditReminder(reminder),
          onLongPress: () => onSnoozeReminder(reminder),
          onToggleComplete: () => onToggleComplete(reminder),
          onSnooze: () => onSnoozeReminder(reminder),
        ),
      );
    }

    return _swipeable(
      context,
      reminder,
      HomeCompactBentoCard(
        reminder: reminder,
        category: category,
        use24Hour: use24,
        onTap: () => onEditReminder(reminder),
        onLongPress: () => onSnoozeReminder(reminder),
        onToggleComplete: () => onToggleComplete(reminder),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final rows = <Widget>[];
    final compactQueue = <Reminder>[];

    void flushCompactQueue() {
      if (compactQueue.isEmpty) return;
      for (var i = 0; i < compactQueue.length; i += 2) {
        if (rows.isNotEmpty) {
          rows.add(const SizedBox(height: AppSpacing.s12));
        }
        if (i + 1 < compactQueue.length) {
          final left = compactQueue[i];
          final right = compactQueue[i + 1];
          final pairHasUrgent = _isUrgentCard(left) || _isUrgentCard(right);
          final pairRow = Row(
            crossAxisAlignment: pairHasUrgent
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _buildCard(context, left, fullWidth: false),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: _buildCard(context, right, fullWidth: false),
              ),
            ],
          );
          rows.add(
            pairHasUrgent ? pairRow : IntrinsicHeight(child: pairRow),
          );
        } else {
          // Always honor an explicit compact size visually as half-width so
          // switching Full -> Compact immediately resizes the card.
          rows.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildCard(context, compactQueue[i], fullWidth: false),
                ),
                const SizedBox(width: AppSpacing.s12),
                const Expanded(child: SizedBox.shrink()),
              ],
            ),
          );
        }
      }
      compactQueue.clear();
    }

    for (final reminder in items) {
      final layout = reminder.resolvedCardLayout;
      final mustBeFull = layout == ReminderCardLayout.full;

      if (mustBeFull) {
        flushCompactQueue();
        if (rows.isNotEmpty) {
          rows.add(const SizedBox(height: AppSpacing.s12));
        }
        rows.add(_buildCard(context, reminder, fullWidth: true));
      } else {
        compactQueue.add(reminder);
      }
    }

    flushCompactQueue();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}
