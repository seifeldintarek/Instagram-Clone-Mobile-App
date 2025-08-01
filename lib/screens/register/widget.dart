import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/login/Login.dart';

Future<void> register(
  BuildContext context,
  TextEditingController username,
  TextEditingController email,
  TextEditingController password,
  void Function(bool) setLoading,
) async {
  try {
    if (email.text.trim().isEmpty ||
        password.text.trim().isEmpty ||
        username.text.trim().isEmpty) {
      _show(context, 'Field(s) can not be empty.');
      return;
    }

    setLoading(true);

    final normalizedUsername = username.text.trim().toLowerCase();
    final normalizedEmail = email.text.trim().toLowerCase();

    // Check if username is taken
    final userSnap =
        await FirebaseFirestore.instance
            .collection('users')
            .where('Username', isEqualTo: normalizedUsername)
            .limit(1)
            .get();

    if (userSnap.docs.isNotEmpty) {
      _show(context, 'Username already in use. Choose another.');
      return;
    }

    // Optional: Check if email is already used in Firestore
    final emailSnap =
        await FirebaseFirestore.instance
            .collection('users')
            .where('Email', isEqualTo: normalizedEmail)
            .limit(1)
            .get();

    if (emailSnap.docs.isNotEmpty) {
      _show(context, 'Email already in use. Try signing in.');
      return;
    }

    // Create Firebase user
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: normalizedEmail,
      password: password.text.trim(),
    );
    final uid = cred.user!.uid;

    // Save user in Firestore
    // Save user in Firestore
    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'Username': normalizedUsername,
      'username_lower': normalizedUsername.toLowerCase(),
      'Email': normalizedEmail,
      'uid': uid,
      'ProfilePicture': Reused.defaultImage,
      'createdAt': Timestamp.now(),
      'signInMethod': 'email',
      'isVerified': false,
      'Private': false,
      'Phone': 'Phone',
      'Bio': 'Bio',
      'Website': 'Website',
    });

    // Create placeholder subcollections
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('followers')
        .doc('_placeholder')
        .set({'createdAt': FieldValue.serverTimestamp()});

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('following')
        .doc('_placeholder')
        .set({'createdAt': FieldValue.serverTimestamp()});

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('posts')
        .doc('_placeholder')
        .set({'createdAt': FieldValue.serverTimestamp()});

    if (context.mounted) {
      _show(context, 'Registration successful!');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const Login()),
      );
    }
  } on FirebaseAuthException catch (e) {
    if (e.message ==
        '[Password must contain an upper case character, Password must contain a non-alphanumeric character]') {
      _show(
        context,
        'Password must contain an upper case character, Password must contain a special character',
      );
    } else {
      _show(context, _friendlyAuthError(e));
    }
  } on FirebaseException catch (e) {
    _show(context, _friendlyFirestoreError(e));
  } catch (e) {
    _show(context, 'Unexpected error. Try again.');
    debugPrint('Registration error: $e');
  } finally {
    setLoading(false);
  }
}

/// Maps FirebaseAuth error codes to user‑friendly messages.
String _friendlyAuthError(FirebaseException e) {
  switch (e.code) {
    case 'email-already-in-use':
      return 'That e‑mail is already registered.';
    case 'invalid-email':
      return 'Please enter a valid e‑mail address.';
    case 'operation-not-allowed':
      return 'E‑mail/password accounts are disabled.';
    case 'weak-password':
      return 'Password is too weak. Try at least 6 chars.';
    case 'network-request-failed':
      return 'No internet connection. Check your network.';
    case 'too-many-requests':
      return 'Too many attempts. Try again later.';
    case 'null-user':
      return 'Account was not created. Please try again.';
    case 'internal-error':
      return e.message!;
    default:
      return 'Authentication error (${e.code}).';
  }
}

/// Handles a few Firestore edge cases.
String _friendlyFirestoreError(FirebaseException e) {
  if (e.code == 'permission-denied') {
    return 'You don’t have permission to write user data.';
  }
  if (e.code == 'unavailable') {
    return 'Cloud Firestore is temporarily unavailable.';
  }
  return 'Database error (${e.code}).';
}

/// Convenience helper for showing snack bars.
void _show(BuildContext ctx, String msg) {
  if (!ctx.mounted) return;
  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(msg)));
}
