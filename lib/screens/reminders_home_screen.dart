import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/reminder.dart';
import '../services/dynamic_icon_service.dart';
import '../state/reminder_store.dart';
import '../theme/app_theme.dart';
import '../widgets/home_bento_overview.dart';
import '../widgets/home_reminder_cards.dart';
import '../widgets/smooth_motion.dart';

class RemindersHomeScreen extends StatefulWidget {
  const RemindersHomeScreen({
    super.key,
    required this.store,
    required this.onCreateReminder,
    required this.onEditReminder,
    required this.onSnoozeReminder,
  });

  final ReminderStore store;
  final VoidCallback onCreateReminder;
  final ValueChanged<Reminder> onEditReminder;
  final ValueChanged<Reminder> onSnoozeReminder;

  @override
  State<RemindersHomeScreen> createState() => _RemindersHomeScreenState();
}

class _RemindersHomeScreenState extends State<RemindersHomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _searchExpanded = false;
  bool _filterExpanded = false;
  double _scrollOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.store.searchQuery;
    if (widget.store.searchQuery.isNotEmpty) {
      _searchExpanded = true;
    }
  }

  @override
  void didUpdateWidget(covariant RemindersHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_searchController.text != widget.store.searchQuery) {
      _searchController.text = widget.store.searchQuery;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _searchExpanded = !_searchExpanded;
      if (_searchExpanded) {
        _filterExpanded = false;
      }
    });
    if (_searchExpanded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocusNode.requestFocus();
      });
    } else {
      _searchFocusNode.unfocus();
      if (widget.store.searchQuery.isNotEmpty) {
        _searchController.clear();
        widget.store.setSearchQuery('');
      }
    }
  }

  void _toggleFilterPopover() {
    setState(() {
      _filterExpanded = !_filterExpanded;
      if (_filterExpanded) {
        _searchExpanded = false;
        _searchFocusNode.unfocus();
      }
    });
  }

  void _handleToggleComplete(Reminder reminder) {
    final wasDone = reminder.isCompleted;
    if (widget.store.settings.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    widget.store.toggleComplete(reminder.id);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          wasDone
              ? 'Restored "${reminder.title}"'
              : 'Completed "${reminder.title}"',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => widget.store.toggleComplete(reminder.id),
        ),
      ),
    );
  }

  void _handleDelete(Reminder reminder) {
    widget.store.deleteReminder(reminder.id);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Deleted "${reminder.title}"',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => widget.store.undoDelete(),
        ),
      ),
    );
  }

  String _greetingLabel() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  bool get _hasActiveRefinements =>
      widget.store.priorityFilter != null ||
      widget.store.tagFilter != null ||
      widget.store.sortBy != widget.store.settings.defaultSort;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final items = store.filteredReminders;
        final selectedCategory = store.selectedCategoryId != null
            ? store.categoryById(store.selectedCategoryId!)
            : null;
        final dateLabel =
            DateFormat('EEE, MMM d').format(DateTime.now()).toUpperCase();

        return SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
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
                child: Column(
                  children: [
                    // Pinned expandable Search/Filter tray (only takes space when active)
                    AnimatedSize(
                      duration: AppDurations.sheetEnter,
                      curve: AppCurves.emphasized,
                      alignment: Alignment.topCenter,
                      child: (!_searchExpanded && !_filterExpanded)
                          ? const SizedBox(width: double.infinity)
                          : Container(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.pageMargin,
                                AppSpacing.md,
                                AppSpacing.pageMargin,
                                AppSpacing.sm,
                              ),
                              color: scheme.surface,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        _searchExpanded
                                            ? 'SEARCH'
                                            : 'SORT & FILTER',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                          letterSpacing: 1.4,
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          _HeaderIconButton(
                                            icon: Icons.search_rounded,
                                            tooltip: 'Search reminders',
                                            isActive: _searchExpanded ||
                                                store.searchQuery.isNotEmpty,
                                            onPressed: _toggleSearch,
                                          ),
                                          const SizedBox(width: AppSpacing.sm),
                                          _HeaderIconButton(
                                            icon: Icons.tune_rounded,
                                            tooltip:
                                                'Filter and sort reminders',
                                            isActive: _filterExpanded ||
                                                _hasActiveRefinements,
                                            onPressed: _toggleFilterPopover,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  if (_searchExpanded)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        top: AppSpacing.md,
                                      ),
                                      child: TextField(
                                        controller: _searchController,
                                        focusNode: _searchFocusNode,
                                        textInputAction: TextInputAction.search,
                                        onChanged: store.setSearchQuery,
                                        decoration: InputDecoration(
                                          hintText:
                                              'Search title, notes, or #tag...',
                                          prefixIcon: Icon(
                                            Icons.search_rounded,
                                            size: 20,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                          suffixIcon:
                                              store.searchQuery.isNotEmpty
                                                  ? IconButton(
                                                      icon: const Icon(
                                                        Icons.close_rounded,
                                                        size: 18,
                                                      ),
                                                      tooltip: 'Clear search',
                                                      onPressed: () {
                                                        _searchController
                                                            .clear();
                                                        store
                                                            .setSearchQuery('');
                                                      },
                                                    )
                                                  : null,
                                          border: const OutlineInputBorder(
                                            borderRadius: AppRadii.borderFull,
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: AppRadii.borderFull,
                                            borderSide: BorderSide(
                                              color: scheme.outlineVariant,
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: AppRadii.borderFull,
                                            borderSide: BorderSide(
                                              color: scheme.primary,
                                              width: 1.5,
                                            ),
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.md,
                                            vertical: AppSpacing.sm,
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (_filterExpanded)
                                    _FilterSortPopover(
                                      store: store,
                                      onClose: () => setState(
                                        () => _filterExpanded = false,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                    ),

                    // Full-height scrollable body with smooth top fade-out
                    Expanded(
                      child: ScrollFadeEdge(
                        topFadeStrength: (_scrollOffset / 28.0).clamp(0.0, 1.0),
                        topFadeFraction: 0.11,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.pageMargin,
                            AppSpacing.md,
                            AppSpacing.pageMargin,
                            164, // Clear floating FAB + pill bottom nav
                          ),
                          children: [
                            if (!_searchExpanded && !_filterExpanded) ...[
                              ScrollFadeHeader(
                                scrollOffset: _scrollOffset,
                                fadeDistance: 84,
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.md,
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              dateLabel,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                                letterSpacing: 1.4,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'REMAINDER',
                                                    style: AppTypography
                                                        .displayLgMobile(
                                                      scheme.onSurface,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  ValueListenableBuilder<
                                                      DynamicIconState>(
                                                    valueListenable:
                                                        DynamicIconService
                                                            .stateNotifier,
                                                    builder:
                                                        (context, state, _) {
                                                      return Transform.translate(
                                                        offset:
                                                            const Offset(0, -4),
                                                        child: AnimatedSwitcher(
                                                          duration:
                                                              const Duration(
                                                            milliseconds: 240,
                                                          ),
                                                          switchInCurve:
                                                              AppCurves
                                                                  .emphasized,
                                                          switchOutCurve:
                                                              Curves.easeIn,
                                                          transitionBuilder:
                                                              (child, anim) {
                                                            return FadeTransition(
                                                              opacity: anim,
                                                              child:
                                                                  ScaleTransition(
                                                                scale: Tween<
                                                                    double>(
                                                                  begin: 0.72,
                                                                  end: 1.0,
                                                                ).animate(anim),
                                                                child: child,
                                                              ),
                                                            );
                                                          },
                                                          child: Image.asset(
                                                            state.assetPath,
                                                            key: ValueKey(
                                                              state.key,
                                                            ),
                                                            height: 18,
                                                            filterQuality:
                                                                FilterQuality
                                                                    .high,
                                                            semanticLabel:
                                                                'Task completion status',
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Row(
                                        children: [
                                          _HeaderIconButton(
                                            icon: Icons.search_rounded,
                                            tooltip: 'Search reminders',
                                            isActive: _searchExpanded ||
                                                store.searchQuery.isNotEmpty,
                                            onPressed: _toggleSearch,
                                          ),
                                          const SizedBox(width: AppSpacing.sm),
                                          _HeaderIconButton(
                                            icon: Icons.tune_rounded,
                                            tooltip:
                                                'Filter and sort reminders',
                                            isActive: _filterExpanded ||
                                                _hasActiveRefinements,
                                            onPressed: _toggleFilterPopover,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                        // Category Filter Scope Banner (when entered from Categories)
                        if (selectedCategory != null) ...[
                          Container(
                            margin:
                                const EdgeInsets.only(bottom: AppSpacing.md),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHigh,
                              borderRadius: AppRadii.borderFull,
                              border: Border.all(color: scheme.outlineVariant),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  selectedCategory.iconData,
                                  size: 16,
                                  color: scheme.onSurface,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'Category: ${selectedCategory.name}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelMedium,
                                  ),
                                ),
                                InkWell(
                                  onTap: () => store.setSelectedCategory(null),
                                  borderRadius: AppRadii.borderFull,
                                  child: Padding(
                                    padding: const EdgeInsets.all(2),
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        // Hero Username Greeting right before Today's Focus
                        if (store.settings.userName.trim().isNotEmpty) ...[
                          ScrollFadeHeader(
                            scrollOffset: _scrollOffset,
                            fadeDistance: 140,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                top: AppSpacing.xs,
                                bottom: AppSpacing.md,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _greetingLabel().toUpperCase(),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      letterSpacing: 1.6,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: ValueListenableBuilder<
                                        DynamicIconState>(
                                      valueListenable:
                                          DynamicIconService.stateNotifier,
                                      builder: (context, iconState, _) {
                                        final targetColor = iconState
                                            .accentColor(theme.brightness);
                                        return TweenAnimationBuilder<Color?>(
                                          tween: ColorTween(
                                            end: targetColor,
                                          ),
                                          duration: const Duration(
                                            milliseconds: 280,
                                          ),
                                          curve: AppCurves.emphasized,
                                          builder: (context, color, _) {
                                            return Text(
                                              store.settings.userName.trim(),
                                              maxLines: 1,
                                              style: AppTypography.displayLg(
                                                color ?? targetColor,
                                              ).copyWith(
                                                fontSize: 46,
                                                height: 1.05,
                                                letterSpacing: 0.2,
                                              ),
                                            );
                                          },
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],

                        // Hero Asymmetric Bento Grid
                        HomeBentoOverview(
                          store: store,
                          onSelectFilter: store.setActiveFilter,
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // Smart Filter Chips Strip
                        _SmartFilterStrip(store: store),
                        const SizedBox(height: AppSpacing.lg),

                        // Active Reminder Cards (smoothly animated switch)
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          switchInCurve: AppCurves.emphasized,
                          switchOutCurve: Curves.easeIn,
                          child: items.isEmpty
                              ? KeyedSubtree(
                                  key: ValueKey('empty_${store.activeFilter.name}'),
                                  child: _EmptyRemindersCard(
                                    filter: store.activeFilter,
                                    isFreshStart: store.reminders.isEmpty,
                                    hasFilters: store.searchQuery.isNotEmpty ||
                                        store.priorityFilter != null ||
                                        store.tagFilter != null ||
                                        store.selectedCategoryId != null,
                                    onClearFilters: () {
                                      _searchController.clear();
                                      store.clearFilters();
                                    },
                                    onCreate: widget.onCreateReminder,
                                  ),
                                )
                              : KeyedSubtree(
                                  key: ValueKey(
                                    'list_${store.activeFilter.name}_${store.selectedCategoryId ?? 'all'}_${store.sortBy.name}',
                                  ),
                                  child: SmoothFadeSlideIn(
                                    offsetY: 8,
                                    duration: const Duration(milliseconds: 240),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: _buildBentoReminderList(
                                        context,
                                        store,
                                        items,
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                      ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildBentoReminderList(
    BuildContext context,
    ReminderStore store,
    List<Reminder> items,
  ) {
    final widgets = <Widget>[];
    final compactQueue = <Reminder>[];
    final use24 = store.settings.use24HourFormat;
    final haptics = store.settings.hapticsEnabled;

    void flushCompactQueue() {
      if (compactQueue.isEmpty) return;
      for (var i = 0; i < compactQueue.length; i += 2) {
        if (i + 1 < compactQueue.length) {
          final left = compactQueue[i];
          final right = compactQueue[i + 1];
          widgets.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _SwipeableCard(
                      reminder: left,
                      onDelete: () => _handleDelete(left),
                      onSnooze: () => widget.onSnoozeReminder(left),
                      child: HomeCompactBentoCard(
                        reminder: left,
                        category: store.categoryById(left.categoryId),
                        use24Hour: use24,
                        onTap: () => widget.onEditReminder(left),
                        onLongPress: () => widget.onSnoozeReminder(left),
                        onToggleComplete: () => _handleToggleComplete(left),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: _SwipeableCard(
                      reminder: right,
                      onDelete: () => _handleDelete(right),
                      onSnooze: () => widget.onSnoozeReminder(right),
                      child: HomeCompactBentoCard(
                        reminder: right,
                        category: store.categoryById(right.categoryId),
                        use24Hour: use24,
                        onTap: () => widget.onEditReminder(right),
                        onLongPress: () => widget.onSnoozeReminder(right),
                        onToggleComplete: () => _handleToggleComplete(right),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
          widgets.add(const SizedBox(height: AppSpacing.md));
        } else {
          final single = compactQueue[i];
          widgets.add(
            _SwipeableCard(
              reminder: single,
              onDelete: () => _handleDelete(single),
              onSnooze: () => widget.onSnoozeReminder(single),
              child: HomeFullWidthReminderCard(
                reminder: single,
                category: store.categoryById(single.categoryId),
                use24Hour: use24,
                onTap: () => widget.onEditReminder(single),
                onLongPress: () => widget.onSnoozeReminder(single),
                onToggleComplete: () => _handleToggleComplete(single),
                onSnooze: () => widget.onSnoozeReminder(single),
              ),
            ),
          );
          widgets.add(const SizedBox(height: AppSpacing.md));
        }
      }
      compactQueue.clear();
    }

    for (final reminder in items) {
      final isUrgentCard = !reminder.isCompleted &&
          (reminder.priority == ReminderPriority.urgent ||
              (reminder.isOverdue && reminder.alarmMode));
      final isFullWidthCard = reminder.priority == ReminderPriority.high ||
          reminder.isCompleted ||
          reminder.subtasks.isNotEmpty;

      if (isUrgentCard) {
        flushCompactQueue();
        widgets.add(
          _SwipeableCard(
            reminder: reminder,
            onDelete: () => _handleDelete(reminder),
            onSnooze: () => widget.onSnoozeReminder(reminder),
            child: HomeUrgentReminderCard(
              reminder: reminder,
              category: store.categoryById(reminder.categoryId),
              use24Hour: use24,
              hapticsEnabled: haptics,
              onTap: () => widget.onEditReminder(reminder),
              onLongPress: () => widget.onSnoozeReminder(reminder),
              onComplete: () => _handleToggleComplete(reminder),
              onSnooze: () => widget.onSnoozeReminder(reminder),
            ),
          ),
        );
        widgets.add(const SizedBox(height: AppSpacing.md));
      } else if (isFullWidthCard) {
        flushCompactQueue();
        widgets.add(
          _SwipeableCard(
            reminder: reminder,
            onDelete: () => _handleDelete(reminder),
            onSnooze: () => widget.onSnoozeReminder(reminder),
            child: HomeFullWidthReminderCard(
              reminder: reminder,
              category: store.categoryById(reminder.categoryId),
              use24Hour: use24,
              onTap: () => widget.onEditReminder(reminder),
              onLongPress: () => widget.onSnoozeReminder(reminder),
              onToggleComplete: () => _handleToggleComplete(reminder),
              onSnooze: () => widget.onSnoozeReminder(reminder),
            ),
          ),
        );
        widgets.add(const SizedBox(height: AppSpacing.md));
      } else {
        compactQueue.add(reminder);
      }
    }

    flushCompactQueue();
    if (widgets.isNotEmpty) {
      widgets.removeLast();
    }
    return widgets;
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.isActive,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final bool isActive;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      style: IconButton.styleFrom(
        fixedSize: const Size(40, 40),
        backgroundColor:
            isActive ? scheme.primary : scheme.surfaceContainer,
        foregroundColor:
            isActive ? scheme.onPrimary : scheme.onSurface,
        shape: CircleBorder(
          side: BorderSide(
            color: isActive ? scheme.primary : scheme.outlineVariant,
          ),
        ),
      ),
      icon: Icon(icon, size: 20),
    );
  }
}

class _FilterSortPopover extends StatelessWidget {
  const _FilterSortPopover({
    required this.store,
    required this.onClose,
  });

  final ReminderStore store;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tags = store.allTags;

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: AppRadii.borderLg,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SORT & FILTER',
                style: AppTypography.monoSm(scheme.onSurfaceVariant)
                    .copyWith(letterSpacing: 1.0),
              ),
              Row(
                children: [
                  if (store.priorityFilter != null ||
                      store.tagFilter != null ||
                      store.sortBy != store.settings.defaultSort)
                    TextButton(
                      onPressed: () {
                        store.setPriorityFilter(null);
                        store.setTagFilter(null);
                        store.setSortBy(store.settings.defaultSort);
                      },
                      style: TextButton.styleFrom(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 4,
                        ),
                      ),
                      child: Text(
                        'Reset',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  TextButton(
                    onPressed: onClose,
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 4,
                      ),
                    ),
                    child: Text(
                      'Done',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs + 2,
            runSpacing: AppSpacing.xs + 2,
            children: [
              for (final sort in ReminderSort.values)
                _PillOption(
                  label: sort.label,
                  selected: store.sortBy == sort,
                  onTap: () => store.setSortBy(sort),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs + 2,
            runSpacing: AppSpacing.xs + 2,
            children: [
              for (final priority in ReminderPriority.values)
                _PillOption(
                  label: priority.label,
                  selected: store.priorityFilter == priority,
                  isDanger: priority == ReminderPriority.urgent,
                  accentColor: priority == ReminderPriority.low
                      ? null
                      : priorityAccentColor(priority, theme.brightness),
                  accentForeground: priority == ReminderPriority.low
                      ? null
                      : priorityAccentForeground(priority, theme.brightness),
                  onTap: () => store.setPriorityFilter(
                    store.priorityFilter == priority ? null : priority,
                  ),
                ),
              for (final tag in tags.take(6))
                _PillOption(
                  label: '#$tag',
                  selected: store.tagFilter == tag,
                  isMono: true,
                  onTap: () => store.setTagFilter(
                    store.tagFilter == tag ? null : tag,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PillOption extends StatelessWidget {
  const _PillOption({
    required this.label,
    required this.selected,
    required this.onTap,
    this.isDanger = false,
    this.isMono = false,
    this.accentColor,
    this.accentForeground,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool isDanger;
  final bool isMono;
  final Color? accentColor;
  final Color? accentForeground;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;

    final Color bg;
    final Color fg;
    final Color border;

    if (selected) {
      bg = accentColor ?? (isDanger ? scheme.error : scheme.primary);
      fg = accentForeground ?? (isDanger ? scheme.onError : scheme.onPrimary);
      border = bg;
    } else if (accentColor != null) {
      bg = accentColor!.withValues(alpha: 0.14);
      fg = isDanger ? scheme.error : (Theme.of(context).brightness == Brightness.dark ? accentColor! : accentForeground ?? scheme.onSurface);
      border = accentColor!.withValues(alpha: 0.50);
    } else if (isDanger) {
      bg = semantics.errorTint;
      fg = scheme.error;
      border = scheme.error.withValues(alpha: 0.45);
    } else {
      bg = Colors.transparent;
      fg = scheme.onSurfaceVariant;
      border = scheme.outlineVariant;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.borderFull,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s12,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: AppRadii.borderFull,
          border: Border.all(color: border),
        ),
        child: Text(
          label,
          style: isMono
              ? AppTypography.monoSm(fg)
              : Theme.of(context).textTheme.labelMedium?.copyWith(color: fg),
        ),
      ),
    );
  }
}

class _SmartFilterStrip extends StatelessWidget {
  const _SmartFilterStrip({required this.store});

  final ReminderStore store;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;

    int? countFor(SmartFilter filter) => switch (filter) {
          SmartFilter.today => store.todayCount,
          SmartFilter.upcoming => store.upcomingCount,
          SmartFilter.overdue => store.overdueCount,
          SmartFilter.all => null,
          SmartFilter.completed => null,
        };

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (var i = 0; i < SmartFilter.values.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            Builder(builder: (context) {
              final filter = SmartFilter.values[i];
              final isSelected = store.activeFilter == filter;
              final isOverdue = filter == SmartFilter.overdue;
              final count = countFor(filter);
              final showErrorTint = isOverdue && (count ?? 0) > 0;

              final Color bg;
              final Color fg;
              final Color border;

              if (isSelected) {
                bg = showErrorTint ? scheme.error : scheme.primary;
                fg = showErrorTint ? scheme.onError : scheme.onPrimary;
                border = bg;
              } else if (showErrorTint) {
                bg = semantics.errorTint;
                fg = scheme.error;
                border = scheme.error.withValues(alpha: 0.45);
              } else {
                bg = scheme.surfaceContainer;
                fg = scheme.onSurfaceVariant;
                border = scheme.outlineVariant;
              }

              return Semantics(
                button: true,
                selected: isSelected,
                label: count != null ? '${filter.label}, $count' : filter.label,
                child: InkWell(
                  onTap: () => store.setActiveFilter(filter),
                  borderRadius: AppRadii.borderFull,
                  child: AnimatedContainer(
                    duration: AppDurations.stateChange,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: AppRadii.borderFull,
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          filter.label,
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: fg),
                        ),
                        if (count != null) ...[
                          const SizedBox(width: AppSpacing.xs + 1),
                          Text(
                            '$count',
                            style: AppTypography.monoSm(fg),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _SwipeableCard extends StatelessWidget {
  const _SwipeableCard({
    required this.reminder,
    required this.onDelete,
    required this.onSnooze,
    required this.child,
  });

  final Reminder reminder;
  final VoidCallback onDelete;
  final VoidCallback onSnooze;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey('dismiss_${reminder.id}'),
      direction: DismissDirection.horizontal,
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          onSnooze();
          return false;
        }
        return true;
      },
      onDismissed: (_) => onDelete(),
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
}

class _EmptyRemindersCard extends StatelessWidget {
  const _EmptyRemindersCard({
    required this.filter,
    required this.isFreshStart,
    required this.hasFilters,
    required this.onClearFilters,
    required this.onCreate,
  });

  final SmartFilter filter;
  final bool isFreshStart;
  final bool hasFilters;
  final VoidCallback onClearFilters;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final showFresh = isFreshStart && !hasFilters;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: AppRadii.borderXl,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: showFresh
                  ? scheme.primary.withValues(alpha: 0.1)
                  : scheme.surfaceContainerHighest,
              shape: BoxShape.circle,
              border: Border.all(
                color: scheme.outlineVariant,
              ),
            ),
            child: Icon(
              hasFilters
                  ? Icons.filter_list_off_rounded
                  : (showFresh
                      ? Icons.add_task_rounded
                      : Icons.check_circle_outline_rounded),
              size: 26,
              color: showFresh ? scheme.onSurface : scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            hasFilters
                ? 'No matching reminders'
                : (showFresh
                    ? 'Ready for a fresh start'
                    : 'No ${filter.label.toLowerCase()} reminders'),
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            hasFilters
                ? 'Try adjusting your search or clearing active filters.'
                : (showFresh
                    ? 'Add your first reminder to organize tasks, priorities, alarms, and categories.'
                    : 'Create a reminder to keep your day on track.'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (hasFilters)
            OutlinedButton(
              onPressed: onClearFilters,
              style: OutlinedButton.styleFrom(
                shape: const StadiumBorder(),
                side: BorderSide(color: scheme.outlineVariant),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.s12,
                ),
              ),
              child: const Text('Clear filters'),
            )
          else
            FilledButton.icon(
              onPressed: onCreate,
              style: FilledButton.styleFrom(
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.s12,
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(
                showFresh ? 'Create your first reminder' : 'New Reminder',
              ),
            ),
        ],
      ),
    );
  }
}
