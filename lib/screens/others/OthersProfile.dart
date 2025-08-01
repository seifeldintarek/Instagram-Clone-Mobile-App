import 'package:auto_size_text/auto_size_text.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/editprofile/EditProfile.dart';
import 'package:instaclone/screens/others/widgets.dart';
import 'package:instaclone/screens/posts/widget.dart';
import 'package:instaclone/screens/profile/widget.dart';
import 'package:instaclone/screens/start/widget.dart';
import 'package:url_launcher/url_launcher.dart';

class Othersprofile extends StatefulWidget {
  final String uid;
  const Othersprofile({super.key, required this.uid});

  @override
  State<Othersprofile> createState() => _OthersprofileState();
}

class _OthersprofileState extends State<Othersprofile> {
  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.sizeOf(context).height,
        screenWidth = MediaQuery.sizeOf(context).width;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: Icon(
            Icons.arrow_back_outlined,
            color: Reused.defaultColor(context),
          ),
        ),

        centerTitle: true,
        title: StreamBuilder<DocumentSnapshot>(
          stream:
              FirebaseFirestore.instance
                  .collection('users')
                  .doc(widget.uid)
                  .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return Text("Loading...");
            final user = snapshot.data!.data() as Map<String, dynamic>;
            return Row(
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
                  child: Icon(Icons.verified, color: Colors.blue, size: 18),
                ),
              ],
            );
          },
        ),

        actions: [PopMenu_othes(widget.uid)],
      ),

      body: DefaultTabController(
        length: 3,
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.01),
          children: [
            // Profile Row
            Padding(
              padding: EdgeInsets.only(
                left: screenWidth * 0.02,
                bottom: screenHeight * 0.01,
              ),
              child: Padding(
                padding: EdgeInsets.only(left: screenWidth * 0.02),
                child: Row(
                  children: [
                    buildProfilePicture(context, 40, widget.uid),
                    SizedBox(width: screenWidth * 0.1),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          buildStat(context, "Posts", widget.uid),
                          buildStat(context, "Followers", widget.uid),
                          buildStat(context, "Following", widget.uid),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Username, Bio, Website
            Padding(
              padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.03),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // StreamBuilder<DocumentSnapshot>(
                  //   stream:
                  //       FirebaseFirestore.instance
                  //           .collection('users')
                  //           .doc(widget.uid)
                  //           .snapshots(),
                  //   builder: (context, snapshot) {
                  //     if (!snapshot.hasData) return Text("Loading...");
                  //     final user =
                  //         snapshot.data!.data() as Map<String, dynamic>;
                  //     return Visibility(
                  //       visible: user['Username'] != 'Username',
                  //       child: AutoSizeText(
                  //         user['Username'],
                  //         style: TextStyle(
                  //           color: Reused.defaultColor(context),
                  //           fontWeight: FontWeight.bold,
                  //           fontSize: 16,
                  //         ),
                  //       ),
                  //     );
                  //   },
                  // ),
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
                      return Visibility(
                        visible: user['Bio'] != 'Bio',
                        child: AutoSizeText(
                          user['Bio'],
                          style: TextStyle(
                            color: Reused.defaultColor(context),
                            fontWeight: FontWeight.normal,
                            fontSize: 15,
                          ),
                        ),
                      );
                    },
                  ),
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
                      final website = user['Website'];
                      if (website == null ||
                          website == 'Website' ||
                          website.trim().isEmpty) {
                        return SizedBox.shrink();
                      }
                      return GestureDetector(
                        onTap: () async {
                          final Uri url = Uri.parse(website);
                          if (await canLaunchUrl(url)) {
                            await launchUrl(
                              url,
                              mode: LaunchMode.externalApplication,
                            );
                          } else {
                            ErrorFetchingLink(context);
                          }
                        },
                        child: Visibility(
                          visible: website != 'Website',
                          child: AutoSizeText(
                            "Dos hna 3shan troo7 ll link",
                            style: TextStyle(
                              color: Reused.default_ColorII,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            //Follow Button
            StreamBuilder<DocumentSnapshot>(
              stream:
                  FirebaseFirestore.instance
                      .collection('users')
                      .doc(getuid()!)
                      .collection('following')
                      .doc(widget.uid)
                      .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  // return const CircularProgressIndicator();
                }

                final isFollowing = snapshot.data?.exists ?? false;

                return Visibility(
                  visible: !isFollowing,
                  child: Container(
                    margin: EdgeInsets.only(
                      top: screenHeight * .01,
                      right: screenWidth * .04,
                      left: screenWidth * .04,
                    ),
                    width: screenWidth,
                    height: screenHeight * .035,
                    child: Reused.App_Button(
                      context,
                      "Follow",
                      () async {
                        await FollowandUnfollow(getuid()!, widget.uid, true);
                      },
                      screenHeight,
                      screenWidth,
                      14,
                      Reused.default_ColorII,
                      6,
                    ),
                  ),
                );
              },
            ),

            Container(
              margin: EdgeInsets.only(top: screenHeight * .01),
              width: screenWidth,
              height: screenHeight * .035,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Reused.App_Button(
                    context,
                    "Message",
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => Editprofile()),
                    ),
                    screenHeight,
                    screenWidth * .07,
                    12,
                    Colors.grey.shade300,
                    6,
                  ),

                  Reused.App_Button(
                    context,
                    "Subscribe",
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => Editprofile()),
                    ),
                    screenHeight,
                    screenWidth * .07,
                    12,
                    Colors.grey.shade300,
                    0,
                  ),

                  Reused.App_Button(
                    context,
                    "Contact",
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => Editprofile()),
                    ),
                    screenHeight,
                    screenWidth * .07,
                    12,
                    Colors.grey.shade300,
                    0,
                  ),
                ],
              ),
            ),

            // Highlights Section
            Container(
              padding: EdgeInsets.symmetric(vertical: screenHeight * .02),
              height: screenHeight * 0.12,
              width: screenWidth,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  buildProfilePicture(context, 33, widget.uid),
                  buildProfilePicture(context, 33, widget.uid),
                  buildProfilePicture(context, 33, widget.uid),
                  buildProfilePicture(context, 33, widget.uid),
                  buildProfilePicture(context, 33, widget.uid),
                  buildProfilePicture(context, 33, widget.uid),
                ],
              ),
            ),

            // TabBar
            TabBar(
              indicatorColor: Reused.defaultColor(context),
              tabs: [
                Tab(
                  icon: Icon(
                    Icons.grid_on,
                    size: 26,
                    color: Reused.defaultColor(context),
                  ),
                ),
                Tab(
                  icon: Icon(
                    Icons.video_library,
                    size: 26,
                    color: Reused.defaultColor(context),
                  ),
                ),
                Tab(
                  icon: Icon(
                    Icons.person_pin_outlined,
                    size: 26,
                    color: Reused.defaultColor(context),
                  ),
                ),
              ],
            ),

            // TabBarView inside a fixed height Container
            SizedBox(
              height: screenHeight * 0.7,
              child: TabBarView(
                children: [
                  StreamBuilder<QuerySnapshot>(
                    stream:
                        FirebaseFirestore.instance
                            .collection('users')
                            .doc(widget.uid)
                            .collection('posts')
                            .orderBy('timestamp', descending: true)
                            .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Center(
                          child: Text(
                            "No posts yet.",
                            style: TextStyle(
                              color: Reused.defaultColor(context),
                              fontSize: 16,
                            ),
                          ),
                        );
                      }

                      return buildGridPosts(widget.uid);
                    },
                  ),

                  StreamBuilder<QuerySnapshot>(
                    stream:
                        FirebaseFirestore.instance
                            .collection('users')
                            .doc(widget.uid)
                            .collection('posts')
                            .orderBy('timestamp', descending: true)
                            .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Center(
                          child: Text(
                            "No reels yet.",
                            style: TextStyle(
                              color: Reused.defaultColor(context),
                              fontSize: 16,
                            ),
                          ),
                        );
                      }

                      return buildGridReels(widget.uid);
                    },
                  ),

                  Center(
                    child: Text(
                      "No tagged posts.",
                      style: TextStyle(
                        color: Reused.defaultColor(context),
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
