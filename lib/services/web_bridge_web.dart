import 'dart:js_interop';

@JS('remainderBridge.setFavicon')
external void _setFavicon(JSString href);

@JS('remainderBridge.getNotificationPermission')
external JSString _getNotificationPermission();

@JS('remainderBridge.requestNotificationPermission')
external JSPromise<JSString> _requestNotificationPermission();

@JS('remainderBridge.showNotification')
external JSBoolean _showNotification(
  JSString title,
  JSString body,
  JSString tag,
  JSBoolean requireInteraction,
);

@JS('remainderBridge.playChime')
external void _playChime();

@JS('remainderBridge.startAlarmLoop')
external void _startAlarmLoop();

@JS('remainderBridge.stopAlarmLoop')
external void _stopAlarmLoop();

void setWebFavicon(String href) {
  try {
    _setFavicon(href.toJS);
  } catch (_) {}
}

String getWebNotificationPermission() {
  try {
    return _getNotificationPermission().toDart;
  } catch (_) {
    return 'unsupported';
  }
}

Future<String> requestWebNotificationPermission() async {
  try {
    final result = await _requestNotificationPermission().toDart;
    return result.toDart;
  } catch (_) {
    return 'denied';
  }
}

bool showWebNotification({
  required String title,
  required String body,
  required String tag,
  required bool requireInteraction,
}) {
  try {
    return _showNotification(
      title.toJS,
      body.toJS,
      tag.toJS,
      requireInteraction.toJS,
    ).toDart;
  } catch (_) {
    return false;
  }
}

void playWebChime() {
  try {
    _playChime();
  } catch (_) {}
}

void startWebAlarmLoop() {
  try {
    _startAlarmLoop();
  } catch (_) {}
}

void stopWebAlarmLoop() {
  try {
    _stopAlarmLoop();
  } catch (_) {}
}
