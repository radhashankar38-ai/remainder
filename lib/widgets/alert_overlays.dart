import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/notification_alarm_service.dart';
import '../state/reminder_store.dart';
import '../theme/app_theme.dart';

/// Top floating notification banner for standard reminders that fire in-app.
class ReminderNotificationBanner extends StatefulWidget {
  const ReminderNotificationBanner({
    super.key,
    required this.alert,
    required this.store,
  });

  final TriggeredAlert alert;
  final ReminderStore store;

  @override
  State<ReminderNotificationBanner> createState() =>
      _ReminderNotificationBannerState();
}

class _ReminderNotificationBannerState
    extends State<ReminderNotificationBanner> {
  Timer? _autoDismiss;

  @override
  void initState() {
    super.initState();
    _scheduleAutoDismiss();
  }

  @override
  void didUpdateWidget(covariant ReminderNotificationBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.alert.triggeredAt != widget.alert.triggeredAt) {
      _scheduleAutoDismiss();
    }
  }

  void _scheduleAutoDismiss() {
    _autoDismiss?.cancel();
    _autoDismiss = Timer(const Duration(seconds: 9), () {
      if (mounted) widget.store.notifications.dismissBanner();
    });
  }

  @override
  void dispose() {
    _autoDismiss?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final reminder = widget.alert.reminder;
    final snoozeMins = widget.store.settings.defaultSnoozeMinutes;

    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Material(
              color: Colors.transparent,
              child: ClipRRect(
                borderRadius: AppRadii.borderXl,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest
                          .withValues(alpha: 0.94),
                      borderRadius: AppRadii.borderXl,
                      border: Border.all(
                        color: colors.primary.withValues(alpha: 0.35),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: colors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.notifications_active_rounded,
                                size: 20,
                                color: colors.onPrimary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.s12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.alert.isTest
                                        ? 'TEST NOTIFICATION'
                                        : 'REMINDER DUE',
                                    style: AppTypography.monoSm(
                                      colors.onSurfaceVariant,
                                    ).copyWith(
                                      fontSize: 10,
                                      letterSpacing: 1.2,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    reminder.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  if (reminder.notes.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      reminder.notes,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: widget.store.notifications.dismissBanner,
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Dismiss',
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        Wrap(
                          alignment: WrapAlignment.end,
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            if (!widget.alert.isTest) ...[
                              OutlinedButton(
                                onPressed: () {
                                  widget.store.snoozeReminder(
                                    reminder.id,
                                    Duration(minutes: snoozeMins),
                                  );
                                  widget.store.notifications.dismissBanner();
                                },
                                style: OutlinedButton.styleFrom(
                                  shape: const StadiumBorder(),
                                  side: BorderSide(color: colors.outlineVariant),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                ),
                                child: Text('Snooze ${snoozeMins}m'),
                              ),
                              FilledButton.icon(
                                onPressed: () {
                                  widget.store.toggleComplete(reminder.id);
                                  widget.store.notifications.dismissBanner();
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: colors.primary,
                                  foregroundColor: colors.onPrimary,
                                  shape: const StadiumBorder(),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                ),
                                icon: const Icon(Icons.check_rounded, size: 16),
                                label: const Text('Done'),
                              ),
                            ] else
                              FilledButton(
                                onPressed:
                                    widget.store.notifications.dismissBanner,
                                style: FilledButton.styleFrom(
                                  backgroundColor: colors.primary,
                                  foregroundColor: colors.onPrimary,
                                  shape: const StadiumBorder(),
                                ),
                                child: const Text('Got it'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen minimal alarm overlay for `alarmMode == true` reminders.
class FullScreenAlarmOverlay extends StatelessWidget {
  const FullScreenAlarmOverlay({
    super.key,
    required this.alert,
    required this.store,
  });

  final TriggeredAlert alert;
  final ReminderStore store;

  void _completeOrStop() {
    if (!alert.isTest) {
      store.toggleComplete(alert.reminder.id);
    }
    store.notifications.dismissAlarm();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reminder = alert.reminder;

    return Material(
      color: const Color(0xFF0B0404),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.xl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lightError.withValues(alpha: 0.2),
                        borderRadius: AppRadii.borderFull,
                        border: Border.all(
                          color: AppColors.darkError.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        alert.isTest ? 'TEST ALARM' : 'ALARM',
                        style: AppTypography.monoSm(AppColors.darkError)
                            .copyWith(
                          letterSpacing: 2.0,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        reminder.title,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineLarge?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      if (reminder.notes.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.s12),
                        Text(
                          reminder.notes,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton.icon(
                        onPressed: _completeOrStop,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: 18,
                          ),
                        ),
                        icon: const Icon(Icons.alarm_off_rounded, size: 22),
                        label: Text(
                          alert.isTest
                              ? 'Stop Test Alarm'
                              : 'Complete & Stop Alarm',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.black,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextButton(
                        onPressed: store.notifications.dismissAlarm,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white70,
                        ),
                        child: const Text('Dismiss'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
