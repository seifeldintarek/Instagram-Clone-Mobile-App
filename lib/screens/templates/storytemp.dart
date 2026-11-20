import 'dart:async';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/home/widget.dart';
import 'package:instaclone/screens/posts/widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

class Storytemp extends StatefulWidget {
  final String uid;
  const Storytemp({super.key, required this.uid});

  @override
  _StorytempState createState() => _StorytempState();
}

class _StorytempState extends State<Storytemp>
    with SingleTickerProviderStateMixin {
  static const imageDuration = Duration(seconds: 5);

  final supabase = Supabase.instance.client;

  // Progress of the current story, its duration is set per story
  // (5s for images, the real length for videos)
  late final AnimationController progress;
  late final Future<DocumentSnapshot> userFuture;
  StreamSubscription<List<Map<String, dynamic>>>? storiesSub;

  List<Map<String, dynamic>> stories = [];
  bool storiesLoaded = false;
  int index = 0;
  String? shownStoryId;
  VideoPlayerController? videoController;
  bool closing = false;

  Future<void> _deleteExpiredStories() async {
    try {
      final now = DateTime.now().toUtc().toIso8601String();

      // fetch expired stories
      final expiredStories = await supabase
          .from('stories')
          .select('storyId, mediaUrl')
          .lt('expiresAt', now);

      for (final story in expiredStories) {
        // remove the file itself from storage (not its folder)
        final filePath = postsBucketPath(story['mediaUrl']);
        if (filePath != null) {
          await supabase.storage.from('posts').remove([filePath]);
        }

        // remove database row
        await supabase.from('stories').delete().eq('storyId', story['storyId']);
      }
    } catch (e) {
      debugPrint('Error deleting expired stories: $e');
    }
  }

  @override
  void initState() {
    super.initState();

    progress = AnimationController(vsync: this)..addStatusListener((status) {
      if (status == AnimationStatus.completed) next();
    });

    // Delete expired stories before showing the user's ones
    _deleteExpiredStories();

    // User info comes from Firestore like the rest of the app
    userFuture =
        FirebaseFirestore.instance.collection('users').doc(widget.uid).get();

    storiesSub = supabase
        .from('stories')
        .stream(primaryKey: ['storyId'])
        .eq('userId', widget.uid)
        .order('createdAt', ascending: true)
        .listen(
          (rows) {
            if (!mounted) return;
            setState(() {
              stories = activeStories(rows);
              storiesLoaded = true;
              if (index >= stories.length) {
                index = stories.isEmpty ? 0 : stories.length - 1;
              }
            });
            showStory();
          },
          onError: (e) {
            debugPrint('Error loading stories: $e');
            if (mounted) setState(() => storiesLoaded = true);
          },
        );
  }

  // Sets up the media of the current story and starts its progress
  void showStory() {
    if (stories.isEmpty) return;
    final story = stories[index];
    final storyId = story['storyId'];
    if (storyId == shownStoryId) return; // already showing (stream update)

    shownStoryId = storyId;
    progress.stop();
    progress.value = 0;
    videoController?.dispose();
    videoController = null;

    final mediaUrl = story['mediaUrl'] as String;

    if (story['type'] == 'video') {
      final controller = VideoPlayerController.networkUrl(Uri.parse(mediaUrl));
      videoController = controller;
      controller
          .initialize()
          .then((_) {
            if (!mounted || shownStoryId != storyId) return;
            final duration = controller.value.duration;
            progress.duration =
                duration > Duration.zero ? duration : imageDuration;
            controller.play();
            progress.forward(from: 0);
            setState(() {});
          })
          .catchError((e) {
            debugPrint('Error loading story video: $e');
            if (mounted && shownStoryId == storyId) next();
          });
    } else {
      progress.duration = imageDuration;
      // Start counting once the image is loaded
      precacheImage(
        NetworkImage(mediaUrl),
        context,
        onError: (e, _) => debugPrint('Error loading story image: $e'),
      ).then((_) {
        if (mounted && shownStoryId == storyId) progress.forward(from: 0);
      });
    }
    setState(() {});
  }

  void next() {
    if (index < stories.length - 1) {
      index++;
      showStory();
    } else {
      close();
    }
  }

  void previous() {
    if (index > 0) index--;
    shownStoryId = null; // restart the story even if it's the same one
    showStory();
  }

  void pause() {
    progress.stop();
    videoController?.pause();
  }

  void resume() {
    videoController?.play();
    if (shownStoryId != null) progress.forward();
  }

  void close() {
    if (closing || !mounted) return;
    closing = true;
    Navigator.pop(context);
  }

  @override
  void dispose() {
    storiesSub?.cancel();
    progress.dispose();
    videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double screen_Height = MediaQuery.sizeOf(context).height,
        screen_Width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child:
            !storiesLoaded
                ? const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                )
                : stories.isEmpty
                ? Stack(
                  children: [
                    const Center(
                      child: Text(
                        "No stories available",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.topEnd,
                      child: IconButton(
                        color: Colors.white,
                        icon: const Icon(Icons.close),
                        onPressed: close,
                      ),
                    ),
                  ],
                )
                : GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // Tap the start side to go back, the rest to go forward
                  // (start side is the right one in Arabic)
                  onTapUp: (details) {
                    final isRtl =
                        Directionality.of(context) == TextDirection.rtl;
                    final x = details.localPosition.dx;
                    final tappedStart =
                        isRtl ? x > screen_Width * 2 / 3 : x < screen_Width / 3;
                    tappedStart ? previous() : next();
                  },
                  // Hold to pause
                  onLongPressStart: (_) => pause(),
                  onLongPressEnd: (_) => resume(),
                  child: Stack(
                    children: [
                      Positioned.fill(child: storyMedia()),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: screen_Width * .03,
                          vertical: screen_Height * .01,
                        ),
                        child: Column(
                          children: [
                            progressBars(),
                            SizedBox(height: screen_Height * .01),
                            storyHeader(screen_Width),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
      ),
    );
  }

  Widget storyMedia() {
    final story = stories[index];
    final mediaUrl = story['mediaUrl'] as String;

    if (story['type'] == 'video') {
      final controller = videoController;
      if (controller == null || !controller.value.isInitialized) {
        return const Center(
          child: CircularProgressIndicator(color: Colors.white),
        );
      }
      return Center(
        child: AspectRatio(
          aspectRatio: controller.value.aspectRatio,
          child: VideoPlayer(controller),
        ),
      );
    }

    return Image.network(
      mediaUrl,
      key: ValueKey(mediaUrl),
      fit: BoxFit.fitWidth,
      loadingBuilder:
          (context, child, loadingProgress) =>
              loadingProgress == null
                  ? child
                  : const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
      errorBuilder:
          (context, error, stackTrace) => const Center(
            child: Icon(Icons.broken_image, color: Colors.white, size: 50),
          ),
    );
  }

  // One bar per story: done ones full, current one animated
  Widget progressBars() {
    return AnimatedBuilder(
      animation: progress,
      builder:
          (context, _) => Row(
            children: [
              for (int i = 0; i < stories.length; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value:
                            i < index
                                ? 1
                                : i == index
                                ? progress.value
                                : 0,
                        minHeight: 2,
                        backgroundColor: Colors.grey,
                        valueColor: const AlwaysStoppedAnimation(Colors.white),
                      ),
                    ),
                  ),
                ),
            ],
          ),
    );
  }

  Widget storyHeader(double screen_Width) {
    return FutureBuilder<DocumentSnapshot>(
      future: userFuture,
      builder: (context, snapshot) {
        final user = snapshot.data?.data() as Map<String, dynamic>? ?? {};
        final profilePicture = user['ProfilePicture'] as String?;
        final isVerified = user['isVerified'] ?? false;

        return Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundImage: NetworkImage(
                profilePicture == null || profilePicture.isEmpty
                    ? Reused.defaultImage
                    : profilePicture,
              ),
            ),
            SizedBox(width: screen_Width * .03),
            AutoSizeText(
              (user['Username'] ?? '') + " ",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            Visibility(
              visible: isVerified,
              child: const Icon(Icons.verified, color: Colors.blue, size: 15),
            ),
            const Spacer(),
            IconButton(
              padding: EdgeInsets.zero,
              color: Colors.white,
              icon: const Icon(Icons.close),
              onPressed: close,
            ),
          ],
        );
      },
    );
  }
}
