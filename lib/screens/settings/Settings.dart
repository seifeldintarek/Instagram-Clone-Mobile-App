import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/root/themes.dart';
import 'package:instaclone/screens/login/Login.dart';
import 'package:instaclone/screens/notifications/widget.dart';
import 'package:instaclone/screens/start/widget.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
        SettingsTile(context, 'Toggle Theme', () {
          Provider.of<ThemeProvider>(context, listen: false).toggleTheme();
        }, Icons.brightness_6),

        //change language
        SettingsTile(context, 'Change Language', () {
          Provider.of<LocaleProvider>(context, listen: false).toggleLocale();
        }, Icons.language),

        //reset password
        SettingsTile(context, 'Reset Password', () {
          resetPassword();
        }, Icons.lock_reset),

        //help
        SettingsTile(context, 'Help', () {
          showDialog(
            context: context,
            builder:
                (_) => AlertDialog(
                  title: Text('Help'),
                  content: Text('Help yourself'),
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
        SettingsTile(context, 'Sign Out', () async {
          final shouldSignOut = await showDialog<bool>(
            context: context,
            builder:
                (context) => AlertDialog(
                  title: Text('Sign Out'),
                  content: Text('Are you sure you want to sign out?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false), // Cancel
                      child: Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true), // Confirm
                      child: Text('Sign Out'),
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
