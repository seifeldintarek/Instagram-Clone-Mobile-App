import 'package:auto_size_text/auto_size_text.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/chat/chat.dart';
import 'package:instaclone/screens/home/widget.dart';
import 'package:instaclone/screens/posts/AddPost.dart';
import 'package:instaclone/screens/posts/widget.dart';
import 'package:instaclone/screens/profile/myprofile/widget.dart';
import 'package:instaclone/screens/start/Widget.dart';
import 'package:instaclone/screens/templates/widget.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  @override
  void initState() {
    // TODO: implement initState
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    double screen_Height = MediaQuery.sizeOf(context).height,
        screen_Width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      appBar: AppBar(
        title: Container(
          margin: EdgeInsets.only(left: screen_Width * .05),
          child: AutoSizeText(
            "Instagram",
            style: TextStyle(
              fontSize: 23,
              fontFamily: "Billiardo",
              color: Reused.defaultColor(context),
            ),
          ),
        ),
        actions: [
          IconButton(
            onPressed: () async {
              await pickMediaFile().then((filePath) {
                if (filePath != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddPost(filePath: filePath),
                    ),
                  );
                }
              });
            },
            icon: Icon(
              Icons.add_a_photo,
              size: 24,
              color: Reused.defaultColor(context),
            ),
          ),
          SizedBox(width: screen_Width * .015),
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ChatScreen()),
              );
            },
            child: ImageIcon(
              AssetImage("assets/images/chat.png"),
              color: Reused.defaultColor(context),
              size: 23,
            ),
          ),

          SizedBox(width: screen_Width * .05),
        ],
      ),

      body: ListView(
        children: [
          // stories
          Container(
            padding: EdgeInsets.symmetric(horizontal: screen_Width * .04),
            width: screen_Width,
            height: screen_Height * .13,
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance
                      .collection('users')
                      .doc(getuid()!)
                      .collection('following')
                      .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final followingDocs = snapshot.data!.docs;
                final allUids = [
                  getuid()!,
                  ...followingDocs.map((doc) => doc.id),
                ];

                return FutureBuilder<List<String>>(
                  future: filterUidsWithActiveStories(allUids),
                  builder: (context, activeSnapshot) {
                    if (!activeSnapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final activeUids = activeSnapshot.data!;
                    if (activeUids.isEmpty) {
                      return Center(
                        child: Text(
                          "No active stories",
                          style: TextStyle(color: Reused.defaultColor(context)),
                        ),
                      );
                    }

                    return ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(
                        horizontal: screen_Width * .03,
                      ),
                      itemCount: activeUids.length,
                      separatorBuilder:
                          (context, index) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final uid = activeUids[index];

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            buildProfilePicture(context, 35, uid),
                            StreamBuilder<DocumentSnapshot>(
                              stream:
                                  FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(uid)
                                      .snapshots(),
                              builder: (context, userSnapshot) {
                                if (!userSnapshot.hasData ||
                                    !userSnapshot.data!.exists) {
                                  return const SizedBox();
                                }
                                final userData =
                                    userSnapshot.data!.data()
                                        as Map<String, dynamic>;
                                return SizedBox(
                                  width: 50,
                                  child: Text(
                                    userData['Username'] ?? '',
                                    style: TextStyle(
                                      color: Reused.defaultColor(context),
                                      fontSize: 11,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                  ),
                                );
                              },
                            ),
                          ],
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
          SizedBox(height: screen_Height * .02),
          // POSTS
          Container(
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance
                      .collection('users')
                      .doc(getuid()!)
                      .collection('following')
                      .snapshots(),
              builder: (context, followingSnapshot) {
                if (!followingSnapshot.hasData) {
                  return Center(child: CircularProgressIndicator());
                }

                // Filter out empty/null UIDs
                final followingUids =
                    followingSnapshot.data!.docs
                        .map((doc) => doc.id)
                        .where((uid) => uid.isNotEmpty)
                        .toList();

                final currentUid = getuid();
                if (currentUid == null || currentUid.isEmpty) {
                  return Center(
                    child: Text(
                      "User not authenticated",
                      style: TextStyle(
                        fontSize: 16,
                        color: Reused.defaultColor(context),
                      ),
                    ),
                  );
                }

                final allUids = [currentUid, ...followingUids];

                // Use FutureBuilder to fetch all posts at once
                return FutureBuilder<List<QueryDocumentSnapshot>>(
                  future: fetchAllPosts(allUids),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData ||
                        snapshot.connectionState == ConnectionState.waiting) {
                      return Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.data!.isEmpty) {
                      return Center(
                        child: Text(
                          "No posts to show",
                          style: TextStyle(
                            fontSize: 16,
                            color: Reused.defaultColor(context),
                          ),
                        ),
                      );
                    }

                    // Sort all posts by timestamp
                    final allPosts = snapshot.data!;
                    allPosts.sort((a, b) {
                      final aData = a.data() as Map<String, dynamic>;
                      final bData = b.data() as Map<String, dynamic>;
                      final aTime = aData['timestamp'] as Timestamp?;
                      final bTime = bData['timestamp'] as Timestamp?;
                      if (aTime == null || bTime == null) return 0;
                      return bTime.compareTo(aTime); // descending order
                    });

                    return ListView.separated(
                      separatorBuilder:
                          (context, index) =>
                              SizedBox(height: screen_Height * .015),
                      shrinkWrap: true,
                      physics: NeverScrollableScrollPhysics(),
                      itemCount: allPosts.length,
                      itemBuilder: (context, index) {
                        final doc = allPosts[index];
                        final postData = doc.data() as Map<String, dynamic>;
                        final uid = postData['uid'];

                        return buildPostCard(
                          context: context,
                          uid: uid ?? "",
                          postId: doc.id,
                          postData: postData,
                          isLiked: false,
                          toggleLike: () async {
                            await toggleLike(postId: doc.id, uid: uid);
                          },
                          caption: postData['caption'],
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
