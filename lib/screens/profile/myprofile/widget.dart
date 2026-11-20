import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/l10n/app_localizations.dart';
import 'package:instaclone/screens/posts/widget.dart';
import 'package:instaclone/screens/story/addstory.dart';
import 'package:instaclone/screens/templates/storytemp.dart';

void ErrorFetchingLink(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Error opening link'), backgroundColor: Colors.red),
  );
}

String getFileType(String filePath) {
  final ext = filePath.split('.').last.toLowerCase();

  const imageExtensions = ['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp'];
  const videoExtensions = ['mp4', 'mov', 'avi', 'mkv', 'flv', 'wmv'];

  if (imageExtensions.contains(ext)) {
    return "image";
  } else if (videoExtensions.contains(ext)) {
    return "video";
  } else {
    return "unknown";
  }
}

// Picks an image/video from the gallery and opens the add story screen
Future<void> pickAndAddStory(BuildContext context) async {
  final filePath = await pickMediaFile();
  if (filePath == null || !context.mounted) return;
  Navigator.push(
    context,
    MaterialPageRoute(
      builder:
          (context) => Addstory(post: filePath, type: getFileType(filePath)),
    ),
  );
}

Widget StoryIcon({
  required BuildContext context,
  required imageUrl,
  bool isSeen = false,
  required double radius,
  required String uid,
  bool showRing = true,
  bool showAddBadge = false,
  VoidCallback? onTap,
}) {
  return InkWell(
    onLongPress: () => pickAndAddStory(context),
    onTap:
        onTap ??
        () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => Storytemp(uid: uid)),
          );
        },
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient:
                isSeen || !showRing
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
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            child: CircleAvatar(
              radius: radius,
              backgroundImage: NetworkImage(imageUrl),
            ),
          ),
        ),
        // "+" badge to add a story when there is none
        if (showAddBadge)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.blue,
                border: Border.all(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  width: 2,
                ),
              ),
              child: Icon(Icons.add, size: radius * .5, color: Colors.white),
            ),
          ),
      ],
    ),
  );
}

Widget buildProfilePicture(
  BuildContext context,
  double radius,
  String uid, {
  bool showRing = true,
  bool showAddBadge = false,
  VoidCallback? onTap,
}) {
  return StreamBuilder<DocumentSnapshot>(
    stream:
        FirebaseFirestore.instance
            .collection('users')
            .doc(uid == '' ? FirebaseAuth.instance.currentUser!.uid : uid)
            .snapshots(),
    builder: (context, snapshot) {
      if (!snapshot.hasData || !snapshot.data!.exists) {
        return StoryIcon(
          context: context,
          imageUrl: Reused.defaultImage,
          radius: radius,
          uid: uid,
          showRing: showRing,
          showAddBadge: showAddBadge,
          onTap: onTap,
        );
      }

      final userData = snapshot.data!.data() as Map<String, dynamic>;
      final imageUrl =
          '${userData['ProfilePicture']}?t=${DateTime.now().millisecondsSinceEpoch}';

      // Use default if URL is null or empty
      if (imageUrl.trim().isEmpty) {
        return StoryIcon(
          context: context,
          imageUrl: Reused.defaultImage,
          radius: radius,
          uid: uid,
          showRing: showRing,
          showAddBadge: showAddBadge,
          onTap: onTap,
        );
      }

      return StoryIcon(
        context: context,
        imageUrl: imageUrl,
        radius: radius,
        uid: uid,
        showRing: showRing,
        showAddBadge: showAddBadge,
        onTap: onTap,
      );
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
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          Text(
            statLabel(context, label),
            style: TextStyle(color: Reused.defaultColor(context), fontSize: 13),
          ),
        ],
      );
    },
  );
}

// label stays English as it is used as the Firestore subcollection name,
// only the displayed text is translated
String statLabel(BuildContext context, String label) {
  final l10n = AppLocalizations.of(context)!;
  switch (label) {
    case "Posts":
      return l10n.posts;
    case "Followers":
      return l10n.followers;
    case "Following":
      return l10n.following;
    default:
      return label;
  }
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
    yield 1500000000;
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
