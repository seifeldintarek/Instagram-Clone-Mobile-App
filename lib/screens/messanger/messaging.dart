import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/messanger/widgets.dart';
import 'package:instaclone/screens/profile/myprofile/widget.dart';
import 'package:instaclone/screens/start/widget.dart';

class Messaging extends StatefulWidget {
  String currentuid, otheruid, username;

  Messaging({
    super.key,
    required this.currentuid,
    required this.otheruid,
    required this.username,
  });
  @override
  State<Messaging> createState() => _MessagingState();
}

class _MessagingState extends State<Messaging> {
  List<Map<String, dynamic>> messages = [];

  void _loadmessages() {
    FirebaseFirestore.instance
        .collection('users')
        .doc(widget.currentuid)
        .collection('chats')
        .doc(widget.otheruid)
        .collection('messages') // if you’re storing them as sub-collection
        .orderBy('timestamp', descending: false) // optional: order by time
        .get()
        .then((snapshot) {
          setState(() {
            messages =
                snapshot.docs.map((doc) {
                  return {
                    "text": doc['message'] ?? '',
                    "isMe": doc['senderId'] == widget.currentuid,
                  };
                }).toList();
          });
        });
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    FirebaseFirestore.instance
        .collection('users')
        .doc(widget.currentuid)
        .collection('chats')
        .doc(widget.otheruid)
        .set({"Lastmsgseen": true});
    _loadmessages();
  }

  void addMessage(String text, bool isMe) {
    setState(() {
      messages.add({"text": text, "isMe": isMe});
    });
  }

  TextEditingController msgController = TextEditingController();
  @override
  Widget build(BuildContext context) {
    double screen_Height = MediaQuery.sizeOf(context).height,
        screen_Width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            buildProfilePicture(context, 17, widget.otheruid),
            SizedBox(width: screen_Width * .03),
            Flexible(
              child: Text(
                widget.username,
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
              future: isVerified(widget.otheruid),
              builder: (context, snapshot) {
                return Visibility(
                  visible: !snapshot.hasData || !snapshot.data!,
                  child: Icon(Icons.verified, size: 15, color: Colors.blue),
                );
              },
            ),
          ],
        ),
      ),

      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance
                      .collection('users')
                      .doc(widget.currentuid)
                      .collection('chats')
                      .doc(widget.otheruid)
                      .collection('messages')
                      .orderBy('sentAt', descending: false)
                      .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Text(
                      "No messages yet...",
                      style: TextStyle(
                        color: Reused.defaultColor(context).withOpacity(.7),
                      ),
                    ),
                  );
                }

                final messages = snapshot.data!.docs;

                return ListView.builder(
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final text = msg["message"] ?? "";
                    final senderId = msg["senderId"] ?? "";
                    final isMe = senderId == widget.currentuid;

                    return messageContainer(
                      context,
                      text,
                      isMe,
                      widget.otheruid,
                      msg['msgId'],
                    );
                  },
                );
              },
            ),
          ),
          Container(
            height: screen_Height * .07,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Messagefield(
              context,
              msgController,
              widget.otheruid,
              onSend: (text, isMe) {
                // addMessage is already handled in sendmessage inside Messagefield
              },
            ),
          ),
        ],
      ),
    );
  }
}
