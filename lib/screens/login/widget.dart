import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:instaclone/controller/navigationbar.dart';
import 'package:instaclone/core/default.dart';
import 'package:http/http.dart' as http;
import 'package:instaclone/screens/editprofile/Widget.dart';
import 'package:instaclone/screens/notifications/widget.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

Future<void> login(
  BuildContext context,
  TextEditingController email,
  TextEditingController password,
  void Function() setLoadingOff,
) async {
  final emailTxt = email.text.trim();
  final passTxt = password.text.trim();

  try {
    // Basic validation
    if (emailTxt.isEmpty || passTxt.isEmpty) {
      _show(context, 'E‑mail and password can\'t be blank.');
      setLoadingOff();
      return;
    }

    if (passTxt.length < 6) {
      _show(context, "Password must be at least 6 characters");
      setLoadingOff();
      return;
    }

    // Firebase Authentication
    final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: emailTxt,
      password: passTxt,
    );

    // Firestore user data check
    final snap =
        await FirebaseFirestore.instance
            .collection('users')
            .doc(cred.user!.uid)
            .get();

    if (!snap.exists) {
      _show(context, 'User data not found. Please contact support.');
      setLoadingOff();
      return;
    }

    // Successful login
    if (context.mounted) {
      try {
        await registerDevice();
        await subscribeToPush();
        await startListeningForNotifications();
      } catch (e) {
        print("Notification setup failed: $e");
        // User can still proceed with login
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => Navbar()),
      );
    }
  } on FirebaseAuthException catch (e) {
    _handleAuthError(context, e);
    setLoadingOff();
  } on FirebaseException catch (e) {
    _handleFirestoreError(context, e);
    setLoadingOff();
  } catch (e) {
    _show(context, 'Unexpected error. Please try again.');
    debugPrint('Login error: $e');
    setLoadingOff();
  }
}

// Comprehensive Firebase Auth error handler
void _handleAuthError(BuildContext context, FirebaseAuthException e) {
  final message = switch (e.code) {
    'invalid-email' => 'The email address is badly formatted.',
    'user-disabled' => 'This account has been disabled. Contact support.',
    'user-not-found' => 'No account found for this email.',
    'wrong-password' => 'Incorrect password. Please try again.',
    'too-many-requests' => 'Too many attempts. Account temporarily locked.',
    'operation-not-allowed' => 'Email/password sign-in is not enabled.',
    'network-request-failed' => 'Network error. Check your connection.',
    'invalid-credential' => 'The credential is malformed or expired.',
    'account-exists-with-different-credential' =>
      'Account exists with different login method.',
    'invalid-verification-code' => 'The verification code is invalid.',
    'invalid-verification-id' => 'The verification ID is invalid.',
    'requires-recent-login' => 'Please log in again to perform this action.',
    'provider-already-linked' =>
      'Account is already linked to another provider.',
    'credential-already-in-use' => 'This credential is already in use.',
    _ => 'Authentication failed. (${e.code})',
  };

  _show(context, message);
  debugPrint('Auth error: ${e.code} - ${e.message}');
}

// Firestore error handler
void _handleFirestoreError(BuildContext context, FirebaseException e) {
  final message = switch (e.code) {
    'permission-denied' => 'You don\'t have permission to access this data.',
    'not-found' => 'Requested document not found.',
    'unavailable' => 'Service is unavailable. Try again later.',
    'aborted' => 'Operation was aborted.',
    'data-loss' => 'Data loss error occurred.',
    'failed-precondition' => 'Operation was rejected by the system.',
    _ => 'Database error occurred. (${e.code})',
  };

  _show(context, message);
  debugPrint('Firestore error: ${e.code} - ${e.message}');
}

// Your existing show method
void _show(BuildContext ctx, String msg) {
  if (!ctx.mounted) return;
  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(msg)));
}

Future<void> signInWithGoogleAndRegister(
  BuildContext context,
  void Function() setloadingoff,
) async {
  try {
    // 1️⃣  Initialise the singleton once (safe to call many times)
    await GoogleSignIn.instance.initialize();
    //    └─ pass clientId/serverClientId if you use your own IDs

    // 2️⃣  Show the Google account picker
    if (!GoogleSignIn.instance.supportsAuthenticate()) {
      _handleGoogleAuthError(
        context,
        FirebaseAuthException(
          code: 'operation-not-allowed',
          message: 'Google services not supported on this platform',
        ),
      );
      setloadingoff();
      return;
    }

    final GoogleSignInAccount? googleUser =
        await GoogleSignIn.instance.authenticate();
    if (googleUser == null) {
      _handleGoogleAuthError(
        context,
        FirebaseAuthException(
          code: 'popup-closed-by-user',
          message: 'Sign-in cancelled by user',
        ),
      );
      setloadingoff();
      return;
    }

    // 3️⃣  Tokens → Firebase credential
    final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;
    final OAuthCredential credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.idToken,
      idToken: googleAuth.idToken,
    );

    // 4️⃣  Firebase sign‑in (creates account if first time)
    final UserCredential userCredential = await FirebaseAuth.instance
        .signInWithCredential(credential);
    final User? user = userCredential.user;
    if (user == null) {
      _handleGoogleAuthError(
        context,
        FirebaseAuthException(
          code: 'null-user',
          message: 'User authentication failed',
        ),
      );
      setloadingoff();
      return;
    }

    // 5️⃣  Create Firestore profile only on first login
    if (userCredential.additionalUserInfo?.isNewUser == true) {
      final usernameFallback = (user.displayName ??
              user.email?.split('@').first ??
              'user_${user.uid.substring(0, 5)}')
          .trim()
          .replaceAll(RegExp(r'\s+'), '_');

      // Batch write for atomic operations
      final batch = FirebaseFirestore.instance.batch();
      final userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid);

      batch.set(userRef, {
        'Name': user.displayName,
        'name_lower': user.displayName?.toLowerCase(),
        'Username': usernameFallback,
        'username_lower': usernameFallback.toLowerCase(),
        'Email': user.email,
        'uid': user.uid,
        'ProfilePicture': user.photoURL ?? Reused.defaultImage,
        'createdAt': Timestamp.now(),
        'signInMethod': 'google',
        'isVerified': false,
        'Private': false,
        'Phone': '',
        'Bio': '',
        'Website': '',
      });

      await batch.commit();

      // Handle profile picture if available
      if (user.photoURL != null) {
        try {
          final img = await downloadAndCompressImage(user.photoURL!);
          await uploadOrUpdatePhoto(context, img!.path, user.uid);
        } catch (e) {
          debugPrint('Profile picture error: $e');
        }
      }

      try {
        await registerDevice();
        await subscribeToPush();
        await startListeningForNotifications();
      } catch (e) {
        print("Notification setup failed: $e");
        // User can still proceed with login
      }

      // 6️⃣  Navigate to Profile
      if (context.mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => Navbar()),
        );
      }
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Welcome back ${user.displayName ?? 'User'}")),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => Navbar()),
        );
      }
    }
  } on FirebaseAuthException catch (e) {
    _handleGoogleAuthError(context, e);
    setloadingoff();
  } on PlatformException catch (e) {
    _handleGoogleAuthError(
      context,
      FirebaseAuthException(
        code: 'platform-exception',
        message: e.message ?? 'Google Sign-In failed',
      ),
    );
    setloadingoff();
  } on TimeoutException {
    _handleGoogleAuthError(
      context,
      FirebaseAuthException(code: 'timeout', message: 'Connection timed out'),
    );
    setloadingoff();
  } catch (e, s) {
    _handleGoogleAuthError(
      context,
      FirebaseAuthException(
        code: 'unknown-error',
        message: 'Authentication failed',
      ),
    );
    debugPrint('Error: $e\nStack trace: $s');
    setloadingoff();
  } finally {
    setloadingoff();
  }
}

void _handleGoogleAuthError(BuildContext context, FirebaseAuthException e) {
  final message = switch (e.code) {
    'account-exists-with-different-credential' =>
      'An account already exists with the same email but different sign-in method.',
    'invalid-credential' => 'The authentication credential is invalid.',
    'operation-not-allowed' => 'Google Sign-In is not enabled.',
    'user-disabled' => 'This account has been disabled.',
    'user-not-found' => 'No account found for this user.',
    'wrong-password' => 'Incorrect credentials.',
    'invalid-verification-code' => 'Invalid verification code.',
    'invalid-verification-id' => 'Invalid verification ID.',
    'quota-exceeded' => 'Quota exceeded. Try again later.',
    'provider-already-linked' =>
      'Account is already linked with another provider.',
    'credential-already-in-use' => 'This credential is already in use.',
    _ => 'Google Sign-In failed. (${e.code})',
  };

  _show(context, message);
  debugPrint('Google Auth Error: ${e.code} - ${e.message}');
}

Future<void> signInWithFacebookAndRegister(
  BuildContext context,
  void Function() setloadingoff,
) async {
  try {
    final result = await FacebookAuth.instance.login();
    print('Facebook login result: ${result.status}');

    if (result.status == LoginStatus.success) {
      final accessToken = result.accessToken!.tokenString;

      final credential = FacebookAuthProvider.credential(accessToken);

      final userCredential = await FirebaseAuth.instance.signInWithCredential(
        credential,
      );
      final user = userCredential.user;

      if (user != null) {
        final docRef = FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid);
        final doc = await docRef.get();

        if (!doc.exists) {
          await docRef.set({
            'Name': user.displayName ?? '',
            'Email': user.email ?? '',
            'Username': user.displayName ?? '',
            'ProfilePicture': user.photoURL ?? Reused.defaultImage,
            'signInMethod': 'google',
            'createdAt': FieldValue.serverTimestamp(),
            'Phone': user.phoneNumber ?? "Phone",
            'isVerified': false,
            'Private': false,
            'Bio': 'Bio',
            'Website': 'Website',
          });

          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid) // UID of the user
              .collection('followers')
              .doc('followerId') // follower UID
              .set({'followedAt': FieldValue.serverTimestamp()});

          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid) // UID of the user
              .collection('following')
              .doc('followingId') // follower UID
              .set({'followedAt': FieldValue.serverTimestamp()});

          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid) // UID of the user
              .collection('posts')
              .doc('postId') // follower UID
              .set({'followedAt': FieldValue.serverTimestamp()});

          final img = await downloadAndCompressImage(user.photoURL!);
          await uploadOrUpdatePhoto(context, img!.path, user.uid);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => Navbar()),
          );
        }
      }
    }
  } on Exception catch (e) {
    // TODO
    _show(context, 'Facebook authentication failed');
    print(e);
  } finally {
    setloadingoff();
  }
}

Future<File?> downloadAndCompressImage(String imageUrl) async {
  try {
    final response = await http.get(Uri.parse(imageUrl));
    final tempDir = await getTemporaryDirectory();

    final filePath = '${tempDir.path}/original.jpg';
    final originalFile = File(filePath);
    await originalFile.writeAsBytes(response.bodyBytes);

    final compressedPath = '${tempDir.path}/compressed.jpg';
    final compressedFile = await FlutterImageCompress.compressAndGetFile(
      originalFile.path,
      compressedPath,
      quality: 70,
    );

    return compressedFile != null
        ? File(compressedFile.path)
        : null; // ✅ This is a File?
  } catch (e) {
    print('❌ Image compression failed: $e');
    return null;
  }
}
