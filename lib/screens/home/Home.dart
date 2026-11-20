import 'package:auto_size_text/auto_size_text.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/chat/chat.dart';
import 'package:instaclone/screens/home/widget.dart';
import 'package:instaclone/screens/posts/AddPost.dart';
import 'package:instaclone/screens/posts/widget.dart';
import 'package:instaclone/screens/profile/myprofile/widget.dart';
import 'package:instaclone/screens/start/widget.dart';
import 'package:instaclone/screens/templates/widget.dart';
import 'package:instaclone/l10n/app_localizations.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  // Feed is cached so it doesn't get reshuffled on every rebuild,
  // it is only reloaded when the followed accounts change or on refresh
  Future<List<QueryDocumentSnapshot>>? feedFuture;
  List<String> feedUids = [];

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
  }

  Future<List<QueryDocumentSnapshot>> getFeed(List<String> uids) {
    final sortedUids = [...uids]..sort();
    if (feedFuture == null || sortedUids.join(',') != feedUids.join(',')) {
      feedUids = sortedUids;
      feedFuture = loadFeedPosts(sortedUids);
    }
    return feedFuture!;
  }

  Future<void> refreshFeed() async {
    if (feedUids.isEmpty) return;
    final future = loadFeedPosts(feedUids);
    setState(() {
      feedFuture = future;
    });
    await future;
  }

  // Stories stream is cached for the same reason, so it isn't resubscribed
  // on every rebuild
  Stream<Set<String>>? storiesStream;
  List<String> storiesUids = [];

  Stream<Set<String>> getActiveStories(List<String> uids) {
    final sortedUids = [...uids]..sort();
    if (storiesStream == null ||
        sortedUids.join(',') != storiesUids.join(',')) {
      storiesUids = sortedUids;
      storiesStream = activeStoryUids(sortedUids);
    }
    return storiesStream!;
  }

  // Removes a deleted post from the cached feed without reshuffling it
  Future<void> removeFromFeed(String postId) async {
    final posts = await feedFuture;
    if (posts == null || !mounted) return;
    setState(() {
      posts.removeWhere((doc) => doc.id == postId);
    });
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
            AppLocalizations.of(context)!.instagram,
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

      body: RefreshIndicator(
        onRefresh: refreshFeed,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // stories
            SliverToBoxAdapter(
              child: Container(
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

                    final myUid = getuid()!;
                    final followingUids =
                        snapshot.data!.docs.map((doc) => doc.id).toList();

                    return StreamBuilder<Set<String>>(
                      stream: getActiveStories([myUid, ...followingUids]),
                      builder: (context, activeSnapshot) {
                        final activeUids = activeSnapshot.data ?? {};

                        // My circle always comes first, then followed
                        // users that have an active story
                        final barUids = [
                          myUid,
                          ...followingUids.where(activeUids.contains),
                        ];

                        return ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: EdgeInsets.symmetric(
                            horizontal: screen_Width * .03,
                          ),
                          itemCount: barUids.length,
                          separatorBuilder:
                              (context, index) => const SizedBox(width: 10),
                          itemBuilder: (context, index) {
                            final uid = barUids[index];
                            final hasStory = activeUids.contains(uid);
                            final canAddStory = uid == myUid && !hasStory;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                buildProfilePicture(
                                  context,
                                  35,
                                  uid,
                                  showRing: hasStory,
                                  showAddBadge: canAddStory,
                                  onTap:
                                      canAddStory
                                          ? () => pickAndAddStory(context)
                                          : null,
                                ),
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
            ),
            SliverToBoxAdapter(child: SizedBox(height: screen_Height * .02)),
            // POSTS
            StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance
                      .collection('users')
                      .doc(getuid()!)
                      .collection('following')
                      .snapshots(),
              builder: (context, followingSnapshot) {
                if (!followingSnapshot.hasData) {
                  return SliverToBoxAdapter(
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                // Filter out empty/null UIDs
                final followingUids =
                    followingSnapshot.data!.docs
                        .map((doc) => doc.id)
                        .where((uid) => uid.isNotEmpty)
                        .toList();

                final currentUid = getuid();
                if (currentUid == null || currentUid.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Center(
                      child: Text(
                        "User not authenticated",
                        style: TextStyle(
                          fontSize: 16,
                          color: Reused.defaultColor(context),
                        ),
                      ),
                    ),
                  );
                }

                final allUids = [currentUid, ...followingUids];

                // Posts of all users mixed randomly, latest posts first
                return FutureBuilder<List<QueryDocumentSnapshot>>(
                  future: getFeed(allUids),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData ||
                        snapshot.connectionState == ConnectionState.waiting) {
                      return SliverToBoxAdapter(
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    if (snapshot.data!.isEmpty) {
                      return SliverToBoxAdapter(
                        child: Center(
                          child: Text(
                            "No posts to show",
                            style: TextStyle(
                              fontSize: 16,
                              color: Reused.defaultColor(context),
                            ),
                          ),
                        ),
                      );
                    }

                    final allPosts = snapshot.data!;

                    // Built lazily while scrolling
                    return SliverList.separated(
                      separatorBuilder:
                          (context, index) =>
                              SizedBox(height: screen_Height * .015),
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
                          onDeleted: () => removeFromFeed(doc.id),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
