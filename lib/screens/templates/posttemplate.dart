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

class PostTemplate extends StatefulWidget {
  String? uid, image, postId;
  bool? type;
  PostTemplate({
    super.key,
    required this.uid,
    required this.image,
    required this.postId,
    required this.type,
  });

  @override
  State<PostTemplate> createState() => _PostTemplateState();
}

class _PostTemplateState extends State<PostTemplate> {
  bool? isLiked;

  @override
  void initState() {
    super.initState();
    _initLikeStatus();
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

    if (isLiked == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: StreamBuilder<DocumentSnapshot>(
          stream:
              FirebaseFirestore.instance
                  .collection('users')
                  .doc(widget.uid)
                  .collection('posts')
                  .doc(widget.postId)
                  .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            } else if (!snapshot.hasData || !snapshot.data!.exists) {
              return Text(
                'Post not found or deleted',
                style: TextStyle(
                  color: Reused.defaultColor(context),
                  fontSize: 17,
                ),
              );
            }
            final postData = snapshot.data!.data() as Map<String, dynamic>;
            final caption = postData['caption'] ?? '';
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
                                    .doc(widget.uid)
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
                                      user['Username'] + " " ?? '',
                                      style: TextStyle(
                                        color: Reused.defaultColor(context),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 20,
                                      ),
                                    ),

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
                  widget.image!,
                  widget.type!,
                  VideoPlayerController.asset(""),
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

                Container(
                  margin: EdgeInsets.only(left: screen_Width * .07),
                  width: screen_Width,
                  height: screen_Height * .05,
                  child: Text(
                    caption,
                    style: TextStyle(
                      color: Reused.defaultColor(context),
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
