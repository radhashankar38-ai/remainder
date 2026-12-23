import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/reminder.dart';
import '../state/reminder_store.dart';
import '../theme/app_theme.dart';
import '../widgets/settings_controls.dart';
import '../widgets/smooth_motion.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.store});

  final ReminderStore store;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double _scrollOffset = 0.0;

  ReminderStore get store => widget.store;

  String _formatDefaultTime(int hour, int minute, bool use24Hour) {
    final m = minute.toString().padLeft(2, '0');
    if (use24Hour) {
      return '${hour.toString().padLeft(2, '0')}:$m';
    }
    final period = hour >= 12 ? 'PM' : 'AM';
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    return '$h12:$m $period';
  }

  void _showSnack(BuildContext context, String message, {bool error = false}) {
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error ? scheme.errorContainer : null,
        ),
      );
  }

  Future<void> _editUserName(BuildContext context) async {
    final current = store.settings.userName;
    final controller = TextEditingController(text: current);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        String? error;
        return StatefulBuilder(
          builder: (ctx, setState) => AlertDialog(
            title: const Text('Your Name'),
            content: TextField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: 'Enter your name',
                errorText: error,
              ),
              onSubmitted: (_) {
                final v = controller.text.trim();
                if (v.isEmpty) {
                  setState(() => error = 'Please enter a name');
                } else {
                  Navigator.of(ctx).pop(v);
                }
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final v = controller.text.trim();
                  if (v.isEmpty) {
                    setState(() => error = 'Please enter a name');
                  } else {
                    Navigator.of(ctx).pop(v);
                  }
                },
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.primary,
                  foregroundColor: scheme.onPrimary,
                  shape: const StadiumBorder(),
                ),
                child: const Text('Save'),
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();
    if (updated != null) {
      await store.updateSettings(store.settings.copyWith(userName: updated));
      if (context.mounted) {
        _showSnack(context, 'Name updated to $updated.');
      }
    }
  }

  Future<void> _pickDefaultReminderTime(BuildContext context) async {
    final s = store.settings;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: s.defaultReminderHour,
        minute: s.defaultReminderMinute,
      ),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            alwaysUse24HourFormat: s.use24HourFormat,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked == null) return;
    await store.updateSettings(
      s.copyWith(
        defaultReminderHour: picked.hour,
        defaultReminderMinute: picked.minute,
      ),
    );
  }

  Future<void> _confirmClearCompleted(BuildContext context) async {
    final count = store.completedCount;
    if (count == 0) {
      _showSnack(context, 'No completed reminders to clear.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return AlertDialog(
          title: const Text('Clear completed?'),
          content: Text(
            'Remove $count completed ${count == 1 ? 'reminder' : 'reminders'} from local storage?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              child: const Text('Clear'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      final removed = await store.clearCompleted();
      if (context.mounted) {
        _showSnack(
          context,
          'Cleared $removed completed ${removed == 1 ? 'reminder' : 'reminders'}.',
        );
      }
    }
  }

  Future<void> _showExportDialog(BuildContext context) async {
    final jsonText = store.exportJson();
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final scheme = theme.colorScheme;
        return AlertDialog(
          title: const Text('Export JSON'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420, maxHeight: 320),
            child: Container(
              width: double.maxFinite,
              padding: const EdgeInsets.all(AppSpacing.s12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainer,
                borderRadius: AppRadii.borderMd,
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  jsonText,
                  style: AppTypography.monoSm(scheme.onSurface),
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: jsonText));
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                  _showSnack(context, 'Backup JSON copied to clipboard.');
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Copy JSON'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showImportDialog(BuildContext context) async {
    final controller = TextEditingController();
    final imported = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        String? error;
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              title: const Text('Import JSON'),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: controller,
                      maxLines: 8,
                      style: AppTypography.monoSm(scheme.onSurface),
                      decoration: InputDecoration(
                        hintText: 'Paste exported REMAINDER JSON here...',
                        errorText: error,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    final raw = controller.text.trim();
                    if (raw.isEmpty) {
                      setState(() => error = 'Paste backup JSON first');
                      return;
                    }
                    try {
                      await store.importJson(raw);
                      if (ctx.mounted) Navigator.of(ctx).pop(true);
                    } catch (_) {
                      setState(() => error = 'Invalid JSON backup format');
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: scheme.primary,
                    foregroundColor: scheme.onPrimary,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Import'),
                ),
              ],
            );
          },
        );
      },
    );
    controller.dispose();
    if (imported == true && context.mounted) {
      _showSnack(context, 'Backup JSON imported successfully.');
    }
  }

  Future<void> _confirmResetAllData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return AlertDialog(
          title: const Text('Reset all data?'),
          content: const Text(
            'This clears all reminders and restores default categories and settings for a fresh start.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await store.resetAllData();
      if (context.mounted) {
        _showSnack(context, 'All data cleared for a fresh start.');
      }
    }
  }

  Future<void> _confirmResetData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return AlertDialog(
          title: const Text('Load sample reminders?'),
          content: const Text(
            'This replaces your current reminders, categories, and settings with optional REMAINDER sample data.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              child: const Text('Load Samples'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await store.resetToDemoData();
      if (context.mounted) {
        _showSnack(context, 'Optional sample reminders loaded.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final semantic = context.semanticColors;
        final s = store.settings;

        return SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (notification.metrics.axis == Axis.vertical) {
                    final next = notification.metrics.pixels.clamp(0.0, 240.0);
                    if ((next - _scrollOffset).abs() >= 0.5) {
                      setState(() => _scrollOffset = next);
                    }
                  }
                  return false;
                },
                child: ScrollFadeEdge(
                  topFadeStrength: (_scrollOffset / 28.0).clamp(0.0, 1.0),
                  topFadeFraction: 0.11,
                  child: CustomScrollView(
                    slivers: [
                      // Header that smoothly fades transparent while scrolling
                      SliverToBoxAdapter(
                        child: ScrollFadeHeader(
                          scrollOffset: _scrollOffset,
                          fadeDistance: 84,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.pageMargin,
                              AppSpacing.lg,
                              AppSpacing.pageMargin,
                              AppSpacing.md,
                            ),
                            child: Text(
                              'Settings',
                              style: AppTypography.displayLgMobile(
                                scheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                      ),

                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      AppSpacing.sm,
                      AppSpacing.pageMargin,
                      140,
                    ),
                    sliver: SliverList.list(
                      children: [
                        // --- Section 1: Notifications ---
                        const SettingsSectionHeader(title: 'Notifications'),
                        const SizedBox(height: AppSpacing.s12),
                        SettingsCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    s.exactAlarmPermissionGranted
                                        ? Icons.verified_outlined
                                        : Icons.alarm_on_outlined,
                                    size: 22,
                                    color: s.exactAlarmPermissionGranted
                                        ? semantic.success
                                        : semantic.warning,
                                  ),
                                  const SizedBox(width: AppSpacing.s12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Exact Alarm Permission',
                                          style: theme.textTheme.titleMedium,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          s.exactAlarmPermissionGranted
                                              ? 'Granted — local reminders will trigger on time.'
                                              : 'Allow exact alarms so local reminders fire reliably in Doze mode.',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Align(
                                alignment: Alignment.centerRight,
                                child: FilledButton(
                                  onPressed: () async {
                                    final granted = await store.notifications
                                        .requestPermissions();
                                    await store.updateSettings(
                                      s.copyWith(
                                        exactAlarmPermissionGranted: granted,
                                      ),
                                    );
                                    if (context.mounted) {
                                      _showSnack(
                                        context,
                                        granted
                                            ? 'Notification & alarm permissions granted.'
                                            : 'Permission not granted yet — check browser or system settings.',
                                        error: !granted,
                                      );
                                    }
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor:
                                        s.exactAlarmPermissionGranted
                                            ? scheme.surfaceContainerHighest
                                            : scheme.primary,
                                    foregroundColor:
                                        s.exactAlarmPermissionGranted
                                            ? scheme.onSurface
                                            : scheme.onPrimary,
                                    shape: const StadiumBorder(),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.md,
                                      vertical: AppSpacing.sm,
                                    ),
                                  ),
                                  child: Text(
                                    s.exactAlarmPermissionGranted
                                        ? 'Permission Granted'
                                        : 'Grant Permission',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: s.exactAlarmPermissionGranted
                                          ? scheme.onSurface
                                          : scheme.onPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        SettingsCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s20,
                            vertical: AppSpacing.md,
                          ),
                          child: Column(
                            children: [
                              SettingsToggleTile(
                                title: 'Master Notifications',
                                subtitle: 'Enable all local scheduled alerts',
                                value: s.masterNotificationsEnabled,
                                onChanged: (v) => store.updateSettings(
                                  s.copyWith(masterNotificationsEnabled: v),
                                ),
                              ),
                              Divider(
                                height: AppSpacing.lg,
                                color: scheme.outlineVariant,
                              ),
                              SettingsToggleTile(
                                title: 'Alert Sound',
                                subtitle: 'Play tone when reminders trigger',
                                value: s.soundEnabled,
                                onChanged: (v) => store.updateSettings(
                                  s.copyWith(soundEnabled: v),
                                ),
                              ),
                              Divider(
                                height: AppSpacing.lg,
                                color: scheme.outlineVariant,
                              ),
                              SettingsToggleTile(
                                title: 'Haptic Feedback',
                                subtitle: 'Subtle vibration on checks and taps',
                                value: s.hapticsEnabled,
                                onChanged: (v) => store.updateSettings(
                                  s.copyWith(hapticsEnabled: v),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: AppSpacing.xl),

                        // --- Section 2: Snooze & Alerts ---
                        const SettingsSectionHeader(title: 'Snooze & Alerts'),
                        const SizedBox(height: AppSpacing.s12),
                        SettingsCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Default Snooze',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.s12),
                              SnoozeDurationSelector(
                                selectedMinutes: s.defaultSnoozeMinutes,
                                onSelect: (minutes) => store.updateSettings(
                                  s.copyWith(defaultSnoozeMinutes: minutes),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              Divider(
                                height: 1,
                                color: scheme.outlineVariant,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              OutlinedButton.icon(
                                onPressed: () {
                                  if (!s.masterNotificationsEnabled) {
                                    _showSnack(
                                      context,
                                      'Enable Master Notifications to test alerts.',
                                    );
                                    return;
                                  }
                                  store.notifications.triggerTestNotification();
                                },
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: scheme.surfaceContainer,
                                  foregroundColor: scheme.onSurface,
                                  side: BorderSide(color: scheme.outlineVariant),
                                  shape: const StadiumBorder(),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: 12,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.notifications_outlined,
                                  size: 18,
                                ),
                                label: const Text('Test Standard Notification'),
                              ),
                              const SizedBox(height: AppSpacing.s12),
                              OutlinedButton.icon(
                                onPressed: () {
                                  if (!s.masterNotificationsEnabled) {
                                    _showSnack(
                                      context,
                                      'Enable Master Notifications to test alarms.',
                                    );
                                    return;
                                  }
                                  store.notifications.triggerTestAlarm();
                                },
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: semantic.errorTint,
                                  foregroundColor: scheme.error,
                                  side: BorderSide(
                                    color: scheme.error.withValues(alpha: 0.45),
                                  ),
                                  shape: const StadiumBorder(),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: 12,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.notifications_active_outlined,
                                  size: 18,
                                ),
                                label: const Text('Test Alarm Mode'),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: AppSpacing.xl),

                        // --- Section 3: Appearance ---
                        const SettingsSectionHeader(title: 'Appearance'),
                        const SizedBox(height: AppSpacing.s12),
                        SettingsCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _ActionRow(
                                icon: Icons.person_outline_rounded,
                                title: 'Display Name',
                                subtitle: s.userName.trim().isEmpty
                                    ? 'Not set'
                                    : s.userName.trim(),
                                onTap: () => _editUserName(context),
                              ),
                              Divider(
                                height: AppSpacing.lg,
                                color: scheme.outlineVariant,
                              ),
                              Text(
                                'Theme Mode',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.s12),
                              ThemeModeSelector(
                                selected: s.themeMode,
                                onSelect: (mode) => store.updateSettings(
                                  s.copyWith(themeMode: mode),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: AppSpacing.xl),

                        // --- Section 4: Schedule & Lists ---
                        const SettingsSectionHeader(title: 'Schedule & Lists'),
                        const SizedBox(height: AppSpacing.s12),
                        SettingsCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s20,
                            vertical: AppSpacing.md,
                          ),
                          child: Column(
                            children: [
                              _ActionRow(
                                icon: Icons.schedule_outlined,
                                title: 'Default Reminder Time',
                                subtitle: _formatDefaultTime(
                                  s.defaultReminderHour,
                                  s.defaultReminderMinute,
                                  s.use24HourFormat,
                                ),
                                onTap: () => _pickDefaultReminderTime(context),
                              ),
                              Divider(
                                height: AppSpacing.lg,
                                color: scheme.outlineVariant,
                              ),
                              Row(
                                children: [
                                  Icon(
                                    Icons.sort_outlined,
                                    size: 20,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: AppSpacing.s12),
                                  Expanded(
                                    child: Text(
                                      'Default Sort Order',
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ),
                                  DropdownButtonHideUnderline(
                                    child: DropdownButton<ReminderSort>(
                                      value: s.defaultSort,
                                      dropdownColor:
                                          scheme.surfaceContainerHighest,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(color: scheme.onSurface),
                                      items: ReminderSort.values
                                          .map(
                                            (sort) => DropdownMenuItem(
                                              value: sort,
                                              child: Text(sort.label),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (next) {
                                        if (next != null) {
                                          store.updateSettings(
                                            s.copyWith(defaultSort: next),
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              Divider(
                                height: AppSpacing.lg,
                                color: scheme.outlineVariant,
                              ),
                              SettingsToggleTile(
                                title: '24-Hour Time',
                                subtitle: 'Display times like 14:30 instead of 2:30 PM',
                                value: s.use24HourFormat,
                                onChanged: (v) => store.updateSettings(
                                  s.copyWith(use24HourFormat: v),
                                ),
                              ),
                              Divider(
                                height: AppSpacing.lg,
                                color: scheme.outlineVariant,
                              ),
                              SettingsToggleTile(
                                title: 'Start Week on Monday',
                                subtitle: s.weekStartsOnMonday
                                    ? 'Calendar weeks start on Monday'
                                    : 'Calendar weeks start on Sunday',
                                value: s.weekStartsOnMonday,
                                onChanged: (v) => store.updateSettings(
                                  s.copyWith(weekStartsOnMonday: v),
                                ),
                              ),
                              Divider(
                                height: AppSpacing.lg,
                                color: scheme.outlineVariant,
                              ),
                              SettingsToggleTile(
                                title: 'Show Completed in Lists',
                                subtitle: 'Keep checked reminders visible in smart views',
                                value: s.showCompletedInLists,
                                onChanged: (v) => store.updateSettings(
                                  s.copyWith(showCompletedInLists: v),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: AppSpacing.xl),

                        // --- Section 5: Data & Storage ---
                        const SettingsSectionHeader(title: 'Data & Storage'),
                        const SizedBox(height: AppSpacing.s12),
                        SettingsCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s20,
                            vertical: AppSpacing.md,
                          ),
                          child: Column(
                            children: [
                              _ActionRow(
                                icon: Icons.cleaning_services_outlined,
                                title: 'Clear Completed',
                                subtitle:
                                    '${store.completedCount} completed ${store.completedCount == 1 ? 'reminder' : 'reminders'}',
                                onTap: () => _confirmClearCompleted(context),
                              ),
                              Divider(
                                height: AppSpacing.lg,
                                color: scheme.outlineVariant,
                              ),
                              _ActionRow(
                                icon: Icons.data_object_outlined,
                                title: 'Export JSON Backup',
                                subtitle: 'Preview or copy all local data',
                                onTap: () => _showExportDialog(context),
                              ),
                              Divider(
                                height: AppSpacing.lg,
                                color: scheme.outlineVariant,
                              ),
                              _ActionRow(
                                icon: Icons.file_upload_outlined,
                                title: 'Import JSON Backup',
                                subtitle: 'Restore reminders, categories & settings',
                                onTap: () => _showImportDialog(context),
                              ),
                              Divider(
                                height: AppSpacing.lg,
                                color: scheme.outlineVariant,
                              ),
                              _ActionRow(
                                icon: Icons.playlist_add_outlined,
                                title: 'Load Sample Reminders',
                                subtitle: 'Optional demo tasks to explore the app',
                                onTap: () => _confirmResetData(context),
                              ),
                              Divider(
                                height: AppSpacing.lg,
                                color: scheme.outlineVariant,
                              ),
                              _ActionRow(
                                icon: Icons.delete_sweep_outlined,
                                title: 'Reset All Data',
                                subtitle: 'Clear all tasks for a fresh start',
                                isDestructive: true,
                                onTap: () => _confirmResetAllData(context),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: AppSpacing.xl),

                        // --- App Info ---
                        SettingsCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s20,
                            vertical: AppSpacing.md,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: scheme.surfaceContainerHighest,
                                  borderRadius: AppRadii.borderMd,
                                ),
                                child: Icon(
                                  Icons.bolt_outlined,
                                  size: 20,
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.s12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'REMAINDER',
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    Text(
                                      'v1.1.0 · SAISRIRAM S',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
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
          ),
        );
      },
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = isDestructive ? scheme.error : scheme.onSurface;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.borderSm,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isDestructive ? scheme.error : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(color: fg),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isDestructive
                          ? scheme.error.withValues(alpha: 0.8)
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
