import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../theme/app_theme.dart';

/// Subtle tactile scale + hover feedback wrapper used across interactive cards,
/// pills, and buttons for a responsive, smooth feel on touch and desktop web.
class SmoothPressScale extends StatefulWidget {
  const SmoothPressScale({
    super.key,
    required this.child,
    this.scale = 0.982,
    this.hoverScale = 1.008,
    this.duration = const Duration(milliseconds: 140),
  });

  final Widget child;
  final double scale;
  final double hoverScale;
  final Duration duration;

  @override
  State<SmoothPressScale> createState() => _SmoothPressScaleState();
}

class _SmoothPressScaleState extends State<SmoothPressScale> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final targetScale = _pressed
        ? widget.scale
        : (_hovered ? widget.hoverScale : 1.0);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Listener(
        onPointerDown: (_) => setState(() => _pressed = true),
        onPointerUp: (_) => setState(() => _pressed = false),
        onPointerCancel: (_) => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: targetScale,
          duration: widget.duration,
          curve: AppCurves.snappy,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Smooth animated entrance wrapper for list cards and sections.
class SmoothFadeSlideIn extends StatelessWidget {
  const SmoothFadeSlideIn({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.offsetY = 10,
    this.duration = const Duration(milliseconds: 280),
  });

  final Widget child;
  final int delayMs;
  final double offsetY;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: duration.inMilliseconds + delayMs),
      curve: AppCurves.emphasized,
      builder: (context, value, child) {
        final totalMs = duration.inMilliseconds + delayMs;
        final start = delayMs / totalMs;
        final t = totalMs == 0
            ? 1.0
            : ((value - start) / (1.0 - start)).clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1.0 - t) * offsetY),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Smooth rolling counter display for hero numeric KPIs.
class SmoothCounterText extends StatelessWidget {
  const SmoothCounterText({
    super.key,
    required this.value,
    required this.style,
    this.padLeftWidth = 2,
  });

  final int value;
  final TextStyle style;
  final int padLeftWidth;

  @override
  Widget build(BuildContext context) {
    final text = value.toString().padLeft(padLeftWidth, '0');
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: AppCurves.emphasized,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, anim) {
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.25),
              end: Offset.zero,
            ).animate(anim),
            child: child,
          ),
        );
      },
      child: Text(
        text,
        key: ValueKey<String>(text),
        style: style,
      ),
    );
  }
}

/// GPU-friendly vertical scroll fade-out using a lightweight top gradient scrim
/// instead of an expensive full-screen `ShaderMask`/`saveLayer` pass.
///
/// Updates ONLY the tiny fade overlay via [scrollOffset], never triggering
/// parent `setState()` rebuilds while scrolling.
class ScrollFadeViewport extends StatefulWidget {
  const ScrollFadeViewport({
    super.key,
    required this.child,
    this.fadeColor,
    this.topFadeHeight = 64.0,
    this.externalOffset,
  });

  final Widget child;
  final Color? fadeColor;
  final double topFadeHeight;
  final ValueNotifier<double>? externalOffset;

  @override
  State<ScrollFadeViewport> createState() => _ScrollFadeViewportState();
}

class _ScrollFadeViewportState extends State<ScrollFadeViewport> {
  ValueNotifier<double>? _ownedOffset;

  ValueNotifier<double> get _offset =>
      widget.externalOffset ?? (_ownedOffset ??= ValueNotifier<double>(0.0));

  @override
  void dispose() {
    _ownedOffset?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = widget.fadeColor ?? Theme.of(context).colorScheme.surface;
    final offsetNotifier = _offset;

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.depth == 0 &&
            notification.metrics.axis == Axis.vertical) {
          final next = notification.metrics.pixels.clamp(0.0, 240.0);
          if (next != offsetNotifier.value) {
            final phase = SchedulerBinding.instance.schedulerPhase;
            if (phase == SchedulerPhase.persistentCallbacks) {
              SchedulerBinding.instance.addPostFrameCallback((_) {
                if (mounted && next != offsetNotifier.value) {
                  offsetNotifier.value = next;
                }
              });
            } else {
              offsetNotifier.value = next;
            }
          }
        }
        return false;
      },
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          RepaintBoundary(child: widget.child),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: widget.topFadeHeight,
            child: IgnorePointer(
              child: RepaintBoundary(
                child: ValueListenableBuilder<double>(
                  valueListenable: offsetNotifier,
                  builder: (context, pixels, _) {
                    final strength = (pixels / 32.0).clamp(0.0, 1.0);
                    if (strength <= 0.005) {
                      return const SizedBox.shrink();
                    }
                    return Opacity(
                      opacity: strength,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              baseColor,
                              baseColor.withValues(alpha: 0.72),
                              baseColor.withValues(alpha: 0.0),
                            ],
                            stops: const [0.0, 0.42, 1.0],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Smoothly fades a header transparent and glides it upward as the user scrolls
/// down — driven directly by a [ValueNotifier] so scrolling causes zero screen
/// rebuilds.
class ScrollFadeHeader extends StatelessWidget {
  const ScrollFadeHeader({
    super.key,
    required this.scrollOffsetListenable,
    required this.child,
    this.fadeDistance = 88.0,
    this.pinned = false,
  });

  final ValueNotifier<double> scrollOffsetListenable;
  final Widget child;
  final double fadeDistance;
  final bool pinned;

  @override
  Widget build(BuildContext context) {
    if (pinned) return child;
    return RepaintBoundary(
      child: ValueListenableBuilder<double>(
        valueListenable: scrollOffsetListenable,
        builder: (context, pixels, cachedChild) {
          final progress = (pixels / fadeDistance).clamp(0.0, 1.0);
          final eased = Curves.easeOutCubic.transform(progress);
          final opacity = (1.0 - eased).clamp(0.0, 1.0);
          final offsetY = -18.0 * eased;

          return IgnorePointer(
            ignoring: opacity < 0.08,
            child: Opacity(
              opacity: opacity,
              child: Transform.translate(
                offset: Offset(0, offsetY),
                child: cachedChild,
              ),
            ),
          );
        },
        child: child,
      ),
    );
  }
}
