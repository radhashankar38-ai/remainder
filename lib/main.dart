import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app.dart';
import 'state/reminder_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final store = ReminderStore();
  await store.initialize();

  runApp(PulseApp(store: store));
}
