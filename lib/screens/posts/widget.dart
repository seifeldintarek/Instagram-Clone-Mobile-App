import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/posts/reelgridpreview.dart';
import 'package:instaclone/screens/start/widget.dart';
import 'package:instaclone/screens/templates/posttemplate.dart';
import 'package:instaclone/screens/templates/reeltemplate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:instaclone/l10n/app_localizations.dart';

Future<String?> pickMediaFile() async {
  FilePickerResult? result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: [
      'jpg',
      'jpeg',
      'png',
      'mp4',
      'mov',
    ], // add more if needed
  );

  if (result != null && result.files.single.path != null) {
    return result.files.single.path; // path to the selected media
  }
  return null;
}

Future<void> uploadMediaFile(
  BuildContext context,
  String filePath,
  TextEditingController? captionController,
  bool Function(String) isVideo,
) async {
  final uid = getuid()!;
  final firestore = FirebaseFirestore.instance;
  final String type;
  // Grabbed before the awaits, the screen may be gone when the upload ends
  final messenger = ScaffoldMessenger.of(context);

  String? downloadUrl;
  final isVid = isVideo(filePath);

  if (isVid) {
    downloadUrl = await uploadVideo(context, filePath);
    type = 'video';
  } else {
    downloadUrl = await uploadOrUpdatePosts(context, filePath);
    type = 'image';
  }

  if (downloadUrl != null) {
    final caption = captionController?.text.trim() ?? '';

    // Add post to Firestore
    final postRef =
        firestore.collection('users').doc(uid).collection('posts').doc();

    await postRef.set({
      'postId': postRef.id,
      'mediaUrl': downloadUrl,
      'caption': caption,
      'createdAt': FieldValue.serverTimestamp(),
      'isLiked': false,
      'isVideo': isVid,
      'type': type,
      'uid': getuid()!,
    });

    messenger.showSnackBar(SnackBar(content: Text('Upload successful!')));
  } else {
    messenger.showSnackBar(SnackBar(content: Text('Upload failed.')));
  }
}

Future<String?> uploadVideo(BuildContext context, String videoPath) async {
  final supabase = Supabase.instance.client;
  final storage = supabase.storage.from('posts');

  final uid = getuid()!;

  // 1️⃣ Read video bytes
  final videoBytes = await File(videoPath).readAsBytes();

  // 2️⃣ Generate a unique filename
  final fileName = '$uid/${DateTime.now().millisecondsSinceEpoch}.mp4';

  await storage.uploadBinary(
    fileName,
    videoBytes,
    fileOptions: const FileOptions(upsert: true, contentType: 'video/mp4'),
  );

  // 4️⃣ Return public URL
  return storage.getPublicUrl(fileName);
}

Future<String?> uploadOrUpdatePosts(
  BuildContext context,
  String imagePath,
) async {
  final supabase = Supabase.instance.client;
  final storage = supabase.storage.from('posts');

  final uid = getuid()!;

  // 1️⃣ Compress image
  final imageBytes = await FlutterImageCompress.compressWithFile(
    imagePath,
    quality: 70,
    minWidth: 600,
    minHeight: 600,
  );

  if (imageBytes == null) return null;

  // 2️⃣ Upload to Supabase under folder named by UID
  final fileName = '$uid/${DateTime.now().millisecondsSinceEpoch}.jpg';

  await storage.uploadBinary(
    fileName,
    imageBytes,
    fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
  );

  return storage.getPublicUrl(fileName);
}

Widget buildGridPosts(String uid) {
  return StreamBuilder<QuerySnapshot>(
    stream:
        FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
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
            AppLocalizations.of(context)!.noPostsYet,
            style: TextStyle(color: Colors.white),
          ),
        );
      }

      final docs = snapshot.data!.docs;
      final filteredDocs =
          docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final url = data['mediaUrl'] ?? '';
            final type = data['type']?.toString().toLowerCase() ?? '';
            return url.isNotEmpty && type == 'image';
          }).toList();

      return GridView.builder(
        padding: EdgeInsets.all(2),
        physics: BouncingScrollPhysics(),
        itemCount: filteredDocs.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 2,
          mainAxisSpacing: 2,
        ),
        itemBuilder: (context, index) {
          final data = filteredDocs[index].data() as Map<String, dynamic>;
          final url = data['mediaUrl'] ?? '';

          return InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (context) => PostTemplate(
                        uid: uid,
                        image: url,
                        postId: filteredDocs[index].id,
                        type: true,
                      ),
                ),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder:
                    (context, error, stackTrace) =>
                        const Center(child: Icon(Icons.broken_image)),
              ),
            ),
          );
        },
      );
    },
  );
}

Widget buildGridReels(String uid) {
  return StreamBuilder<QuerySnapshot>(
    stream:
        FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('posts')
            .orderBy('createdAt', descending: true)
            .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }

      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
        return Center(
          child: Text(
            AppLocalizations.of(context)!.noReelsYet,
            style: TextStyle(color: Reused.defaultColor(context)),
          ),
        );
      }

      final docs =
          snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final type = data['type']?.toString().toLowerCase() ?? '';
            final url = data['mediaUrl'] ?? '';
            return type == 'video' && url.toString().isNotEmpty;
          }).toList();

      if (docs.isEmpty) {
        return Center(
          child: Text(
            AppLocalizations.of(context)!.noReelsYet,
            style: TextStyle(color: Reused.defaultColor(context)),
          ),
        );
      }

      return GridView.builder(
        padding: EdgeInsets.all(2),
        physics: const BouncingScrollPhysics(),
        itemCount: docs.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 2,
          mainAxisSpacing: 2,
        ),
        itemBuilder: (context, index) {
          final data = docs[index].data() as Map<String, dynamic>;
          final url = data['mediaUrl'];

          return InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (context) => ReelTemplate(
                        uid: uid,
                        postId: docs[index].id,
                        video: url,
                        type: false,
                      ),
                ),
              );
            },
            child: VideoPreview(url: url),
          );
        },
      );
    },
  );
}

Future<List<Map<String, String>>> fetchSupabaseUrls(
  List<QueryDocumentSnapshot> docs,
) async {
  List<Map<String, String>> results = [];

  for (var doc in docs) {
    final data = doc.data() as Map<String, dynamic>;
    final url = data['mediaUrl'];

    // Detect media type by file extension
    final isImage =
        url.endsWith('.jpg') ||
        url.endsWith('.jpeg') ||
        url.endsWith('.png') ||
        url.endsWith('.gif') ||
        url.endsWith('.webp');

    results.add({'mediaUrl': url, 'type': isImage ? 'image' : 'video'});
  }

  return results;
}

// Path of a file inside the Supabase 'posts' bucket from its public URL,
// e.g. '{uid}/{timestamp}.jpg', or null if the URL isn't from that bucket
String? postsBucketPath(String? publicUrl) {
  const bucketPath = '/object/public/posts/';
  if (publicUrl == null || !publicUrl.contains(bucketPath)) return null;
  return Uri.decodeFull(publicUrl.split(bucketPath).last.split('?').first);
}
