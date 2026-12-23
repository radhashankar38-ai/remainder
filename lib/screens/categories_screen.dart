import 'package:flutter/material.dart';
import '../models/category.dart';
import '../state/reminder_store.dart';
import '../theme/app_theme.dart';
import '../widgets/categories_bento_card.dart';
import '../widgets/categories_editor_dialog.dart';
import '../widgets/smooth_motion.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({
    super.key,
    required this.store,
    required this.onSelectCategory,
    required this.onCreateReminder,
  });

  final ReminderStore store;
  final ValueChanged<String> onSelectCategory;
  final ValueChanged<String?> onCreateReminder;

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  double _scrollOffset = 0.0;

  ReminderStore get store => widget.store;
  ValueChanged<String> get onSelectCategory => widget.onSelectCategory;
  ValueChanged<String?> get onCreateReminder => widget.onCreateReminder;

  int _completedCountForCategory(String categoryId) => store.reminders
      .where((r) => r.isCompleted && r.categoryId == categoryId)
      .length;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final categories = store.categories;
        final totalActive = store.activeCount;
        final totalLists = categories.length;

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
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '$totalLists ${totalLists == 1 ? 'LIST' : 'LISTS'} · $totalActive ACTIVE',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                          letterSpacing: 1.4,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        'Categories',
                                        style: AppTypography.displayLgMobile(
                                          scheme.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: Material(
                                    color: scheme.surfaceContainer,
                                    shape: CircleBorder(
                                      side: BorderSide(
                                        color: scheme.outlineVariant,
                                      ),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      onTap: () => showCategoryEditorDialog(
                                        context,
                                        store: store,
                                      ),
                                      child: Tooltip(
                                        message: 'Create new category',
                                        child: Icon(
                                          Icons.add,
                                          size: 20,
                                          color: scheme.onSurface,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                  // Breathable Bento Grid matching Stitch reference
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      AppSpacing.sm,
                      AppSpacing.pageMargin,
                      156,
                    ),
                    sliver: SliverList.list(
                      children: [
                        if (categories.isEmpty)
                          _EmptyCategoriesCard(
                            onAdd: () => showCategoryEditorDialog(
                              context,
                              store: store,
                            ),
                          )
                        else
                          ..._buildBentoRows(context, categories),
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

  List<Widget> _buildBentoRows(
    BuildContext context,
    List<CategoryItem> categories,
  ) {
    final widgets = <Widget>[];

    // 1. First card is always the featured wide inverted card (Personal)
    widgets.add(_buildCard(context, categories.first, BentoCardVariant.featured));

    // 2. Remaining cards flow in pairs, with a lone trailing card shown wide.
    final rest = categories.sublist(1);
    for (var i = 0; i < rest.length; i += 2) {
      widgets.add(const SizedBox(height: AppSpacing.md));

      final hasPair = i + 1 < rest.length;
      final remainingAfterThisRow = rest.length - i;

      // Preserve the Stitch mockup's exact 1-2-1 bento rhythm when there are 4 items:
      // Featured (0), Pair (1, 2), Wide (3).
      if (!hasPair) {
        widgets.add(_buildCard(context, rest[i], BentoCardVariant.wide));
      } else if (remainingAfterThisRow == 3 && i == 0) {
        widgets.add(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _buildCard(context, rest[i], BentoCardVariant.half),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child:
                      _buildCard(context, rest[i + 1], BentoCardVariant.half),
                ),
              ],
            ),
          ),
        );
      } else {
        widgets.add(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _buildCard(context, rest[i], BentoCardVariant.half),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child:
                      _buildCard(context, rest[i + 1], BentoCardVariant.half),
                ),
              ],
            ),
          ),
        );
      }
    }

    return widgets;
  }

  Widget _buildCard(
    BuildContext context,
    CategoryItem category,
    BentoCardVariant variant,
  ) {
    return CategoriesBentoCard(
      category: category,
      activeCount: store.activeCountForCategory(category.id),
      completedCount: _completedCountForCategory(category.id),
      dueTodayCount: store.dueTodayCountForCategory(category.id),
      variant: variant,
      onTap: () => onSelectCategory(category.id),
      onEdit: () => showCategoryEditorDialog(
        context,
        store: store,
        existing: category,
      ),
    );
  }
}

class _EmptyCategoriesCard extends StatelessWidget {
  const _EmptyCategoriesCard({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: AppRadii.borderLg,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(Icons.folder_open_outlined, size: 36, color: scheme.onSurfaceVariant),
          const SizedBox(height: AppSpacing.s12),
          Text('No categories yet', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Create a custom list to organize your reminders.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: onAdd,
            style: FilledButton.styleFrom(
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('New Category'),
          ),
        ],
      ),
    );
  }
}
