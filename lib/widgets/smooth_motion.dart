import 'package:flutter/material.dart';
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

/// Applies a smooth vertical transparency mask at the top (and optionally
/// bottom) of a scrollable region so scrolled components fade out smoothly
/// instead of being clipped by a hard edge.
class ScrollFadeEdge extends StatelessWidget {
  const ScrollFadeEdge({
    super.key,
    required this.child,
    this.topFadeStrength = 1.0,
    this.topFadeFraction = 0.09,
    this.bottomFadeFraction = 0.05,
    this.bottomFadeStrength = 0.0,
  });

  final Widget child;
  final double topFadeStrength;
  final double topFadeFraction;
  final double bottomFadeFraction;
  final double bottomFadeStrength;

  @override
  Widget build(BuildContext context) {
    final topAlpha = (1.0 - topFadeStrength.clamp(0.0, 1.0));
    final bottomAlpha = (1.0 - bottomFadeStrength.clamp(0.0, 1.0));
    if (topAlpha >= 0.999 && bottomAlpha >= 0.999) {
      return child;
    }

    final topStop = topFadeFraction.clamp(0.01, 0.35);
    final bottomStop = (1.0 - bottomFadeFraction).clamp(0.65, 0.99);

    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (Rect bounds) {
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: topAlpha),
            Colors.white,
            Colors.white,
            Colors.white.withValues(alpha: bottomAlpha),
          ],
          stops: [0.0, topStop, bottomStop, 1.0],
        ).createShader(bounds);
      },
      child: child,
    );
  }
}

/// Smoothly makes a screen header transparent and hides it upward as the user
/// scrolls down, unless [pinned] is true (e.g. search or filter is expanded).
class ScrollFadeHeader extends StatelessWidget {
  const ScrollFadeHeader({
    super.key,
    required this.scrollOffset,
    required this.child,
    this.fadeDistance = 88.0,
    this.pinned = false,
  });

  final double scrollOffset;
  final Widget child;
  final double fadeDistance;
  final bool pinned;

  @override
  Widget build(BuildContext context) {
    final progress = pinned
        ? 0.0
        : (scrollOffset / fadeDistance).clamp(0.0, 1.0);
    final eased = Curves.easeOutCubic.transform(progress);
    final opacity = (1.0 - eased).clamp(0.0, 1.0);
    final offsetY = -20.0 * eased;

    return IgnorePointer(
      ignoring: opacity < 0.08,
      child: Opacity(
        opacity: opacity,
        child: Transform.translate(
          offset: Offset(0, offsetY),
          child: child,
        ),
      ),
    );
  }
}

