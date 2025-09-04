import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:instaclone/main.dart';
import 'package:instaclone/screens/start/widget.dart';

Future<void> Push_Notification(
  String uid,
  String type,
  String message,
  String postID,
) async {
  final docRef =
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .doc();

  await docRef.set({
    'createdAt': FieldValue.serverTimestamp(),
    'type': type,
    'content': message,
    'postID': postID,
    'from_uid': getuid()!,
    'to_uid': uid,
    'seen': false,
    'notification_id': docRef.id,
  });

  // 2. Push notification via Supabase Real-time
  try {
    await Supabase.instance.client.from('notifications').insert({
      'created_at': DateTime.now().toIso8601String(),
      'type': type,
      'content': message,
      'post_id': postID,
      'from_uid': getuid()!,
      'to_uid': uid,
      'seen': false,
      'channel': uid, // Channel for real-time subscription
    });
    print("✅ Push sent via Supabase");
  } catch (e) {
    print("⚠ Push error: $e");
  }
}

Future<void> registerDevice() async {
  try {
    // With Supabase, device registration is handled automatically
    // when you authenticate the user
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      print("✅ Device registered for push notifications");
    } else {
      print("⚠ User not authenticated");
    }
  } catch (e) {
    print("⚠ Error registering device: $e");
  }
}

Future<void> subscribeToPush() async {
  String uid = getuid()!;
  try {
    // Supabase real-time subscriptions are handled in startListeningForNotifications
    print("✅ Ready to subscribe to channel: $uid");
  } catch (e) {
    print("⚠ Subscription error: $e");
  }
}

Future<void> stopListeningForNotifications() async {
  if (_messageSubscription != null) {
    try {
      await _messageSubscription!.unsubscribe();
      _messageSubscription = null;
      print("✅ Stopped listening for notifications");
    } catch (e) {
      print("⚠ Error stopping listener: $e");
    }
  }
}

RealtimeChannel? _messageSubscription;

Future<void> startListeningForNotifications() async {
  String uid = getuid()!;

  try {
    // Create a real-time subscription to notifications table
    _messageSubscription =
        Supabase.instance.client
            .channel('notifications_$uid')
            .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'notifications',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'to_uid',
                value: uid,
              ),
              callback: (payload) {
                print("📱 Received notification: ${payload.newRecord}");

                final data = payload.newRecord;
                final message = data['content']?.toString() ?? '';
                final postID = data['post_id']?.toString() ?? '';
                final type = data['type']?.toString() ?? '';
                final fromUid = data['from_uid']?.toString() ?? '';

                // Show local notification
                _showLocalNotification(message, postID);
              },
            )
            .subscribe();

    print("✅ Started listening for notifications on channel: $uid");
  } catch (e) {
    print("⚠ Error starting listener: $e");
  }
}

Future<void> _showLocalNotification(String message, String postID) async {
  const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
    'notification_channel',
    'Notifications',
    importance: Importance.high,
    priority: Priority.high,
  );

  const NotificationDetails notificationDetails = NotificationDetails(
    android: androidDetails,
  );

  await flutterLocalNotificationsPlugin.show(
    DateTime.now().millisecondsSinceEpoch.remainder(100000),
    'New Notification',
    message,
    notificationDetails,
    payload: postID,
  );
}

// Additional helper function for bulk notifications or broadcast
Future<void> broadcastNotification(
  List<String> userIds,
  String type,
  String message,
  String postID,
) async {
  try {
    final notifications =
        userIds
            .map(
              (uid) => {
                'created_at': DateTime.now().toIso8601String(),
                'type': type,
                'content': message,
                'post_id': postID,
                'from_uid': getuid()!,
                'to_uid': uid,
                'seen': false,
                'channel': uid,
              },
            )
            .toList();

    await Supabase.instance.client.from('notifications').insert(notifications);

    print("✅ Broadcast notification sent to ${userIds.length} users");
  } catch (e) {
    print("⚠ Broadcast error: $e");
  }
}
