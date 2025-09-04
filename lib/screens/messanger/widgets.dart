import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/notifications/widget.dart';
import 'package:instaclone/screens/start/Widget.dart';

Widget Messagefield(
  BuildContext context,
  TextEditingController controller,
  String otheruid, {
  required Function(String, bool) onSend,
}) {
  return TextField(
    style: TextStyle(color: Reused.defaultColor(context)),
    controller: controller,
    cursorColor: Reused.defaultColor(context),
    decoration: InputDecoration(
      filled: true,
      hintText: "Type a message",
      hintStyle: TextStyle(
        color: Reused.defaultColor(context).withOpacity(0.6),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Reused.defaultColor(context)),
        borderRadius: BorderRadius.circular(10),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Reused.defaultColor(context), width: 2),
        borderRadius: BorderRadius.circular(10),
      ),
      suffix: IconButton(
        onPressed: () {
          if (controller.text.trim().isNotEmpty) {
            sendmessage(context, controller.text, true, otheruid, onSend);
            controller.clear();
          }
        },
        icon: Icon(Icons.send, color: Reused.default_ColorII),
      ),
    ),
  );
}

void sendmessage(
  BuildContext context,
  String text,
  bool isMe,
  String otheruid,
  Function(String, bool) onSend,
) async {
  String uid = getuid()!;
  onSend(text, isMe);

  String? username = await getUsername(getuid()!);

  Push_Notification(otheruid, "message", "$username has sent a message", "");

  var docRef =
      FirebaseFirestore.instance
          .collection('users')
          .doc(getuid()!)
          .collection('chats')
          .doc(otheruid)
          .collection('messages')
          .doc(); // creates a new doc reference with an auto ID

  await docRef.set({
    "message": text,
    "senderId": uid,
    "recId": otheruid,
    "sentAt": FieldValue.serverTimestamp(),
    "msgId": docRef.id,
  });

  docRef =
      FirebaseFirestore.instance
          .collection('users')
          .doc(otheruid)
          .collection('chats')
          .doc(uid)
          .collection('messages')
          .doc(); // creates a new doc reference with an auto ID

  await docRef.set({
    "message": text,
    "senderId": uid,
    "recId": otheruid,
    "sentAt": FieldValue.serverTimestamp(),
    "msgId": docRef.id,
  });

  FirebaseFirestore.instance
      .collection('users')
      .doc(getuid()!)
      .collection('chats')
      .doc(otheruid)
      .set({
        "Lastmsg": text,
        "LastmsgAt": FieldValue.serverTimestamp(),
        "Lastmsgseen": true,
      }, SetOptions(merge: true));

  FirebaseFirestore.instance
      .collection('users')
      .doc(otheruid)
      .collection('chats')
      .doc(getuid()!)
      .set({
        "Lastmsg": text,
        "LastmsgAt": FieldValue.serverTimestamp(),
        "Lastmsgseen": false,
      }, SetOptions(merge: true));
}

Widget messageContainer(
  BuildContext context,
  String text,
  bool isMe,
  String otheruid,
  String msgId,
) {
  double screen_Height = MediaQuery.sizeOf(context).height,
      screen_Width = MediaQuery.sizeOf(context).width;
  return Align(
    alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
    child: InkWell(
      onLongPress: () async {
        await showDeleteOptions(context, otheruid, msgId);
      },
      child: Container(
        margin: EdgeInsets.symmetric(
          vertical: screen_Height * .007,
          horizontal: screen_Width * .04,
        ),
        padding: EdgeInsets.symmetric(
          vertical: screen_Height * .01,
          horizontal: screen_Width * .03,
        ),
        decoration: BoxDecoration(
          color: isMe ? Reused.default_ColorII : Colors.grey.shade300,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft:
                isMe ? const Radius.circular(14) : const Radius.circular(0),
            bottomRight:
                isMe ? const Radius.circular(0) : const Radius.circular(14),
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isMe ? Colors.white : Colors.black87,
            fontSize: 15,
          ),
        ),
      ),
    ),
  );
}

Future<void> showDeleteOptions(
  BuildContext context,
  String chatUid,
  String msgId,
) async {
  Future<void> updateLastMessage(String currentUid, String otherUid) async {
    final messagesSnapshot =
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUid)
            .collection('chats')
            .doc(otherUid)
            .collection('messages')
            .orderBy('sentAt', descending: true)
            .limit(1)
            .get();

    String lastMsg = "";
    bool lastMsgSeen = messagesSnapshot.docs.isNotEmpty;

    if (messagesSnapshot.docs.isNotEmpty) {
      lastMsg = messagesSnapshot.docs.first['message'] ?? "";
    }

    await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUid)
        .collection('chats')
        .doc(otherUid)
        .set({
          "Lastmsg": lastMsg,
          "Lastmsgseen": lastMsgSeen,
        }, SetOptions(merge: true));
  }

  await showModalBottomSheet(
    context: context,
    builder: (BuildContext ctx) {
      return Wrap(
        children: [
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text("Delete for me"),
            onTap: () async {
              try {
                final currentUid = getuid()!;
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(currentUid)
                    .collection('chats')
                    .doc(chatUid)
                    .collection('messages')
                    .doc(msgId)
                    .delete();

                await updateLastMessage(currentUid, chatUid);

                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Message deleted for you ✅')),
                );
              } catch (e) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('❌ Failed: $e')));
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever),
            title: const Text("Delete for everyone"),
            onTap: () async {
              try {
                final currentUid = getuid()!;
                WriteBatch batch = FirebaseFirestore.instance.batch();

                final currentUserMsgRef = FirebaseFirestore.instance
                    .collection('users')
                    .doc(currentUid)
                    .collection('chats')
                    .doc(chatUid)
                    .collection('messages')
                    .doc(msgId);

                final otherUserMsgRef = FirebaseFirestore.instance
                    .collection('users')
                    .doc(chatUid)
                    .collection('chats')
                    .doc(currentUid)
                    .collection('messages')
                    .doc(msgId);

                batch.delete(currentUserMsgRef);
                batch.delete(otherUserMsgRef);

                await batch.commit();

                // Update Lastmsg for both users
                await updateLastMessage(currentUid, chatUid);
                await updateLastMessage(chatUid, currentUid);

                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Message deleted for everyone ✅'),
                  ),
                );
              } catch (e) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('❌ Failed: $e')));
              }
            },
          ),
        ],
      );
    },
  );
}
