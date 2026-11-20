import 'package:auto_size_text/auto_size_text.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/profile/myprofile/widget.dart';
import 'package:instaclone/screens/profile/others/widgets.dart';
import 'package:instaclone/screens/start/widget.dart';
import 'package:instaclone/screens/templates/widget.dart';
import 'package:video_player/video_player.dart';

class ReelTemplate extends StatefulWidget {
  String? uid, postId, video;
  bool? type;
  ReelTemplate({
    super.key,
    required this.uid,
    required this.postId,
    required this.video,
    required this.type,
  });

  @override
  State<ReelTemplate> createState() => _ReelTemplateState();
}

class _ReelTemplateState extends State<ReelTemplate> {
  bool? isLiked;

  late VideoPlayerController controller;
  bool isVideoLoading = true;

  @override
  void initState() {
    super.initState();
    controller = VideoPlayerController.networkUrl(Uri.parse(widget.video!))
      ..initialize().then((_) {
        setState(() {
          isVideoLoading = false;
        });
        controller.play(); // Optional: autoplay
      });

    _initLikeStatus();
  }

  @override
  void dispose() {
    controller.dispose(); // This stops video and releases resources
    super.dispose();
  }

  Future<void> _initLikeStatus() async {
    isLiked = await checkIsLikedInPostDoc(
      postOwnerId: widget.uid!,
      postId: widget.postId!,
    );
    setState(() {}); // To rebuild the widget after isLiked is fetched
  }

  @override
  Widget build(BuildContext context) {
    double screen_Height = MediaQuery.sizeOf(context).height,
        screen_Width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: StreamBuilder<Object>(
          stream:
              FirebaseFirestore.instance
                  .collection('users')
                  .doc(widget.uid)
                  .collection('posts')
                  .doc(widget.postId)
                  .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting ||
                isVideoLoading) {
              return const Center(child: CircularProgressIndicator());
            } else if (!snapshot.hasData) {
              return Text(
                'Post not found or deleted',
                style: TextStyle(
                  color: Reused.defaultColor(context),
                  fontSize: 17,
                ),
              );
            }
            return ListView(
              children: [
                Container(
                  margin: EdgeInsets.only(
                    left: screen_Width * .05,
                    bottom: screen_Height * .005,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Wrap(
                        direction: Axis.horizontal,
                        children: [
                          buildProfilePicture(context, 17, widget.uid!),
                          SizedBox(width: screen_Width * .025),

                          StreamBuilder<DocumentSnapshot>(
                            stream:
                                FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(FirebaseAuth.instance.currentUser!.uid)
                                    .snapshots(),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData) return Text("Loading...");
                              final user =
                                  snapshot.data!.data() as Map<String, dynamic>;
                              return Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: screen_Width * 0.02,
                                ),
                                child: Row(
                                  children: [
                                    AutoSizeText(
                                      user['Username'] ?? '',
                                      style: TextStyle(
                                        color: Reused.defaultColor(context),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 20,
                                      ),
                                    ),

                                    Text(" "),

                                    Visibility(
                                      visible: user['isVerified'],
                                      child: Icon(
                                        Icons.verified,
                                        color: Colors.blue,
                                        size: 18,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),

                      getuid()! == widget.uid
                          ? PopMenu_deletepost(
                            widget.uid!,
                            widget.postId!,
                            onDeleted: () => Navigator.pop(context),
                          )
                          : PopMenu_othes(widget.uid!),
                    ],
                  ),
                ),

                PostImage(
                  screen_Width,
                  screen_Height,
                  widget.video!,
                  widget.type!,
                  controller,
                ),

                Interactions(
                  context,
                  screen_Width,
                  screen_Height,
                  widget.postId!,
                  widget.uid!,
                  () async {
                    await toggleLike(postId: widget.postId!, uid: widget.uid!);
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
