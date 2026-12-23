import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'web_bridge.dart';

/// Represents the automatic dynamic app icon states:
/// - [none]: `??` (none of the tasks are done)
/// - [partial]: `?!` (partial tasks are done)
/// - [done]: `!!` (all tasks are done)
enum DynamicIconState {
  none('none'),
  partial('partial'),
  done('done');

  const DynamicIconState(this.key);
  final String key;

  /// Bundled transparent glyph asset rendered beside the `REMAINDER` wordmark.
  String get assetPath => 'assets/icons/status_$key.png';

  /// Exact pixel-sampled logo color (with contrast-tuned twins for light mode).
  Color accentColor(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return switch (this) {
      DynamicIconState.none =>
        isDark ? const Color(0xFFFA0102) : const Color(0xFFD10002),
      DynamicIconState.partial =>
        isDark ? const Color(0xFFFDF205) : const Color(0xFFB59F00),
      DynamicIconState.done =>
        isDark ? const Color(0xFF01F7E4) : const Color(0xFF009A8E),
    };
  }
}

/// Single source of truth for the dynamic icon state shared across:
/// 1. Android launcher icon (`<activity-alias>`)
/// 2. Web browser tab favicon (`<link id="dynamic-favicon">`)
/// 3. Superscript status glyph on the top-right corner of the `REMAINDER` title
///
/// Automatically updated from task completion progress; never configurable.
class DynamicIconService {
  DynamicIconService._();

  static const MethodChannel _channel =
      MethodChannel('com.pulse.remainder.remainder/dynamic_icon');

  static final ValueNotifier<DynamicIconState> stateNotifier =
      ValueNotifier<DynamicIconState>(DynamicIconState.done);

  static DynamicIconState get currentState => stateNotifier.value;

  static DynamicIconState? _lastApplied;

  /// Resolves the icon state strictly to `none` (`??`), `partial` (`?!`),
  /// or `done` (`!!`).
  ///
  /// Uses the active daily scope (today + overdue). If there are no tasks in
  /// today/overdue scope, evaluates all reminders. If no reminders exist at
  /// all, resolves to [DynamicIconState.done] (`!!`).
  static DynamicIconState resolveState({
    required int scopeCompleted,
    required int scopeTotal,
    required int allCompleted,
    required int allTotal,
  }) {
    final total = scopeTotal > 0 ? scopeTotal : allTotal;
    final completed = scopeTotal > 0 ? scopeCompleted : allCompleted;

    if (total <= 0) {
      return DynamicIconState.done;
    }
    if (completed <= 0) {
      return DynamicIconState.none;
    }
    if (completed >= total) {
      return DynamicIconState.done;
    }
    return DynamicIconState.partial;
  }

  /// Applies the matching icon across native launcher / web favicon / header
  /// wordmark whenever the resolved state changes.
  static Future<void> sync({
    required int scopeCompleted,
    required int scopeTotal,
    required int allCompleted,
    required int allTotal,
  }) async {
    final next = resolveState(
      scopeCompleted: scopeCompleted,
      scopeTotal: scopeTotal,
      allCompleted: allCompleted,
      allTotal: allTotal,
    );

    if (stateNotifier.value != next) {
      stateNotifier.value = next;
    }

    if (_lastApplied == next) return;
    _lastApplied = next;

    if (kIsWeb) {
      setWebFavicon('icons/icon_${next.key}.png');
      return;
    }

    if (defaultTargetPlatform != TargetPlatform.android) return;

    try {
      await _channel.invokeMethod<bool>(
        'setIcon',
        {'icon': next.key},
      );
    } on MissingPluginException {
      // Ignore in test harnesses or unsupported hosts.
    } on PlatformException catch (e) {
      debugPrint('DynamicIconService error: ${e.message}');
    }
  }
}
