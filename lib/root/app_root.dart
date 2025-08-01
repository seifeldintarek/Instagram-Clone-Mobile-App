import 'package:flutter/material.dart';
import 'package:instaclone/root/themes.dart';
import 'package:instaclone/screens/start/Start.dart';
import 'package:provider/provider.dart';
// import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class myApp extends StatelessWidget {
  const myApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final languageProvider = Provider.of<LanguageProvider>(context);

    return MaterialApp(
      // localizationsDelegates: AppLocalizations.localizationsDelegates,
      debugShowCheckedModeBanner: false,

      themeMode: themeProvider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      locale: languageProvider.locale,
      supportedLocales: [Locale('en'), Locale('fr')],

      home: Logo(),
    );
  }
}
