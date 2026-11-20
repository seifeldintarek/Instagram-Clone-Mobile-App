import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

import 'package:instaclone/screens/start/widget.dart';

import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

Widget storyProgressBar(
  BuildContext context,
  String type, {
  required TickerProvider vsync,
  required VoidCallback onComplete,
}) {
  return StatefulBuilder(
    builder: (context, setState) {
      final controller = AnimationController(
        vsync: vsync,
        duration:
            type == 'image'
                ? const Duration(seconds: 5)
                : const Duration(seconds: 20),
      );

      controller.forward();

      controller.addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          onComplete();
        }
      });

      return ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: AnimatedBuilder(
          animation: controller,
          builder:
              (context, _) => LinearProgressIndicator(
                value: controller.value,
                backgroundColor: Colors.white70.withOpacity(0.3),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white70),
                minHeight: 4,
              ),
        ),
      );
    },
  );
}

String _ensureExtension(File file) {
  final ext = p.extension(file.path).toLowerCase();
  return ext.isEmpty ? '.jpg' : ext; // fallback if no extension
}

/// Upload to Firebase Storage and return download URL, or null on failure.
Future<String?> uploadToFirebaseStorage({
  required File file,
  required String userId,
  String folder = 'stories',
}) async {
  try {
    final ext = _ensureExtension(file);
    final fileName = '${DateTime.now().millisecondsSinceEpoch}$ext';
    final ref = FirebaseStorage.instance
        .ref()
        .child(folder)
        .child(userId)
        .child(fileName);

    // wait for upload to complete
    await ref.putFile(file);

    final downloadUrl = await ref.getDownloadURL();
    return downloadUrl;
  } catch (e, st) {
    debugPrint('uploadToFirebaseStorage error: $e\n$st');
    return null;
  }
}

/// Upload to Supabase Storage and return public URL.
Future<String?> uploadToSupabaseStorage({
  required File file,
  required String userId,
  String bucket = 'posts',
}) async {
  try {
    final client = Supabase.instance.client;
    final ext = _ensureExtension(file);
    final fileName = '${DateTime.now().millisecondsSinceEpoch}$ext';
    final storyId = fileName.split('.').first; // use timestamp as storyId
    final storagePath = '$userId/stories/$storyId/$fileName';

    await client.storage.from(bucket).upload(storagePath, file);

    final publicUrl = client.storage.from(bucket).getPublicUrl(storagePath);
    if (publicUrl.isEmpty) {
      debugPrint('Supabase returned empty publicUrl for $storagePath');
      return null;
    }
    return publicUrl;
  } catch (e, st) {
    debugPrint('uploadToSupabaseStorage error: $e\n$st');
    return null;
  }
}

/// Create the Supabase story record.
Future<void> createStoryDoc({
  required String userId,
  required String mediaUrl,
  required String type, // 'image' or 'video'
  bool isHighlighted = false,
}) async {
  final client = Supabase.instance.client;
  final storyId =
      mediaUrl.split('/').last.split('.').first; // match folder name
  final expiry = DateTime.now().add(const Duration(hours: 24));

  await client.from('stories').insert({
    'storyId': storyId,
    'userId': userId,
    'mediaUrl': mediaUrl,
    'type': type,
    'isHighlighted': isHighlighted,
    'createdAt': DateTime.now().toUtc().toIso8601String(),
    'expiresAt': expiry.toUtc().toIso8601String(),
    'viewCount': 0,
  });
}

/// High-level wrapper: upload to Supabase then create story record.
Future<String?> uploadStorySupabaseAndCreateDoc({
  required BuildContext context,
  required String filePath,
  required bool Function(String) isVideo,
  bool isHighlighted = false,
}) async {
  // Grabbed before the awaits, the screen may be gone when the upload ends
  final messenger = ScaffoldMessenger.of(context);
  final uid = getuid();
  if (uid == null) {
    messenger.showSnackBar(const SnackBar(content: Text('Not authenticated')));
    return null;
  }

  final file = File(filePath);
  if (!await file.exists()) {
    messenger.showSnackBar(const SnackBar(content: Text('File not found')));
    return null;
  }

  final type = isVideo(filePath) ? 'video' : 'image';

  final mediaUrl = await uploadToSupabaseStorage(file: file, userId: uid);
  if (mediaUrl == null) {
    messenger.showSnackBar(const SnackBar(content: Text('Upload failed')));
    return null;
  }

  // write the story record once
  await createStoryDoc(
    userId: uid,
    mediaUrl: mediaUrl,
    type: type,
    isHighlighted: isHighlighted,
  );

  messenger.showSnackBar(
    const SnackBar(content: Text('Story uploaded successfully')),
  );

  return mediaUrl;
}
