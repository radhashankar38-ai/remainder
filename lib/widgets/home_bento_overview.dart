import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/reminder.dart';
import '../state/reminder_store.dart';
import '../theme/app_theme.dart';
import 'smooth_motion.dart';

/// Asymmetric 2/3 + 1/3 Hero Bento overview matching `reminders_split_bento_grid`.
class HomeBentoOverview extends StatelessWidget {
  const HomeBentoOverview({
    super.key,
    required this.store,
    required this.onSelectFilter,
  });

  final ReminderStore store;
  final ValueChanged<SmartFilter> onSelectFilter;

  String _buildFocusSubtitle(BuildContext context) {
    if (store.reminders.isEmpty) {
      return 'Tap + to add your first task';
    }

    final urgentCount = store.urgentTodayOrOverdueCount;
    final nextDue = store.nextDueToday;
    final parts = <String>[];

    if (urgentCount > 0) {
      parts.add(
        urgentCount == 1 ? '1 urgent alarm' : '$urgentCount urgent alarms',
      );
    }

    if (nextDue != null) {
      final use24 = store.settings.use24HourFormat;
      final fmt = use24 ? DateFormat('HH:mm') : DateFormat('h:mm a');
      parts.add('Next at ${fmt.format(nextDue.effectiveDueDate)}');
    } else if (store.todayCount == 0) {
      return store.overdueCount > 0
          ? '${store.overdueCount} overdue awaiting action'
          : 'Nothing else due today';
    }

    return parts.isEmpty ? 'Stay focused today' : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final semantics = context.semanticColors;
    final theme = Theme.of(context);
    final isFreshStart = store.reminders.isEmpty;

    final todayActive = store.todayCount;
    final todayTotal = store.todayTotalCount;
    final todayDone = store.todayCompletedCount;
    final overdueCount = store.overdueCount;
    final upcomingCount = store.upcomingCount;

    final displayProgress = todayTotal == 0
        ? 0.0
        : (todayDone / todayTotal).clamp(0.0, 1.0);

    final activeFilter = store.activeFilter;
    final hasOverdue = overdueCount > 0;
    final overdueAccent = hasOverdue
        ? AppColors.lightError
        : semantics.onHeroMuted;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left 2/3 Hero Card: Today's Focus
          Expanded(
            flex: 2,
            child: _BentoPressCard(
              onTap: () => onSelectFilter(SmartFilter.today),
              backgroundColor: semantics.heroCard,
              borderRadius: AppRadii.borderXl,
              isSelected: activeFilter == SmartFilter.today,
              selectedBorderColor: semantics.onHeroCard.withValues(alpha: 0.35),
              padding: const EdgeInsets.all(AppSpacing.s20),
              minHeight: 216,
              semanticLabel:
                  "Today's focus, $todayActive remaining, $todayDone of $todayTotal done",
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          "TODAY'S FOCUS",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: semantics.onHeroMuted,
                            letterSpacing: 1.2,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        '$todayDone / $todayTotal Done',
                        style: AppTypography.monoSm(semantics.onHeroMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SmoothCounterText(
                        value: todayActive,
                        style: AppTypography.heroNumber(semantics.onHeroCard),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        isFreshStart
                            ? 'Fresh start'
                            : (todayActive == 0
                                ? 'All caught up'
                                : 'Stay on track'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: semantics.onHeroCard,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        _buildFocusSubtitle(context),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: semantics.onHeroMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // Minimal E-Ink Progress Bar
                  Container(
                    width: double.infinity,
                    height: 8,
                    decoration: BoxDecoration(
                      color: semantics.heroProgressTrack,
                      borderRadius: AppRadii.borderFull,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: AnimatedFractionallySizedBox(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        widthFactor: displayProgress,
                        child: Container(
                          height: 8,
                          decoration: BoxDecoration(
                            color: semantics.heroProgressFill,
                            borderRadius: AppRadii.borderFull,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          // Right 1/3 Stacked Secondary Tiles
          Expanded(
            flex: 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _BentoPressCard(
                    onTap: () => onSelectFilter(SmartFilter.overdue),
                    backgroundColor: semantics.heroCard,
                    borderRadius: AppRadii.borderLg,
                    isSelected: activeFilter == SmartFilter.overdue,
                    selectedBorderColor: hasOverdue
                        ? AppColors.lightError
                        : semantics.onHeroCard.withValues(alpha: 0.35),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    semanticLabel: 'Overdue, $overdueCount reminders',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'OVERDUE',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: overdueAccent,
                            letterSpacing: 1.0,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: SmoothCounterText(
                            value: overdueCount,
                            style: AppTypography.displayLgMobile(
                              hasOverdue
                                  ? AppColors.lightError
                                  : semantics.onHeroCard,
                            ).copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s12),
                Expanded(
                  child: _BentoPressCard(
                    onTap: () => onSelectFilter(SmartFilter.upcoming),
                    backgroundColor: semantics.heroCard,
                    borderRadius: AppRadii.borderLg,
                    isSelected: activeFilter == SmartFilter.upcoming,
                    selectedBorderColor:
                        semantics.onHeroCard.withValues(alpha: 0.35),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    semanticLabel: 'Upcoming, $upcomingCount reminders',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'UPCOMING',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: semantics.onHeroMuted,
                            letterSpacing: 1.0,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: SmoothCounterText(
                            value: upcomingCount,
                            style: AppTypography.displayLgMobile(
                              semantics.onHeroCard,
                            ).copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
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
        ],
      ),
    );
  }
}

class _BentoPressCard extends StatelessWidget {
  const _BentoPressCard({
    required this.onTap,
    required this.backgroundColor,
    required this.borderRadius,
    required this.padding,
    required this.child,
    required this.semanticLabel,
    this.isSelected = false,
    this.selectedBorderColor,
    this.minHeight = 0,
  });

  final VoidCallback onTap;
  final Color backgroundColor;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final Widget child;
  final String semanticLabel;
  final bool isSelected;
  final Color? selectedBorderColor;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return SmoothPressScale(
      scale: 0.975,
      hoverScale: 1.012,
      child: Semantics(
        button: true,
        selected: isSelected,
        label: semanticLabel,
        child: Material(
          color: backgroundColor,
          borderRadius: borderRadius,
          child: InkWell(
            onTap: onTap,
            borderRadius: borderRadius,
            child: AnimatedContainer(
              duration: AppDurations.stateChange,
              curve: AppCurves.emphasized,
              constraints: BoxConstraints(minHeight: minHeight),
              padding: padding,
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                border: Border.all(
                  color: isSelected
                      ? (selectedBorderColor ?? Colors.transparent)
                      : Colors.transparent,
                  width: isSelected ? 2 : 0,
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
