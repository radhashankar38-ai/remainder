import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Tactile pill-shaped slide-to-confirm control.
///
/// Requires a real horizontal slide past the threshold (tapping never
/// auto-confirms; it gives a subtle nudge cue indicating to slide right).
class SheetSlideAction extends StatefulWidget {
  const SheetSlideAction({
    super.key,
    required this.label,
    required this.confirmedLabel,
    required this.icon,
    required this.onConfirmed,
    this.confirmedIcon = Icons.check,
    this.enabled = true,
  });

  final String label;
  final String confirmedLabel;
  final IconData icon;
  final IconData confirmedIcon;
  final Future<void> Function() onConfirmed;
  final bool enabled;

  @override
  State<SheetSlideAction> createState() => _SheetSlideActionState();
}

class _SheetSlideActionState extends State<SheetSlideAction>
    with SingleTickerProviderStateMixin {
  static const double _trackHeight = 56;
  static const double _thumbSize = 44;
  static const double _trackPadding = 5;

  double _dragOffset = 0;
  bool _isDragging = false;
  bool _confirmed = false;
  bool _busy = false;
  bool _nudging = false;
  late final AnimationController _cueController;

  @override
  void initState() {
    super.initState();
    _cueController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _cueController.dispose();
    super.dispose();
  }

  void _nudgeHint(double maxSlide) {
    if (_confirmed || _busy || _isDragging || _nudging || !widget.enabled) {
      return;
    }
    if (maxSlide <= 0) return;
    setState(() {
      _nudging = true;
      _dragOffset = 18.0.clamp(0.0, maxSlide * 0.25);
    });
    Future<void>.delayed(const Duration(milliseconds: 180), () {
      if (!mounted || _isDragging || _confirmed) return;
      setState(() {
        _dragOffset = 0;
        _nudging = false;
      });
    });
  }

  Future<void> _triggerConfirm(double maxSlide) async {
    if (_confirmed || _busy || !widget.enabled) return;
    setState(() {
      _busy = true;
      _isDragging = false;
      _confirmed = true;
      _dragOffset = maxSlide;
    });
    await widget.onConfirmed();
    if (!mounted) return;
    // If the sheet is still open (e.g. validation error like empty title),
    // smoothly reset the slider so the user can fix the input and slide again.
    setState(() {
      _busy = false;
    });
    Future<void>.delayed(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      setState(() {
        _confirmed = false;
        _dragOffset = 0;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 320.0;
        final maxSlide = (totalWidth - _thumbSize - _trackPadding * 2)
            .clamp(0.0, double.infinity);

        return Opacity(
          opacity: widget.enabled ? 1.0 : 0.55,
          child: Semantics(
            button: true,
            enabled: widget.enabled,
            label: _confirmed ? widget.confirmedLabel : widget.label,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _nudgeHint(maxSlide),
              onHorizontalDragStart: (_) {
                if (_confirmed || _busy || !widget.enabled) return;
                setState(() {
                  _isDragging = true;
                  _nudging = false;
                });
              },
              onHorizontalDragUpdate: (details) {
                if (_confirmed || _busy || !widget.enabled) return;
                setState(() {
                  _dragOffset =
                      (_dragOffset + details.delta.dx).clamp(0.0, maxSlide);
                });
              },
              onHorizontalDragEnd: (_) {
                if (_confirmed || _busy || !widget.enabled) return;
                if (maxSlide > 0 && _dragOffset >= maxSlide * 0.72) {
                  _triggerConfirm(maxSlide);
                } else {
                  setState(() {
                    _isDragging = false;
                    _dragOffset = 0;
                  });
                }
              },
              onHorizontalDragCancel: () {
                if (!_confirmed) {
                  setState(() {
                    _isDragging = false;
                    _dragOffset = 0;
                  });
                }
              },
              child: Container(
                height: _trackHeight,
                decoration: BoxDecoration(
                  color: colors.surfaceContainer,
                  borderRadius: AppRadii.borderFull,
                  border: Border.all(
                    color: _confirmed ? colors.primary : colors.outlineVariant,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Subtle filled progress pill behind the thumb
                    if (_dragOffset > 2)
                      Positioned(
                        left: _trackPadding,
                        top: _trackPadding,
                        bottom: _trackPadding,
                        width: (_dragOffset + _thumbSize)
                            .clamp(0.0, totalWidth - _trackPadding * 2),
                        child: Container(
                          decoration: BoxDecoration(
                            color: colors.primary.withValues(alpha: 0.14),
                            borderRadius: AppRadii.borderFull,
                          ),
                        ),
                      ),

                    // Centered label
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 58),
                      child: AnimatedSwitcher(
                        duration: AppDurations.stateChange,
                        child: Text(
                          (_confirmed ? widget.confirmedLabel : widget.label)
                              .toUpperCase(),
                          key: ValueKey<bool>(_confirmed),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: AppTypography.monoSm(
                            _confirmed
                                ? colors.onSurface
                                : colors.onSurfaceVariant,
                          ).copyWith(
                            letterSpacing: 0.9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    // Trailing double-arrow cue
                    if (!_confirmed)
                      Positioned(
                        right: 16,
                        child: AnimatedBuilder(
                          animation: _cueController,
                          builder: (context, child) {
                            return Transform.translate(
                              offset: Offset(_cueController.value * 4, 0),
                              child: Opacity(
                                opacity: 0.55 + _cueController.value * 0.45,
                                child: child,
                              ),
                            );
                          },
                          child: Icon(
                            Icons.double_arrow_rounded,
                            size: 18,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),

                    // Sliding circular thumb (zero-lag during drag, smooth snap on release)
                    AnimatedPositioned(
                      duration: _isDragging
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      curve: AppCurves.emphasized,
                      left: _trackPadding + _dragOffset,
                      top: _trackPadding,
                      child: Container(
                        width: _thumbSize,
                        height: _thumbSize,
                        decoration: BoxDecoration(
                          color: colors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _confirmed ? widget.confirmedIcon : widget.icon,
                          size: 20,
                          color: colors.onPrimary,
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
}
