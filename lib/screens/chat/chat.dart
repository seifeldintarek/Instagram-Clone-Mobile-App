import 'package:auto_size_text/auto_size_text.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/screens/messanger/messaging.dart';
import 'package:rxdart/rxdart.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/profile/myprofile/widget.dart';
import 'package:instaclone/screens/start/Widget.dart';

class ChatScreen extends StatefulWidget {
  ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  @override
  Widget build(BuildContext context) {
    double screen_Height = MediaQuery.sizeOf(context).height,
        screen_Width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "Chat",
          style: TextStyle(color: Reused.defaultColor(context), fontSize: 18),
        ),
      ),
      body: StreamBuilder<List<DocumentSnapshot>>(
        stream: CombineLatestStream.list([
          FirebaseFirestore.instance
              .collection('users')
              .doc(getuid()!)
              .collection('following')
              .snapshots(),
          FirebaseFirestore.instance
              .collection('users')
              .doc(getuid()!)
              .collection('followers')
              .snapshots(),
        ]).switchMap((snapshots) {
          final followingIds = snapshots[0].docs.map((doc) => doc.id).toSet();
          final followerIds = snapshots[1].docs.map((doc) => doc.id).toSet();
          final allUserIds = {...followingIds, ...followerIds};

          if (allUserIds.isEmpty) {
            return Stream.value(<DocumentSnapshot>[]);
          }

          // Split into batches of up to 10 IDs
          final idsList = allUserIds.toList();
          final batches = <List<String>>[];
          for (var i = 0; i < idsList.length; i += 10) {
            batches.add(
              idsList.sublist(
                i,
                i + 10 > idsList.length ? idsList.length : i + 10,
              ),
            );
          }

          // Query each batch and combine results
          final batchStreams = batches.map((batch) {
            return FirebaseFirestore.instance
                .collection('users')
                .where(FieldPath.documentId, whereIn: batch)
                .snapshots()
                .map((snap) => snap.docs);
          });

          return CombineLatestStream.list(
            batchStreams,
          ).map((lists) => lists.expand((x) => x).toList());
        }),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          var usersList = snapshot.data ?? [];

          if (usersList.isEmpty) {
            return Center(
              child: Text(
                "No chats",
                style: TextStyle(
                  color: Reused.defaultColor(context),
                  fontSize: 17,
                ),
              ),
            );
          }

          return ListView.separated(
            itemCount: usersList.length,
            separatorBuilder: (_, __) => SizedBox(height: screen_Height * .005),
            itemBuilder: (context, index) {
              final userData =
                  usersList[index].data() as Map<String, dynamic>? ?? {};
              final otherUid = usersList[index].id;
              final username = userData['Username'] ?? '';

              return StreamBuilder<DocumentSnapshot>(
                stream:
                    FirebaseFirestore.instance
                        .collection('users')
                        .doc(getuid()!)
                        .collection('chats')
                        .doc(otherUid)
                        .snapshots(),
                builder: (context, chatSnapshot) {
                  final chatData =
                      chatSnapshot.data?.data() as Map<String, dynamic>? ?? {};
                  var lastMsg = chatData['Lastmsg'] ?? '';

                  var lastMsgSeen = chatData['Lastmsgseen'] ?? true;
                  var ts = chatData['LastmsgAt'] as Timestamp?;

                  return Container(
                    width: screen_Width,
                    height: screen_Height * .1,
                    child: Card(
                      color: Reused.backgroundColor(context),
                      elevation: 0,
                      child: ListTile(
                        onTap:
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) => Messaging(
                                      currentuid: getuid()!,
                                      otheruid: otherUid,
                                      username: username,
                                    ),
                              ),
                            ),
                        leading: buildProfilePicture(
                          context,
                          20,
                          usersList[index].id,
                        ),
                        trailing: Visibility(
                          visible: lastMsgSeen == false,
                          child: Icon(
                            Icons.circle,
                            color: Reused.default_ColorII,
                            size: 14,
                          ),
                        ),
                        title: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                username,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Reused.defaultColor(context),
                                ),
                              ),
                            ),
                            SizedBox(width: screen_Width * .004),
                            FutureBuilder<bool>(
                              future: isVerified(otherUid),

                              builder: (context, snapshot) {
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return SizedBox.shrink();
                                }
                                return Visibility(
                                  visible: snapshot.data!,
                                  child: Icon(
                                    Icons.verified,
                                    size: 15,
                                    color: Colors.blue,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        subtitle: AutoSizeText(
                          lastMsg,
                          style: TextStyle(
                            fontSize: 12,
                            color: Reused.defaultColor(context),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
