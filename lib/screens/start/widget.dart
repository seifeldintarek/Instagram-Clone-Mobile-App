import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/controller/navigationbar.dart';
import 'package:instaclone/screens/login/Login.dart';
import 'package:instaclone/screens/notifications/widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<Map<String, dynamic>?> getUserData(String? uid) async {
  final doc =
      await FirebaseFirestore.instance.collection('users').doc(uid).get();

  if (doc.exists) {
    final data = doc.data()!;
    return data;
  }
  return null;
}

String? getuid() {
  final user = FirebaseAuth.instance.currentUser;
  return user?.uid;
}

Future<String?> getUsername(String uid) async {
  final doc =
      await FirebaseFirestore.instance.collection('users').doc(uid).get();
  return doc.data()?['Username'];
}

SupabaseClient getSupabaseClient() {
  final supabase = Supabase.instance.client;
  return supabase;
}

Future<bool> isVerified(String uid) async {
  final doc =
      await FirebaseFirestore.instance.collection('users').doc(uid).get();

  if (doc.exists) {
    final data = doc.data();
    return data?['isVerified'];
  }

  return false;
}

/// Makes sure Supabase has a session (anonymous). Returns true on success.
/// Call this after every Firebase login/register, since signing out in
/// Settings also clears the Supabase session.
Future<bool> ensureSupabaseSession() async {
  final auth = Supabase.instance.client.auth;
  if (auth.currentSession != null) return true;
  try {
    final res = await auth.signInAnonymously();
    print('✅ Supabase anonymous sign-in: ${res.user?.id}');
    return res.session != null;
  } on AuthException catch (e) {
    print('❌ Supabase sign-in failed: ${e.statusCode} ${e.message}');
    return false;
  } catch (e) {
    print('❌ Supabase sign-in failed: $e');
    return false;
  }
}

void startNavigate(BuildContext context) {
  Future.delayed(const Duration(milliseconds: 1000), () async {
    // 🔐 Ensure Supabase has a session
    await ensureSupabaseSession();

    // ✅ Firebase Auth listener
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user == null) {
        print('User is currently signed out! [Firebase]');
        if (context.mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const Login()),
          );
        }
      } else {
        print('User is signed in! [Firebase]');
        if (context.mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => Navbar()),
          );
        }
      }
    });
  });
}

Future<void> resetPassword() async {
  try {
    final String uid = getuid()!;

    DocumentSnapshot userDoc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();

    if (userDoc.exists) {
      String email = userDoc['Email'];

      // Step 4: Send reset password email
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

      print("Password reset email sent to $email");
    } else {
      print("User document not found in Firestore.");
    }
  } catch (e) {
    print("Error while resetting password: $e");
  }
}
