import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

void ErrorFetchingLink(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Error opening link'), backgroundColor: Colors.red),
  );
}

Widget StoryIcon({
  required imageUrl,
  bool isSeen = false,
  required double radius,
}) {
  return Container(
    padding: EdgeInsets.all(2),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient:
          isSeen
              ? null
              : LinearGradient(
                colors: [
                  Colors.purple,
                  Colors.orange,
                  Colors.red,
                  Colors.yellow,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
    ),
    child: Container(
      decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white),
      child: CircleAvatar(
        radius: radius,
        backgroundImage: NetworkImage(imageUrl),
      ),
    ),
  );
}

Widget buildProfilePicture(BuildContext context, double radius, String uid) {
  return StreamBuilder<DocumentSnapshot>(
    stream:
        FirebaseFirestore.instance
            .collection('users')
            .doc(uid == '' ? FirebaseAuth.instance.currentUser!.uid : uid)
            .snapshots(),
    builder: (context, snapshot) {
      if (!snapshot.hasData || !snapshot.data!.exists) {
        return StoryIcon(imageUrl: Reused.defaultImage, radius: radius);
      }

      final userData = snapshot.data!.data() as Map<String, dynamic>;
      final imageUrl =
          '${userData['ProfilePicture']}?t=${DateTime.now().millisecondsSinceEpoch}';

      // Use default if URL is null or empty
      if (imageUrl.trim().isEmpty) {
        return StoryIcon(imageUrl: Reused.defaultImage, radius: radius);
      }

      return StoryIcon(imageUrl: imageUrl, radius: radius);
    },
  );
}

Widget buildStat(BuildContext context, String label, String uid) {
  return StreamBuilder<int>(
    stream: _statCountStream(uid, label),
    builder: (context, snapshot) {
      int value = snapshot.data ?? 0;

      return Column(
        children: [
          Text(
            value >= 1000000000
                ? "${(value / 1000000000).toStringAsFixed(1).replaceAll(".0", "")}B"
                : value >= 1000000
                ? "${(value / 1000000).toStringAsFixed(1).replaceAll(".0", "")}M"
                : value >= 1000
                ? "${(value / 1000).toStringAsFixed(1).replaceAll(".0", "")}k"
                : value.toString(),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          Text(
            label,
            style: TextStyle(color: Reused.defaultColor(context), fontSize: 13),
          ),
        ],
      );
    },
  );
}

Stream<int> _statCountStream(String uid, String label) async* {
  final userDoc =
      await FirebaseFirestore.instance.collection('users').doc(uid).get();
  final username = userDoc.data()?['Username'];

  if (label == "Followers" && username?.toLowerCase() == "coni" ||
      username?.toLowerCase() == "safsaf") {
    yield 2000000000;
    return;
  } else if (label == "Followers" && username?.toLowerCase() == "nwawy") {
    yield 700000000;
    return;
  }

  final subCollection =
      label.toLowerCase(); // "posts", "followers", "following"

  yield* FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection(subCollection)
      .snapshots()
      .map((snapshot) => snapshot.docs.length);
}

Future<File?> getCachedImage(String imageUrl) async {
  try {
    final cacheManager = DefaultCacheManager();
    final fileInfo = await cacheManager.getFileFromCache(imageUrl);

    if (fileInfo != null && await fileInfo.file.exists()) {
      return fileInfo.file; // ✅ Cached image file
    } else {
      // If not cached, download and cache it
      final file = await cacheManager.getSingleFile(imageUrl);
      return file;
    }
  } catch (e) {
    print("Error retrieving cached image: $e");
    return null;
  }
}
