import 'package:auto_size_text/auto_size_text.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/profile/myprofile/widget.dart';
import 'package:instaclone/screens/profile/others/widgets.dart';
import 'package:instaclone/screens/start/widget.dart';
import 'package:instaclone/screens/templates/widget.dart';
import 'package:video_player/video_player.dart';

Widget buildPostCard({
  required BuildContext context,
  required String uid,
  required String postId,
  required Map<String, dynamic> postData,
  required bool isLiked,
  required VoidCallback toggleLike,
  String? caption,
}) {
  double screenHeight = MediaQuery.sizeOf(context).height;
  double screenWidth = MediaQuery.sizeOf(context).width;

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Header Row
      Container(
        padding: EdgeInsets.only(
          left: screenWidth * .05,
          bottom: screenHeight * .005,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Wrap(
              direction: Axis.horizontal,
              runAlignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                buildProfilePicture(context, 20, uid),
                SizedBox(width: screenWidth * .02),
                StreamBuilder<DocumentSnapshot>(
                  stream:
                      FirebaseFirestore.instance
                          .collection('users')
                          .doc(uid)
                          .snapshots(),
                  builder: (context, userSnapshot) {
                    if (!userSnapshot.hasData) {
                      return const Text("Loading...");
                    }

                    if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
                      return const SizedBox(
                        height: 0,
                      ); // or a placeholder widget
                    }

                    final rawData = userSnapshot.data!.data();
                    final userData =
                        rawData == null ? {} : rawData as Map<String, dynamic>;
                    return Row(
                      children: [
                        AutoSizeText(
                          (userData['Username'] ?? '') + " ",
                          style: TextStyle(
                            color: Reused.defaultColor(context),
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                        Visibility(
                          visible: userData['isVerified'] ?? false,
                          child: const Icon(
                            Icons.verified,
                            color: Colors.blue,
                            size: 18,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
            getuid()! == uid
                ? PopMenu_deletepost(uid, postId)
                : PopMenu_othes(uid),
          ],
        ),
      ),

      // Post Image / Video
      PostImage(
        screenWidth,
        screenHeight,
        postData['mediaUrl'] ?? '',
        postData['type'] == 'image',
        VideoPlayerController.network(postData['mediaUrl']),
      ),
      // Interaction Buttons
      Interactions(context, screenWidth, screenHeight, postId, uid, toggleLike),

      Container(
        margin: EdgeInsets.only(left: screenWidth * .07),
        width: screenWidth,
        height: screenHeight * .05,
        child: Text(
          caption ?? " ",
          style: TextStyle(color: Reused.defaultColor(context), fontSize: 15),
        ),
      ),
    ],
  );
}

Future<List<QueryDocumentSnapshot>> fetchAllPosts(List<String> uids) async {
  List<QueryDocumentSnapshot> allPosts = [];

  for (String uid in uids) {
    // Skip empty UIDs
    if (uid.isEmpty || uid.trim().isEmpty) {
      print('Skipping empty UID: "$uid"');
      continue;
    }

    try {
      print('Fetching posts for UID: $uid');
      final postsSnapshot =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('posts')
              .get();

      allPosts.addAll(postsSnapshot.docs);
      print('Found ${postsSnapshot.docs.length} posts for UID: $uid');
    } catch (e) {
      print('Error fetching posts for user $uid: $e');
    }
  }

  print('Total posts found: ${allPosts.length}');
  return allPosts;
}

Future<List<String>> filterUidsWithActiveStories(List<String> uids) async {
  final now = Timestamp.now();
  final activeUids = <String>[];

  for (final uid in uids) {
    final query =
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('stories')
            .where('expiresAt', isGreaterThan: now)
            .limit(1)
            .get();

    if (query.docs.isNotEmpty || uid == getuid()!) {
      activeUids.add(uid);
    }
  }

  return activeUids;
}
