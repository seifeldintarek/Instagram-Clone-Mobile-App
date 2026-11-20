import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/notifications/widget.dart';
import 'package:instaclone/screens/start/widget.dart';
import 'package:instaclone/l10n/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> FollowandUnfollow(
  String currentUserId,
  String userId,
  bool wantToFollow,
) async {
  final usersRef = FirebaseFirestore.instance.collection('users');

  if (wantToFollow) {
    // Get current user's username
    final currentUserSnap = await usersRef.doc(currentUserId).get();
    final currentUsername = currentUserSnap.data()?['Username'] ?? '';

    // Get target user's username
    final targetUserSnap = await usersRef.doc(userId).get();
    final targetUsername = targetUserSnap.data()?['Username'] ?? '';

    // Add current user to target's followers
    await usersRef.doc(userId).collection('followers').doc(currentUserId).set({
      'followedAt': FieldValue.serverTimestamp(),
      'uid': currentUserId,
      'Username': currentUsername,
    });

    // Add target user to current's following
    await usersRef.doc(currentUserId).collection('following').doc(userId).set({
      'followedAt': FieldValue.serverTimestamp(),
      'uid': userId,
      'Username': targetUsername,
    });

    Push_Notification(
      userId,
      "follow",
      '$currentUsername has followed you',
      "",
    );
  } else {
    String? currentUsername = await getUsername(getuid()!);
    // Unfollow logic
    await usersRef
        .doc(userId)
        .collection('followers')
        .doc(currentUserId)
        .delete();

    await usersRef
        .doc(currentUserId)
        .collection('following')
        .doc(userId)
        .delete();

    Push_Notification(
      userId,
      "unfollow",
      '$currentUsername unfollowed you',
      "",
    );
  }
}

Widget PopMenu_othes(String userId) {
  return PopupMenuButton<String>(
    icon: Icon(Icons.more_vert),
    onSelected: (String value) {
      if (value == 'unfollow') {
        print('Unfollow pressed');
        // Add your unfollow logic here
      } else if (value == 'block') {
        print('Block pressed');
      } else if (value == 'report') {
        print('Report pressed');
      }
    },
    itemBuilder:
        (BuildContext context) => <PopupMenuEntry<String>>[
          PopupMenuItem<String>(
            value: 'unfollow',
            child: TextButton(
              onPressed: () {
                FollowandUnfollow(getuid()!, userId, false);
              },
              child: Text(
                AppLocalizations.of(context)!.unfollow,
                style: TextStyle(color: Reused.defaultColor(context)),
              ),
            ),
          ),
          PopupMenuItem<String>(
            value: 'block',
            child: TextButton(
              onPressed: () {},
              child: Text(
                AppLocalizations.of(context)!.block,
                style: TextStyle(color: Reused.defaultColor(context)),
              ),
            ),
          ),
          PopupMenuItem<String>(
            value: 'report',
            child: TextButton(
              onPressed: () {},
              child: Text(
                AppLocalizations.of(context)!.report,
                style: TextStyle(color: Reused.defaultColor(context)),
              ),
            ),
          ),
        ],
  );
}

Widget PopMenu_deletepost(
  String uid,
  String postId, {
  VoidCallback? onDeleted,
}) {
  return PopupMenuButton<String>(
    icon: Icon(Icons.more_vert),
    // Runs when the item is tapped anywhere (the menu closes itself)
    onSelected: (String value) async {
      if (value == 'Delete') {
        try {
          await deletePost(uid, postId);
          onDeleted?.call();
        } catch (e) {
          print('Error deleting post $postId: $e');
        }
      }
    },
    itemBuilder:
        (BuildContext context) => <PopupMenuEntry<String>>[
          PopupMenuItem<String>(
            value: 'Delete',
            child: Text(
              AppLocalizations.of(context)!.delete,
              style: TextStyle(color: Reused.defaultColor(context)),
            ),
          ),
        ],
  );
}

// Deletes the post with its likes, comments and media file
Future<void> deletePost(String uid, String postId) async {
  final postRef = FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('posts')
      .doc(postId);

  final postDoc = await postRef.get();
  final mediaUrl = postDoc.data()?['mediaUrl'] as String?;

  // Firestore doesn't delete subcollections with their parent doc
  for (final sub in ['likes', 'comments']) {
    final docs = await postRef.collection(sub).get();
    for (final doc in docs.docs) {
      await doc.reference.delete();
    }
  }

  await postRef.delete();

  // Remove the file from the Supabase 'posts' bucket
  const bucketPath = '/object/public/posts/';
  if (mediaUrl != null && mediaUrl.contains(bucketPath)) {
    final filePath = Uri.decodeFull(
      mediaUrl.split(bucketPath).last.split('?').first,
    );
    try {
      await Supabase.instance.client.storage.from('posts').remove([filePath]);
    } catch (e) {
      print('Error deleting media file $filePath: $e');
    }
  }
}
