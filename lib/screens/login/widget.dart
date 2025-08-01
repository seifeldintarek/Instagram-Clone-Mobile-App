import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:instaclone/controller/navigationbar.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/editprofile/EditProfile.dart';

import 'package:http/http.dart' as http;
import 'package:instaclone/screens/editprofile/Widget.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

Future<void> login(
  BuildContext context,
  TextEditingController email,
  TextEditingController password,
  void Function() setloadingoff,
) async {
  final emailTxt = email.text.trim();
  final passTxt = password.text.trim();

  try {
    if (emailTxt.isEmpty || passTxt.isEmpty) {
      _show(context, 'E‑mail and password can’t be blank.');
      return;
    }

    final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: emailTxt,
      password: passTxt,
    );

    final snap =
        await FirebaseFirestore.instance
            .collection('users')
            .doc(cred.user!.uid)
            .get();

    if (!snap.exists) {
      _show(context, 'User data not found in Firestore.');
      return;
    }

    final username = snap.data()?['Username'];
    debugPrint('Logged in as $username');

    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => Navbar()),
      );
    }
  } on FirebaseAuthException catch (e) {
    final msg = switch (e.code) {
      'user-not-found' => 'No account exists for that e‑mail.',
      'wrong-password' => 'Incorrect password.',
      'invalid-email' => 'The e‑mail address is not valid.',
      'too-many-requests' => 'Too many attempts. Try again later.',
      _ => 'Authentication error: ${e.code}',
    };

    debugPrint(msg);
    _show(context, msg);
  } on FirebaseException catch (e) {
    debugPrint('Firestore error: ${e.code}');
    _show(context, e.message ?? 'Firestore error.');
    setloadingoff();
  } catch (e) {
    debugPrint('Login failed: $e');
    _show(context, 'Unexpected error. Please try again.');
    setloadingoff();
  }
}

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
    await GoogleSignIn.instance.initialize(); // ← NEW
    //    └─ pass clientId/serverClientId if you use your own IDs

    // 2️⃣  Show the Google account picker
    if (!GoogleSignIn.instance.supportsAuthenticate()) {
      _show(context, 'Google services not supported on this platform');
      return;
    }

    final GoogleSignInAccount googleUser =
        await GoogleSignIn.instance.authenticate(); // ← NEW API
    if (googleUser == null) return; // user cancelled

    // 3️⃣  Tokens → Firebase credential
    final GoogleSignInAuthentication googleAuth = googleUser.authentication;
    final OAuthCredential credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.idToken,
      idToken: googleAuth.idToken,
    );

    // 4️⃣  Firebase sign‑in (creates account if first time)
    final UserCredential userCredential = await FirebaseAuth.instance
        .signInWithCredential(credential);
    final User? user = userCredential.user;
    if (user == null) return;

    // 5️⃣  Create Firestore profile only on first login
    if (userCredential.additionalUserInfo?.isNewUser == true) {
      final usernameFallback = (user.displayName ?? '')
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'\s+'), '_');

      // Save user in Firestore
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'Username': usernameFallback,
        'username_lower': usernameFallback.toLowerCase(),
        'Email': user.email,
        'uid': user.uid,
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
          .doc(user.uid)
          .collection('followers')
          .doc('_placeholder')
          .set({'createdAt': FieldValue.serverTimestamp()});

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('following')
          .doc('_placeholder')
          .set({'createdAt': FieldValue.serverTimestamp()});

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('posts')
          .doc('_placeholder')
          .set({'createdAt': FieldValue.serverTimestamp()});

      final img = await downloadAndCompressImage(user.photoURL!);
      await uploadOrUpdatePhoto(context, img!.path, user.uid);

      // 6️⃣  Navigate to Profile (works for new or returning users)
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => Navbar()),
      );
    } else {
      _show(context, "Welcome back ${user.displayName}");
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => Editprofile()),
      );
    }
  } catch (e, s) {
    _show(context, 'Google authentication failed');
    debugPrint('Error: $e\n$s');
  } finally {
    setloadingoff();
  }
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
