import 'package:auto_size_text/auto_size_text.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/notifications/widget.dart';
import 'package:instaclone/screens/profile/myprofile/widget.dart';
import 'package:instaclone/screens/start/widget.dart';
import 'package:intl/intl.dart';
import 'package:video_player/video_player.dart';
import 'package:instaclone/l10n/app_localizations.dart';
import 'package:async/async.dart'; // For StreamZip

Widget PostImage(
  double screenWidth,
  double screenHeight,
  String postUrl,
  bool isImage,
  VideoPlayerController vidController,
) {
  if (isImage) {
    return Container(
      width: screenWidth,
      height: screenHeight * 0.55,
      child: Image.network(postUrl, fit: BoxFit.cover),
    );
  }

  late final Future<void> _videoInitFuture = vidController.initialize().then((
    _,
  ) {
    vidController.setLooping(true);
    vidController.setVolume(0.25);
    vidController.play();
    vidController.setLooping(true);
    vidController.dispose();
  });
  return FutureBuilder(
    future: _videoInitFuture,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return Container(
          width: screenWidth,
          height: screenHeight * 0.55,
          child: const Center(child: CircularProgressIndicator()),
        );
      }

      return ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: vidController,
        builder: (context, value, child) {
          final duration = value.duration;
          final position = value.position;
          final isReady = duration.inMilliseconds > 0;

          return Container(
            width: screenWidth,
            height: screenHeight * 0.55,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                GestureDetector(
                  onTap: () {
                    if (value.isPlaying) {
                      vidController.pause();
                    } else {
                      vidController.play();
                    }
                  },
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: value.aspectRatio,
                      child: VideoPlayer(vidController),
                    ),
                  ),
                ),
                if (isReady)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 4,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 10,
                        ),
                        activeTrackColor: Reused.defaultColor(context),
                        inactiveTrackColor: Colors.grey[700],
                        thumbColor: Reused.defaultColor(context),
                      ),
                      child: Slider(
                        min: 0,
                        max: duration.inMilliseconds.toDouble(),
                        value:
                            position.inMilliseconds
                                .clamp(0, duration.inMilliseconds)
                                .toDouble(),
                        onChanged: (value) {
                          vidController.seekTo(
                            Duration(milliseconds: value.toInt()),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      );
    },
  );
}

Widget Interactions(
  BuildContext context,
  double screen_Width,
  double screen_Height,
  String postId,
  String uid,
  VoidCallback onLikePressed,
) {
  final likesStream =
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('posts')
          .doc(postId)
          .collection('likes')
          .snapshots();

  final commentsStream =
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .snapshots();

  // Stream for checking if current user liked the post
  final likeDocStream =
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('posts')
          .doc(postId)
          .collection('likes')
          .doc(getuid()!)
          .snapshots();

  return StreamBuilder<DocumentSnapshot>(
    stream: likeDocStream,
    builder: (context, likeDocSnapshot) {
      bool isLiked = likeDocSnapshot.hasData && likeDocSnapshot.data!.exists;

      // Combine likes and comments streams into one
      return StreamBuilder<List<QuerySnapshot>>(
        stream: StreamZip([likesStream, commentsStream]),
        builder: (context, countsSnapshot) {
          int likesCount = 0;
          int commentsCount = 0;

          if (countsSnapshot.hasData) {
            likesCount = countsSnapshot.data![0].size;
            commentsCount = countsSnapshot.data![1].size;
          }

          return Container(
            height: screen_Height * .07,
            margin: EdgeInsets.only(left: screen_Width * .05),
            child: Row(
              children: [
                // Like button with immediate feedback
                StatefulBuilder(
                  builder: (context, setState) {
                    return Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        IconButton(
                          onPressed: () async {
                            String? username = await getUsername(getuid()!);
                            Push_Notification(
                              uid,
                              "like",
                              '$username has liked your post',
                              postId,
                            );
                            // Immediately update the UI
                            setState(() {
                              isLiked = !isLiked;
                              likesCount += isLiked ? 1 : -1;
                            });
                            // Then execute the Firestore update
                            onLikePressed();
                          },
                          icon:
                              isLiked
                                  ? Icon(
                                    Icons.favorite,
                                    color: Colors.red,
                                    size: 30,
                                  )
                                  : Icon(
                                    Icons.favorite_border,
                                    color: Reused.defaultColor(context),
                                    size: 30,
                                  ),
                        ),
                        AutoSizeText(
                          likesCount.toString(),
                          style: TextStyle(
                            color: Reused.defaultColor(context),
                            fontSize: 16,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                SizedBox(width: screen_Width * .06),
                GestureDetector(
                  onTap: () => showCommentsBottomSheet(context, uid, postId),
                  child: Row(
                    children: [
                      ImageIcon(
                        AssetImage("assets/images/instagram-comment-icon.png"),
                        size: 22,
                        color: Reused.defaultColor(context),
                      ),
                      SizedBox(width: screen_Width * .03),
                      AutoSizeText(
                        commentsCount.toString(),
                        style: TextStyle(
                          color: Reused.defaultColor(context),
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: screen_Width * .02),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    IconButton(
                      onPressed: () {}, // Share action
                      icon: Icon(
                        Icons.share,
                        size: 25,
                        color: Reused.defaultColor(context),
                      ),
                    ),
                    AutoSizeText(
                      AppLocalizations.of(context)!.share,
                      style: TextStyle(
                        color: Reused.defaultColor(context),
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

Future<void> toggleLike({required String postId, required String uid}) async {
  final postRef = FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('posts')
      .doc(postId);

  final likeRef = postRef.collection('likes').doc(getuid());

  final likeDoc = await likeRef.get();

  if (likeDoc.exists) {
    // Already liked → remove like
    await likeRef.delete();
  } else {
    final username = await getUsername(getuid()!);
    // Not liked → add like
    await likeRef.set({
      'uid': getuid()!,
      'username': username,
      'postId': postId,
      'timestamp': FieldValue.serverTimestamp(), // optional
    });
  }
}

Future<bool> checkIsLikedInPostDoc({
  required String postOwnerId,
  required String postId,
}) async {
  final likeDoc =
      await FirebaseFirestore.instance
          .collection('users')
          .doc(postOwnerId)
          .collection('posts')
          .doc(postId)
          .collection('likes')
          .doc(getuid())
          .get();

  return likeDoc.exists;
}

Widget buildVideoPlayer(
  VideoPlayerController vidController,
  bool isInitialized,
) {
  if (!isInitialized) {
    return const Center(child: CircularProgressIndicator());
  }
  vidController.dispose();

  return AspectRatio(
    aspectRatio: vidController.value.aspectRatio,
    child: VideoPlayer(vidController),
  );
}

void showCommentsBottomSheet(
  BuildContext context,
  String uid,
  String postId,
) async {
  final TextEditingController _commentController = TextEditingController();
  bool isverified = await isVerified(uid);

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Reused.backgroundColor(context),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (context) {
      bool isSending = false;

      return StatefulBuilder(
        builder: (context, setModalState) {
          return Padding(
            padding: MediaQuery.of(context).viewInsets,
            child: SizedBox(
              height: MediaQuery.of(context).size.height * 0.75,
              child: Column(
                children: [
                  Container(
                    height: 4,
                    width: 50,
                    margin: EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[700],
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream:
                          FirebaseFirestore.instance
                              .collection('users')
                              .doc(uid)
                              .collection('posts')
                              .doc(postId)
                              .collection('comments')
                              .orderBy('timestamp', descending: false)
                              .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return Center(child: CircularProgressIndicator());
                        }

                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                          return Center(
                            child: Text(
                              'No comments yet',
                              style: TextStyle(
                                color: Reused.defaultColor(context),
                              ),
                            ),
                          );
                        }

                        final comments = snapshot.data!.docs;

                        return ListView.builder(
                          padding: EdgeInsets.all(8),
                          itemCount: comments.length,
                          itemBuilder: (context, index) {
                            final data =
                                comments[index].data() as Map<String, dynamic>;
                            final text = data['text'] ?? '';
                            final author = data['author'] ?? 'User';
                            Timestamp time = data['timestamp'] ?? '';
                            String dateOnly = DateFormat(
                              'MMMM d, y',
                            ).format(time.toDate());

                            return ListTile(
                              leading: buildProfilePicture(context, 20, uid),
                              title: Wrap(
                                direction: Axis.horizontal,
                                runAlignment: WrapAlignment.start,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  AutoSizeText(
                                    author + ' ',
                                    style: TextStyle(
                                      color: Reused.defaultColor(context),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),

                                  Visibility(
                                    visible: isverified,
                                    child: Icon(
                                      Icons.verified,
                                      color: Colors.blue,
                                      size: 15,
                                    ),
                                  ),
                                ],
                              ),

                              subtitle: AutoSizeText(
                                text,
                                style: TextStyle(
                                  fontSize: 14,
                                  color:
                                      Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.white70
                                          : Colors.black87,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Text(
                                dateOnly,
                                style: TextStyle(
                                  fontSize: 10,
                                  color:
                                      Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.white70
                                          : Colors.black87,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  Divider(color: Colors.grey.shade700),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _commentController,
                              style: TextStyle(
                                color: Reused.defaultColor(context),
                              ),
                              decoration: InputDecoration(
                                hintText: 'Add a comment...',
                                hintStyle: TextStyle(
                                  color: Reused.defaultColor(context),
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(25),
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ),
                          isSending
                              ? Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12.0,
                                ),
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                              : IconButton(
                                icon: Icon(
                                  Icons.send,
                                  color: Reused.defaultColor(context),
                                ),
                                onPressed: () async {
                                  final text = _commentController.text.trim();
                                  if (isSending || text.isEmpty) return;

                                  setModalState(() => isSending = true);

                                  String? username = await getUsername(
                                    getuid()!,
                                  );
                                  Push_Notification(
                                    uid,
                                    "comment",
                                    "${username} commented on your post",
                                    postId,
                                  );

                                  await FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(uid)
                                      .collection('posts')
                                      .doc(postId)
                                      .collection('comments')
                                      .add({
                                        'text': text,
                                        'authorId': uid,
                                        'author': await getUsername(uid),
                                        'timestamp':
                                            FieldValue.serverTimestamp(),
                                      });

                                  _commentController.clear();
                                  setModalState(() => isSending = false);
                                },
                              ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
