import 'package:flutter/material.dart';
import '../models/category.dart';
import '../theme/app_theme.dart';
import 'smooth_motion.dart';

enum BentoCardVariant { featured, half, wide }

class CategoriesBentoCard extends StatelessWidget {
  const CategoriesBentoCard({
    super.key,
    required this.category,
    required this.activeCount,
    required this.completedCount,
    required this.dueTodayCount,
    required this.variant,
    required this.onTap,
    required this.onEdit,
  });

  final CategoryItem category;
  final int activeCount;
  final int completedCount;
  final int dueTodayCount;
  final BentoCardVariant variant;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  String get _paddedCount => activeCount.toString().padLeft(2, '0');

  int get _totalCount => activeCount + completedCount;

  double get _completionProgress =>
      _totalCount == 0 ? 0.0 : (completedCount / _totalCount).clamp(0.0, 1.0);

  String _subtitleText() {
    if (activeCount == 0 && completedCount == 0) {
      return 'No reminders yet';
    }
    if (activeCount == 0 && completedCount > 0) {
      return 'All done';
    }
    if (dueTodayCount > 0) {
      return '$dueTodayCount due today';
    }
    final custom = category.subtitle.trim();
    if (custom.isNotEmpty && !custom.toLowerCase().contains('due today')) {
      return custom;
    }
    return '$activeCount active';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;

    final isFeatured = variant == BentoCardVariant.featured;
    final cardBg = isFeatured ? semantic.heroCard : scheme.surfaceContainerHigh;
    final fgPrimary = isFeatured ? semantic.onHeroCard : scheme.onSurface;
    final fgMuted =
        isFeatured ? semantic.onHeroMuted : scheme.onSurfaceVariant;
    final iconBg = isFeatured
        ? semantic.onHeroCard
        : scheme.surfaceContainerHighest;
    final iconFg = isFeatured ? semantic.heroCard : scheme.onSurface;
    final trackColor = isFeatured
        ? semantic.heroProgressTrack
        : scheme.outlineVariant.withValues(alpha: 0.45);
    final fillColor = isFeatured ? semantic.heroProgressFill : fgPrimary;

    // Show a subtle swatch dot only when a custom non-default color is picked.
    final bool hasCustomAccent = !category.isSystem &&
        category.colorValue != 0xFFFFFFFF &&
        category.colorValue != 0xFFD4D4D4 &&
        category.colorValue != 0xFFA3A3A3 &&
        category.colorValue != 0xFF737373;

    return SmoothPressScale(
      scale: 0.98,
      hoverScale: 1.01,
      child: Material(
        color: cardBg,
        borderRadius: AppRadii.borderLg,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onEdit,
          borderRadius: AppRadii.borderLg,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s20),
          child: switch (variant) {
            BentoCardVariant.featured => _FeaturedContent(
                category: category,
                paddedCount: _paddedCount,
                subtitle: _subtitleText(),
                dueTodayCount: dueTodayCount,
                completedCount: completedCount,
                totalCount: _totalCount,
                progress: _completionProgress,
                fgPrimary: fgPrimary,
                fgMuted: fgMuted,
                iconBg: iconBg,
                iconFg: iconFg,
                trackColor: trackColor,
                fillColor: fillColor,
                hasCustomAccent: hasCustomAccent,
                onEdit: onEdit,
              ),
            BentoCardVariant.half => _HalfContent(
                category: category,
                paddedCount: _paddedCount,
                subtitle: _subtitleText(),
                completedCount: completedCount,
                totalCount: _totalCount,
                progress: _completionProgress,
                fgPrimary: fgPrimary,
                fgMuted: fgMuted,
                iconBg: iconBg,
                iconFg: iconFg,
                trackColor: trackColor,
                fillColor: fillColor,
                hasCustomAccent: hasCustomAccent,
                onEdit: onEdit,
              ),
            BentoCardVariant.wide => _WideContent(
                category: category,
                paddedCount: _paddedCount,
                subtitle: _subtitleText(),
                completedCount: completedCount,
                totalCount: _totalCount,
                progress: _completionProgress,
                fgPrimary: fgPrimary,
                fgMuted: fgMuted,
                iconBg: iconBg,
                iconFg: iconFg,
                trackColor: trackColor,
                fillColor: fillColor,
                hasCustomAccent: hasCustomAccent,
                onEdit: onEdit,
              ),
          },
        ),
      ),
      ),
    );
  }
}

class _FeaturedContent extends StatelessWidget {
  const _FeaturedContent({
    required this.category,
    required this.paddedCount,
    required this.subtitle,
    required this.dueTodayCount,
    required this.completedCount,
    required this.totalCount,
    required this.progress,
    required this.fgPrimary,
    required this.fgMuted,
    required this.iconBg,
    required this.iconFg,
    required this.trackColor,
    required this.fillColor,
    required this.hasCustomAccent,
    required this.onEdit,
  });

  final CategoryItem category;
  final String paddedCount;
  final String subtitle;
  final int dueTodayCount;
  final int completedCount;
  final int totalCount;
  final double progress;
  final Color fgPrimary;
  final Color fgMuted;
  final Color iconBg;
  final Color iconFg;
  final Color trackColor;
  final Color fillColor;
  final bool hasCustomAccent;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: hasCustomAccent ? category.color : iconBg,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          category.iconData,
                          size: 20,
                          color: hasCustomAccent ? Colors.white : iconFg,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      IconButton(
                        onPressed: onEdit,
                        tooltip: 'Edit ${category.name}',
                        visualDensity: VisualDensity.compact,
                        style: IconButton.styleFrom(
                          foregroundColor: fgMuted,
                          padding: const EdgeInsets.all(6),
                          minimumSize: const Size(28, 28),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    category.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.headlineMedium?.copyWith(color: fgPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(color: fgMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Text(
              paddedCount,
              style: AppTypography.displayLg(fgPrimary).copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s12),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: AppRadii.borderFull,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 360),
                  curve: AppCurves.emphasized,
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 4,
                    backgroundColor: trackColor,
                    valueColor: AlwaysStoppedAnimation<Color>(fillColor),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '$completedCount/$totalCount done',
              style: AppTypography.monoSm(fgMuted),
            ),
          ],
        ),
      ],
    );
  }
}

class _HalfContent extends StatelessWidget {
  const _HalfContent({
    required this.category,
    required this.paddedCount,
    required this.subtitle,
    required this.completedCount,
    required this.totalCount,
    required this.progress,
    required this.fgPrimary,
    required this.fgMuted,
    required this.iconBg,
    required this.iconFg,
    required this.trackColor,
    required this.fillColor,
    required this.hasCustomAccent,
    required this.onEdit,
  });

  final CategoryItem category;
  final String paddedCount;
  final String subtitle;
  final int completedCount;
  final int totalCount;
  final double progress;
  final Color fgPrimary;
  final Color fgMuted;
  final Color iconBg;
  final Color iconFg;
  final Color trackColor;
  final Color fillColor;
  final bool hasCustomAccent;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: hasCustomAccent ? category.color : iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                category.iconData,
                size: 18,
                color: hasCustomAccent ? Colors.white : iconFg,
              ),
            ),
            Text(
              paddedCount,
              style: textTheme.headlineLarge?.copyWith(
                color: fgPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    category.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(color: fgPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.monoSm(fgMuted),
                  ),
                ],
              ),
            ),
            InkWell(
              onTap: onEdit,
              borderRadius: AppRadii.borderFull,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(Icons.more_horiz, size: 16, color: fgMuted),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: AppRadii.borderFull,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: progress),
            duration: const Duration(milliseconds: 360),
            curve: AppCurves.emphasized,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 3,
              backgroundColor: trackColor,
              valueColor: AlwaysStoppedAnimation<Color>(fillColor),
            ),
          ),
        ),
      ],
    );
  }
}

class _WideContent extends StatelessWidget {
  const _WideContent({
    required this.category,
    required this.paddedCount,
    required this.subtitle,
    required this.completedCount,
    required this.totalCount,
    required this.progress,
    required this.fgPrimary,
    required this.fgMuted,
    required this.iconBg,
    required this.iconFg,
    required this.trackColor,
    required this.fillColor,
    required this.hasCustomAccent,
    required this.onEdit,
  });

  final CategoryItem category;
  final String paddedCount;
  final String subtitle;
  final int completedCount;
  final int totalCount;
  final double progress;
  final Color fgPrimary;
  final Color fgMuted;
  final Color iconBg;
  final Color iconFg;
  final Color trackColor;
  final Color fillColor;
  final bool hasCustomAccent;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: hasCustomAccent ? category.color : iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                category.iconData,
                size: 20,
                color: hasCustomAccent ? Colors.white : iconFg,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          category.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              textTheme.titleMedium?.copyWith(color: fgPrimary),
                        ),
                      ),
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: onEdit,
                        borderRadius: AppRadii.borderFull,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.edit_outlined,
                            size: 14,
                            color: fgMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(color: fgMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Text(
              paddedCount,
              style: textTheme.headlineLarge?.copyWith(
                color: fgPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s12),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: AppRadii.borderFull,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 360),
                  curve: AppCurves.emphasized,
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 3,
                    backgroundColor: trackColor,
                    valueColor: AlwaysStoppedAnimation<Color>(fillColor),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '$completedCount/$totalCount',
              style: AppTypography.monoSm(fgMuted),
            ),
          ],
        ),
      ],
    );
  }
}
