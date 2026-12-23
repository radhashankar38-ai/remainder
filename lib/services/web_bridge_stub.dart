void setWebFavicon(String href) {}

String getWebNotificationPermission() => 'unsupported';

Future<String> requestWebNotificationPermission() async => 'unsupported';

bool showWebNotification({
  required String title,
  required String body,
  required String tag,
  required bool requireInteraction,
}) =>
    false;

void playWebChime() {}

void startWebAlarmLoop() {}

void stopWebAlarmLoop() {}
