import 'package:auto_size_text/auto_size_text.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/editprofile/EditProfile.dart';
import 'package:instaclone/screens/posts/Posts.dart';
import 'package:instaclone/screens/posts/widget.dart';
import 'package:instaclone/screens/profile/widget.dart';
import 'package:instaclone/screens/settings/Settings.dart';
import 'package:instaclone/screens/start/Widget.dart';

import 'package:url_launcher/url_launcher.dart';

class Myprofile extends StatefulWidget {
  const Myprofile({super.key});

  @override
  State<Myprofile> createState() => _ProfileState();
}

class _ProfileState extends State<Myprofile> {
  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.sizeOf(context).height,
        screenWidth = MediaQuery.sizeOf(context).width;

    return Scaffold(
      appBar: AppBar(
        title: StreamBuilder<DocumentSnapshot>(
          stream:
              FirebaseFirestore.instance
                  .collection('users')
                  .doc(FirebaseAuth.instance.currentUser!.uid)
                  .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return Text("Loading...");
            final user = snapshot.data!.data() as Map<String, dynamic>;
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.02),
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
                    child: Icon(Icons.verified, color: Colors.blue, size: 18),
                  ),
                ],
              ),
            );
          },
        ),

        actions: [
          SizedBox(
            width: screenWidth * .3,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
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
                    Icons.add_box_outlined,
                    color: Reused.defaultColor(context),
                  ),
                ),

                Builder(
                  builder:
                      (context) => IconButton(
                        onPressed: () {
                          Scaffold.of(context).openEndDrawer();
                        },
                        icon: Icon(
                          Icons.menu,
                          color: Reused.defaultColor(context),
                        ),
                      ),
                ),
              ],
            ),
          ),
        ],
      ),

      endDrawer: SettingsDrawer(context),

      body: DefaultTabController(
        length: 3,
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.03),
          children: [
            // Profile Row
            Padding(
              padding: EdgeInsets.only(
                left: screenWidth * 0.02,
                bottom: screenHeight * 0.01,
              ),
              child: Row(
                children: [
                  buildProfilePicture(context, 40, ''),
                  SizedBox(width: screenWidth * 0.1),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        buildStat(context, "Posts", getuid()!),
                        buildStat(context, "Followers", getuid()!),
                        buildStat(context, "Following", getuid()!),
                      ],
                    ),
                  ),
                ],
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
                  //           .doc(FirebaseAuth.instance.currentUser!.uid)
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
                            .doc(FirebaseAuth.instance.currentUser!.uid)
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
                            fontSize: 14,
                          ),
                        ),
                      );
                    },
                  ),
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

            // Edit Profile Button
            Container(
              padding: EdgeInsets.only(
                top: screenHeight * .02,
                right: screenWidth * .03,
                left: screenWidth * .03,
              ),
              width: screenWidth,
              height: screenHeight * .055,
              child: Reused.App_Button(
                context,
                "Edit Profile",
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => Editprofile()),
                ),
                screenHeight,
                screenWidth,
                15,
                Theme.of(context).brightness == Brightness.dark
                    ? Colors.grey.shade700
                    : Colors.grey.shade300,
                6,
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
                  buildProfilePicture(context, 33, ''),
                  buildProfilePicture(context, 33, ''),
                  buildProfilePicture(context, 33, ''),
                  buildProfilePicture(context, 33, ''),
                  buildProfilePicture(context, 33, ''),
                  buildProfilePicture(context, 33, ''),
                  buildProfilePicture(context, 33, ''),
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
                            .doc(getuid()!)
                            .collection('posts')
                            .orderBy('createdAt', descending: true)
                            .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Center(
                          child: Text(
                            "No posts yet.",
                            style: TextStyle(color: Colors.white),
                          ),
                        );
                      }

                      return buildGridPosts(getuid()!);
                    },
                  ),

                  StreamBuilder<QuerySnapshot>(
                    stream:
                        FirebaseFirestore.instance
                            .collection('users')
                            .doc(getuid()!)
                            .collection('posts')
                            .orderBy('createdAt', descending: true)
                            .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Center(
                          child: Text(
                            "No reels yet.",
                            style: TextStyle(color: Colors.white),
                          ),
                        );
                      }

                      return buildGridReels(getuid()!);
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
