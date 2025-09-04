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
      setLoading(false);
      return;
    }

    if (password.text.trim().length < 6) {
      _show(context, "Password must be at least 6 characters");
      setLoading(false);
      return;
    }

    setLoading(true);

    final normalizedUsername = username.text.trim();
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
      setLoading(false);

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
      'name_lower': normalizedUsername.toLowerCase(),
      'Name': normalizedUsername,
      'name_lowercase': normalizedUsername.toLowerCase(),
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
        'Password must contain an upper case character, a number and a special character',
      );
      setLoading(false);
    } else {
      _show(context, _friendlyAuthError(e));
      setLoading(false);
    }
  } on FirebaseException catch (e) {
    _show(context, _friendlyFirestoreError(e));
  } catch (e) {
    _show(context, 'Unexpected error. Try again.');
    debugPrint('Registration error: $e');
    setLoading(false);
  } finally {
    setLoading(false);
  }
}

/// Maps FirebaseAuth error codes to user‑friendly messages.
String _friendlyAuthError(FirebaseAuthException e) {
  switch (e.code) {
    // Common registration/login errors
    case 'email-already-in-use':
      return 'This email is already registered. Please use another email or log in.';
    case 'invalid-email':
      return 'Please enter a valid email address.';
    case 'operation-not-allowed':
      return 'Email/password accounts are not enabled. Contact support.';
    case 'weak-password':
      return 'Password is too weak. Use at least 6 characters with a mix of letters, numbers and symbols.';

    // Login errors
    case 'user-disabled':
      return 'This account has been disabled. Contact support for help.';
    case 'user-not-found':
      return 'No account found with this email. Please register first.';
    case 'wrong-password':
      return 'Incorrect password. Please try again or reset your password.';

    // Password reset errors
    case 'expired-action-code':
      return 'The password reset link has expired. Please request a new one.';
    case 'invalid-action-code':
      return 'The password reset link is invalid. Please request a new one.';

    // Network/request errors
    case 'network-request-failed':
      return 'Network error. Please check your internet connection.';
    case 'too-many-requests':
      return 'Too many attempts. Please wait a while before trying again.';
    case 'requires-recent-login':
      return 'This operation requires recent authentication. Please log in again.';

    // Account linking errors
    case 'provider-already-linked':
      return 'This account is already linked with another provider.';
    case 'credential-already-in-use':
      return 'This credential is already associated with another user account.';

    // Token/verification errors
    case 'invalid-verification-code':
      return 'The verification code is invalid. Please try again.';
    case 'invalid-verification-id':
      return 'The verification ID is invalid. Please request a new code.';

    // Other common errors
    case 'account-exists-with-different-credential':
      return 'An account already exists with the same email but different sign-in method.';
    case 'invalid-credential':
      return 'The provided credential is malformed or has expired.';
    case 'invalid-phone-number':
      return 'The provided phone number is invalid.';
    case 'quota-exceeded':
      return 'The project quota for this operation has been exceeded.';
    case 'session-cookie-expired':
      return 'Your session has expired. Please log in again.';
    case 'missing-phone-number':
      return 'Please provide a phone number.';
    case 'missing-verification-code':
      return 'Please provide the verification code.';
    case 'missing-verification-id':
      return 'Unable to verify your request. Please try again.';
    case 'missing-email':
      return 'Please provide an email address.';

    // Custom/fallback cases
    case 'null-user':
      return 'Account creation failed. Please try again.';
    case 'internal-error':
      return e.message ?? 'An internal error occurred. Please try again later.';

    // Firebase Auth error codes (as of latest version)
    case 'app-not-authorized':
      return 'This app is not authorized to use Firebase Authentication.';
    case 'app-not-installed':
      return 'The required app is not installed on your device.';
    case 'captcha-check-failed':
      return 'The reCAPTCHA verification failed. Please try again.';
    case 'invalid-api-key':
      return 'Application error. Please restart the app.';
    case 'invalid-user-token':
      return 'Your session has expired. Please log in again.';
    case 'keychain-error':
      return 'A keychain error occurred. Please try again.';
    case 'web-storage-unsupported':
      return 'This browser does not support web storage. Try another browser.';
    case 'invalid-custom-token':
      return 'The custom token format is incorrect.';
    case 'custom-token-mismatch':
      return 'The custom token corresponds to a different audience.';
    case 'tenant-id-mismatch':
      return 'The provided tenant ID does not match the Auth instance.';
    case 'unsupported-tenant-operation':
      return 'This operation is not supported in a multi-tenant context.';
    case 'invalid-recipient-email':
      return 'The email could not be sent. Please try again later.';
    case 'invalid-sender':
      return 'The email template is invalid. Contact support.';
    case 'invalid-message-payload':
      return 'The email template is invalid. Contact support.';
    case 'missing-android-pkg-name':
      return 'An Android package name must be provided.';
    case 'missing-continue-uri':
      return 'A continue URL must be provided.';
    case 'missing-ios-bundle-id':
      return 'An iOS Bundle ID must be provided.';
    case 'unauthorized-continue-uri':
      return 'The domain of the continue URL is not whitelisted.';

    default:
      // For any unhandled codes, include the original code in the message
      return 'An unexpected error occurred (${e.code}). Please try again or contact support.';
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
