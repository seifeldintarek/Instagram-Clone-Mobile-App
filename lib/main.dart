import 'package:flutter/material.dart';
import 'package:instaclone/root/app_root.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:instaclone/root/themes.dart';
import 'package:instaclone/screens/KeepAlive.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
// import 'package:flutter_gen/gen_l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();
  print('Firebase initialized!');

  await Supabase.initialize(
    url: 'https://nyrwhehytvjpdpucfxih.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im55cndoZWh5dHZqcGRwdWNmeGloIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTI0NjUxNTQsImV4cCI6MjA2ODA0MTE1NH0._sG26utDDfQwAfUfggtplHXzxeYL2FAnSaXPhZumTks', // your anon key
  );
  print('Supabase initialized!');

  LifecycleManager().init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
      ],
      child: myApp(),
    ),
  );
}
