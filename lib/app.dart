import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models/reminder.dart';
import 'screens/categories_screen.dart';
import 'screens/create_edit_reminder_sheet.dart';
import 'screens/reminders_home_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/snooze_reschedule_sheet.dart';
import 'screens/username_prompt_screen.dart';
import 'state/reminder_store.dart';
import 'theme/app_theme.dart';
import 'widgets/alert_overlays.dart';
import 'widgets/smooth_motion.dart';

class _SmoothScrollBehavior extends MaterialScrollBehavior {
  const _SmoothScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    final platform = Theme.of(context).platform;
    if (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS) {
      return const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      );
    }
    return const ClampingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    );
  }
}

class PulseApp extends StatelessWidget {
  const PulseApp({super.key, required this.store});

  final ReminderStore store;

  static Future<void> openCreateEditSheet(
    BuildContext context,
    ReminderStore store, {
    Reminder? reminder,
    String? initialCategoryId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: const AnimationStyle(
        duration: AppDurations.sheetEnter,
        reverseDuration: AppDurations.sheetExit,
        curve: AppCurves.emphasized,
      ),
      builder: (ctx) => CreateEditReminderSheet(
        store: store,
        existingReminder: reminder,
        initialCategoryId: initialCategoryId,
      ),
    );
  }

  static Future<void> openSnoozeSheet(
    BuildContext context,
    ReminderStore store,
    Reminder reminder,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: const AnimationStyle(
        duration: AppDurations.sheetEnter,
        reverseDuration: AppDurations.sheetExit,
        curve: AppCurves.emphasized,
      ),
      builder: (ctx) => SnoozeRescheduleSheet(
        store: store,
        reminder: reminder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final mode = store.settings.themeMode.toFlutterThemeMode;
        return MaterialApp(
          title: 'REMAINDER',
          debugShowCheckedModeBanner: false,
          scrollBehavior: const _SmoothScrollBehavior(),
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: mode,
          themeAnimationDuration: const Duration(milliseconds: 280),
          themeAnimationCurve: AppCurves.emphasized,
          home: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            switchInCurve: AppCurves.emphasized,
            switchOutCurve: Curves.easeIn,
            child: store.settings.userName.trim().isEmpty
                ? UsernamePromptScreen(
                    key: const ValueKey('username_prompt'),
                    store: store,
                  )
                : PulseShell(
                    key: const ValueKey('pulse_shell'),
                    store: store,
                  ),
          ),
        );
      },
    );
  }
}

class PulseShell extends StatefulWidget {
  const PulseShell({super.key, required this.store});

  final ReminderStore store;

  @override
  State<PulseShell> createState() => _PulseShellState();
}

class _PulseShellState extends State<PulseShell>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  late final AnimationController _tabController;
  late final Animation<double> _tabFade;
  late final Animation<Offset> _tabSlide;

  @override
  void initState() {
    super.initState();
    _tabController = AnimationController(
      vsync: this,
      duration: AppDurations.tabSwitch,
      value: 1.0,
    );
    _tabFade = CurvedAnimation(
      parent: _tabController,
      curve: AppCurves.emphasized,
    );
    _tabSlide = Tween<Offset>(
      begin: const Offset(0, 0.016),
      end: Offset.zero,
    ).animate(_tabFade);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _switchTab(int index) {
    if (_selectedIndex == index) return;
    if (widget.store.settings.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    setState(() => _selectedIndex = index);
    _tabController.forward(from: 0.0);
  }

  void _openCreate({String? categoryId}) {
    if (widget.store.settings.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    PulseApp.openCreateEditSheet(
      context,
      widget.store,
      initialCategoryId: categoryId ?? widget.store.selectedCategoryId,
    );
  }

  void _openEdit(Reminder reminder) {
    PulseApp.openCreateEditSheet(
      context,
      widget.store,
      reminder: reminder,
    );
  }

  void _openSnooze(Reminder reminder) {
    PulseApp.openSnoozeSheet(context, widget.store, reminder);
  }

  void _selectCategoryAndNavigate(String categoryId) {
    widget.store.setSelectedCategory(categoryId);
    widget.store.setActiveFilter(SmartFilter.all);
    _switchTab(0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final semantic = context.semanticColors;

    return Scaffold(
      extendBody: true,
      backgroundColor: colors.surface,
      body: Stack(
        children: [
          FadeTransition(
            opacity: _tabFade,
            child: SlideTransition(
              position: _tabSlide,
              child: IndexedStack(
                index: _selectedIndex,
                children: [
                  RemindersHomeScreen(
                    store: widget.store,
                    onCreateReminder: () => _openCreate(),
                    onEditReminder: _openEdit,
                    onSnoozeReminder: _openSnooze,
                  ),
                  CategoriesScreen(
                    store: widget.store,
                    onSelectCategory: _selectCategoryAndNavigate,
                    onCreateReminder: (catId) => _openCreate(categoryId: catId),
                  ),
                  SettingsScreen(store: widget.store),
                ],
              ),
            ),
          ),

          // Extended monochrome pill FAB above the floating nav (hidden on Settings)
          Positioned(
            right: AppSpacing.pageMargin,
            bottom: 100 + MediaQuery.paddingOf(context).bottom,
            child: AnimatedScale(
              scale: _selectedIndex != 2 ? 1.0 : 0.0,
              duration: AppDurations.stateChange,
              curve: AppCurves.emphasized,
              child: AnimatedOpacity(
                opacity: _selectedIndex != 2 ? 1.0 : 0.0,
                duration: AppDurations.stateChange,
                child: IgnorePointer(
                  ignoring: _selectedIndex == 2,
                  child: _NewReminderFab(
                    onPressed: () => _openCreate(),
                  ),
                ),
              ),
            ),
          ),

          // Compact monochrome floating pill bottom navigation bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 16 + MediaQuery.paddingOf(context).bottom,
            child: Center(
              child: RepaintBoundary(
                child: _FloatingNavBar(
                  selectedIndex: _selectedIndex,
                  backgroundColor: semantic.einkNav,
                  borderColor: semantic.einkNavBorder,
                  activeColor: colors.primary,
                  onActiveColor: colors.onPrimary,
                  inactiveColor: colors.onSurfaceVariant,
                  onTap: _switchTab,
                ),
              ),
            ),
          ),

          // Live in-app notification banner & full-screen Alarm Mode overlay
          ListenableBuilder(
            listenable: widget.store.notifications,
            builder: (context, _) {
              final banner = widget.store.notifications.activeBanner;
              final alarm = widget.store.notifications.activeAlarm;
              return Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      switchInCurve: AppCurves.emphasized,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, anim) {
                        return FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, -0.35),
                              end: Offset.zero,
                            ).animate(anim),
                            child: child,
                          ),
                        );
                      },
                      child: banner == null
                          ? const SizedBox.shrink()
                          : ReminderNotificationBanner(
                              key: ValueKey(
                                '${banner.reminder.id}_${banner.triggeredAt.millisecondsSinceEpoch}',
                              ),
                              alert: banner,
                              store: widget.store,
                            ),
                    ),
                  ),
                  Positioned.fill(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      switchInCurve: AppCurves.emphasized,
                      switchOutCurve: Curves.easeIn,
                      child: alarm == null
                          ? const SizedBox.shrink()
                          : FullScreenAlarmOverlay(
                              key: ValueKey(
                                '${alarm.reminder.id}_${alarm.triggeredAt.millisecondsSinceEpoch}',
                              ),
                              alert: alarm,
                              store: widget.store,
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _NewReminderFab extends StatelessWidget {
  const _NewReminderFab({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return SmoothPressScale(
      scale: 0.94,
      hoverScale: 1.03,
      child: Material(
        color: colors.primary,
        borderRadius: AppRadii.borderFull,
        elevation: 10,
        shadowColor: Colors.black.withValues(alpha: 0.45),
        child: InkWell(
          onTap: onPressed,
          borderRadius: AppRadii.borderFull,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.s12,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add, size: 20, color: colors.onPrimary),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'New Reminder',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.onPrimary,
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

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({
    required this.selectedIndex,
    required this.backgroundColor,
    required this.borderColor,
    required this.activeColor,
    required this.onActiveColor,
    required this.inactiveColor,
    required this.onTap,
  });

  final int selectedIndex;
  final Color backgroundColor;
  final Color borderColor;
  final Color activeColor;
  final Color onActiveColor;
  final Color inactiveColor;
  final ValueChanged<int> onTap;

  static const _items = [
    (icon: Icons.task_alt_outlined, activeIcon: Icons.task_alt, label: 'Reminders'),
    (icon: Icons.folder_outlined, activeIcon: Icons.folder, label: 'Categories'),
    (icon: Icons.settings_outlined, activeIcon: Icons.settings, label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: AppRadii.borderFull,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          height: 70,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: AppRadii.borderFull,
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(_items.length, (index) {
              final item = _items[index];
              final isSelected = index == selectedIndex;
              return Padding(
                padding: EdgeInsets.only(
                  left: index == 0 ? 0 : 6,
                ),
                child: Semantics(
                  button: true,
                  selected: isSelected,
                  label: item.label,
                  child: GestureDetector(
                    onTap: () => onTap(index),
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: AppCurves.emphasized,
                      height: 52,
                      padding: EdgeInsets.symmetric(
                        horizontal: isSelected ? 22 : 16,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? activeColor : Colors.transparent,
                        borderRadius: AppRadii.borderFull,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isSelected ? item.activeIcon : item.icon,
                            size: 25,
                            color: isSelected ? onActiveColor : inactiveColor,
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 200),
                            curve: AppCurves.emphasized,
                            child: isSelected
                                ? Padding(
                                    padding: const EdgeInsets.only(left: 8),
                                    child: Text(
                                      item.label,
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: onActiveColor,
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
