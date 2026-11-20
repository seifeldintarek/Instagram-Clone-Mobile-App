import 'dart:math';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/profile/myprofile/widget.dart';
import 'package:instaclone/screens/profile/others/widgets.dart';
import 'package:instaclone/screens/start/widget.dart';
import 'package:instaclone/screens/templates/widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

Widget buildPostCard({
  required BuildContext context,
  required String uid,
  required String postId,
  required Map<String, dynamic> postData,
  required bool isLiked,
  required VoidCallback toggleLike,
  String? caption,
  VoidCallback? onDeleted,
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
                ? PopMenu_deletepost(uid, postId, onDeleted: onDeleted)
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
  // Skip empty UIDs
  final validUids = uids.where((uid) => uid.trim().isNotEmpty).toSet();

  // Fetch every user's posts in parallel instead of one user after another
  final results = await Future.wait(
    validUids.map((uid) async {
      try {
        final postsSnapshot =
            await FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .collection('posts')
                .get();
        return postsSnapshot.docs;
      } catch (e) {
        print('Error fetching posts for user $uid: $e');
        return <QueryDocumentSnapshot>[];
      }
    }),
  );

  // Skip placeholder docs (e.g. the 'postId' doc created on sign up)
  final allPosts =
      results.expand((docs) => docs).where((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        final mediaUrl = data?['mediaUrl'];
        return mediaUrl is String && mediaUrl.isNotEmpty;
      }).toList();

  print('Total posts found: ${allPosts.length}');
  return allPosts;
}

// Fetches the posts of the given users and orders them as a home feed
Future<List<QueryDocumentSnapshot>> loadFeedPosts(List<String> uids) async {
  final posts = await fetchAllPosts(uids);
  return rankFeedPosts(posts);
}

// Orders posts randomly while giving priority to the latest ones,
// and avoids showing posts of the same user back to back.
//
// Each post gets a random key weighted by its age (weighted random shuffle):
// a post loses half of its weight for every [halfLifeHours] it gets older,
// so recent posts are very likely to come first but the order stays mixed.
List<QueryDocumentSnapshot> rankFeedPosts(
  List<QueryDocumentSnapshot> posts, {
  double halfLifeHours = 24,
  Random? random,
}) {
  final rng = random ?? Random();
  final now = DateTime.now();

  final keys = <QueryDocumentSnapshot, double>{};
  for (final doc in posts) {
    final data = doc.data() as Map<String, dynamic>;
    final createdAt = data['createdAt'];
    final ageHours =
        createdAt is Timestamp
            ? max(0, now.difference(createdAt.toDate()).inMinutes / 60)
            : 0; // pending server timestamp => just posted

    double u = rng.nextDouble();
    while (u == 0) {
      u = rng.nextDouble();
    }
    // Lower key = shown earlier (log-space form avoids underflow for old posts)
    keys[doc] = log(-log(u)) + ageHours * ln2 / halfLifeHours;
  }

  final ranked = [...posts]..sort((a, b) => keys[a]!.compareTo(keys[b]!));

  // Spread users out: if the next post has the same owner as the previous
  // one, pull forward the next best ranked post from a different user.
  final feed = <QueryDocumentSnapshot>[];
  String? lastUid;
  while (ranked.isNotEmpty) {
    int index = ranked.indexWhere(
      (doc) => (doc.data() as Map<String, dynamic>)['uid'] != lastUid,
    );
    if (index == -1) index = 0;

    final doc = ranked.removeAt(index);
    lastUid = (doc.data() as Map<String, dynamic>)['uid'];
    feed.add(doc);
  }

  return feed;
}

// Users (out of the given ones) that currently have an active story.
// Stories live in the Supabase 'stories' table, so one realtime query
// covers everyone and the bar updates by itself when a story is added.
Stream<Set<String>> activeStoryUids(List<String> uids) {
  final validUids = uids.where((uid) => uid.trim().isNotEmpty).toList();

  return Supabase.instance.client
      .from('stories')
      .stream(primaryKey: ['storyId'])
      .inFilter('userId', validUids)
      .map((rows) => activeStories(rows).map((row) => row['userId'] as String))
      .map((uids) => uids.toSet())
      .asBroadcastStream();
}

// Story rows that haven't expired yet
List<Map<String, dynamic>> activeStories(List<Map<String, dynamic>> rows) {
  final now = DateTime.now().toUtc();
  return rows.where((row) {
    final expiresAt = DateTime.tryParse(row['expiresAt']?.toString() ?? '');
    return expiresAt != null && expiresAt.isAfter(now);
  }).toList();
}
