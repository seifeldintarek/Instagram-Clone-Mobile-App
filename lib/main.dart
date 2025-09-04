import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:instaclone/root/app_root.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:instaclone/root/themes.dart';
import 'package:instaclone/screens/KeepAlive.dart';
import 'package:instaclone/screens/start/widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();
  print('Firebase initialized!');

  await Supabase.initialize(
    url: 'https://nyrwhehytvjpdpucfxih.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im55cndoZWh5dHZqcGRwdWNmeGloIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTI0NjUxNTQsImV4cCI6MjA2ODA0MTE1NH0._sG26utDDfQwAfUfggtplHXzxeYL2FAnSaXPhZumTks',
  );
  print('Supabase initialized!');

  const AndroidInitializationSettings androidInit =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initSettings = InitializationSettings(
    android: androidInit,
  );

  await flutterLocalNotificationsPlugin.initialize(
    initSettings,
    onDidReceiveNotificationResponse: (NotificationResponse response) {
      final payload = response.payload;
      if (payload != null) {
        print("🔗 Notification tapped, payload: $payload");
        // TODO: Navigate to PostScreen or NotificationPage using postID
      }
    },
  );

  LifecycleManager().init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LocaleProvider()), // 👈 add this
      ],
      child: MyApp(),
    ),
  );
}
