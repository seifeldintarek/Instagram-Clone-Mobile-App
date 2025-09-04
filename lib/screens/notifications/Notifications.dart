import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/messanger/messaging.dart';
import 'package:instaclone/screens/profile/myprofile/widget.dart';
import 'package:instaclone/screens/profile/others/OthersProfile.dart';
import 'package:instaclone/screens/start/Widget.dart';
import 'package:instaclone/screens/templates/posttemplate.dart';

class NotificationsScreen extends StatelessWidget {
  NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "Notifications",
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Reused.defaultColor(context),
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('users')
                .doc(getuid()!)
                .collection('notifications')
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final notifications = snapshot.data!.docs;

          if (notifications.isEmpty) {
            return const Center(child: Text("No notifications yet"));
          }

          // Sort newest first
          notifications.sort((a, b) {
            final t1 = a['createdAt'] as Timestamp;
            final t2 = b['createdAt'] as Timestamp;
            return t2.compareTo(t1);
          });

          return ListView.builder(
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notif = notifications[index].data() as Map<String, dynamic>;

              final type = notif['type'] ?? '';
              final content = notif['content'] ?? '';
              final postId = notif['postID'] ?? '';
              final toUid = getuid()!;
              final fromUid = notif['from_uid'] ?? '';

              return Card(
                margin: EdgeInsets.only(
                  bottom: screenHeight * .01,
                  left: screenWidth * .02,
                  right: screenWidth * .02,
                ),
                color: Reused.backgroundColor(context),
                elevation: 4,
                child: ListTile(
                  onTap: () async {
                    final username = await getUsername(fromUid);
                    if (type == "message")
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (context) => Messaging(
                                currentuid: toUid,
                                otheruid: fromUid,
                                username: username!,
                              ),
                        ),
                      );
                    else if (type == 'like' || type == "comment") {
                      final post =
                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(toUid)
                              .collection('posts')
                              .doc(postId)
                              .get();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (context) => PostTemplate(
                                uid: toUid,
                                image: post.data()!['mediaUrl'],
                                postId: postId,
                                type: type,
                              ),
                        ),
                      );
                    } else if (type == 'follow' || type == "unfollow") {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => Othersprofile(uid: fromUid),
                        ),
                      );
                    }
                  },
                  leading: CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.grey.shade300,
                    child: buildProfilePicture(context, 20, fromUid),
                  ),
                  title: Text(
                    type,
                    style: TextStyle(
                      fontSize: 16,
                      color: Reused.defaultColor(context),
                    ),
                  ),
                  subtitle: Text(
                    content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Reused.defaultColor(context)),
                  ),
                  trailing:
                      postId != ""
                          ? FutureBuilder<DocumentSnapshot>(
                            future:
                                FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(toUid)
                                    .collection('posts')
                                    .doc(postId)
                                    .get(),
                            builder: (context, snap) {
                              if (snap.connectionState ==
                                  ConnectionState.waiting) {
                                return SizedBox(
                                  width: screenWidth * .04,
                                  height: screenHeight * .04,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                );
                              }
                              if (!snap.hasData || !snap.data!.exists) {
                                return const SizedBox.shrink();
                              }
                              final mediaUrl = snap.data!['mediaUrl'] ?? '';
                              if (mediaUrl.isEmpty)
                                return const SizedBox.shrink();

                              return ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  mediaUrl,
                                  width: 50,
                                  height: 50,
                                  fit: BoxFit.cover,
                                ),
                              );
                            },
                          )
                          : null,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
