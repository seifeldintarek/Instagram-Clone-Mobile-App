import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/root/themes.dart';
import 'package:instaclone/screens/login/Login.dart';
import 'package:instaclone/screens/notifications/widget.dart';
import 'package:instaclone/screens/start/widget.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:instaclone/l10n/app_localizations.dart';

Drawer SettingsDrawer(BuildContext context) {
  return Drawer(
    child: ListView(
      children: [
        DrawerHeader(
          decoration: BoxDecoration(color: Colors.blueAccent),
          child: Text(
            'Settings',
            style: TextStyle(color: Reused.defaultColor(context), fontSize: 24),
          ),
        ),

        //theme
        SettingsTile(context, AppLocalizations.of(context)!.toggleTheme, () {
          Provider.of<ThemeProvider>(context, listen: false).toggleTheme();
        }, Icons.brightness_6),

        //change language
        SettingsTile(context, AppLocalizations.of(context)!.changeLanguage, () {
          Provider.of<LocaleProvider>(context, listen: false).toggleLocale();
        }, Icons.language),

        //reset password
        SettingsTile(context, AppLocalizations.of(context)!.resetPassword, () {
          resetPassword();
        }, Icons.lock_reset),

        //help
        SettingsTile(context, AppLocalizations.of(context)!.help, () {
          showDialog(
            context: context,
            builder:
                (_) => AlertDialog(
                  title: Text(AppLocalizations.of(context)!.help),
                  content: Text(AppLocalizations.of(context)!.helpYourself),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('OK'),
                    ),
                  ],
                ),
          );
        }, Icons.help_outline),

        //sign out
        SettingsTile(context, AppLocalizations.of(context)!.signOut, () async {
          final shouldSignOut = await showDialog<bool>(
            context: context,
            builder:
                (context) => AlertDialog(
                  title: Text(AppLocalizations.of(context)!.signOut),
                  content: Text('Are you sure you want to sign out?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false), // Cancel
                      child: Text(AppLocalizations.of(context)!.cancel),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true), // Confirm
                      child: Text(AppLocalizations.of(context)!.signOut),
                    ),
                  ],
                ),
          );

          if (shouldSignOut == true) {
            try {
              await Future.wait([
                FirebaseAuth.instance.signOut(),
                Supabase.instance.client.auth.signOut(),
              ]);

              await stopListeningForNotifications();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => Login()),
              );
            } catch (e) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text('Sign out failed: $e')));
            }
          }
        }, Icons.logout),
      ],
    ),
  );
}

Widget SettingsTile(
  BuildContext context,
  String text,
  void Function()? ontap,
  IconData icon,
) {
  return ListTile(leading: Icon(icon), title: Text(text), onTap: ontap);
}
