import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/screens/story/storyvideo.dart';
import 'package:story/story_image.dart';
import 'package:story/story_page_view.dart';
import 'package:video_player/video_player.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Storytemp extends StatefulWidget {
  final String uid;
  const Storytemp({super.key, required this.uid});

  @override
  _StorytempState createState() => _StorytempState();
}

class _StorytempState extends State<Storytemp> {
  Future<void> _deleteExpiredStories() async {
    final now = DateTime.now().toUtc().toIso8601String();

    // fetch expired stories
    final response = await supabase
        .from('stories')
        .select()
        .lt('expiresAt', now);

    final expiredStories = response as List<dynamic>?;

    if (expiredStories == null || expiredStories.isEmpty) return;

    for (final story in expiredStories) {
      final userId = story['userId'];
      final storyId = story['storyId'];

      // remove file from storage
      await supabase.storage.from('posts').remove(['$userId/stories/$storyId']);

      // remove database row
      await supabase.from('stories').delete().eq('storyId', storyId);
    }
  }

  late ValueNotifier<IndicatorAnimationCommand> indicatorAnimationController;
  late String username, profileImageUrl;
  late bool isVerified, ok = true;
  int ind = 0;
  late final SupabaseClient supabase;

  @override
  void initState() {
    super.initState();
    supabase = Supabase.instance.client;

    indicatorAnimationController = ValueNotifier<IndicatorAnimationCommand>(
      IndicatorAnimationCommand.resume,
    );

    // Delete expired stories before fetching user info
    _deleteExpiredStories();

    // Fetch user info
    _fetchUserInfo();
  }

  Future<void> _fetchUserInfo() async {
    final response =
        await supabase
            .from('users')
            .select()
            .eq('id', widget.uid)
            .maybeSingle();

    if (response != null) {
      setState(() {
        username = response['Username'];
        profileImageUrl =
            '${response['ProfilePicture']}?t=${DateTime.now().millisecondsSinceEpoch}';
        isVerified = response['isVerified'] ?? false;
        ok = !ok;
      });
    }
  }

  @override
  void dispose() {
    indicatorAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double screen_Height = MediaQuery.sizeOf(context).height,
        screen_Width = MediaQuery.sizeOf(context).width;

    return ok
        ? const Center(child: CircularProgressIndicator())
        : Scaffold(
          body: StreamBuilder<List<Map<String, dynamic>>>(
            stream: supabase
                .from('stories')
                .stream(primaryKey: ['storyId'])
                .eq('userId', widget.uid)
                .order('createdAt', ascending: true),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final storiesList = snapshot.data!;
              if (storiesList.isEmpty) {
                return const Center(child: Text("No stories available"));
              }

              // Preload durations for each story
              return FutureBuilder<List<Duration>>(
                future: Future.wait(
                  storiesList.map((story) async {
                    if (story['type'] == 'video') {
                      return await getVideoDuration(story['mediaUrl']) ??
                          const Duration(seconds: 5);
                    } else {
                      return const Duration(seconds: 5);
                    }
                  }),
                ),
                builder: (context, durationSnapshot) {
                  if (!durationSnapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final durations = durationSnapshot.data!;

                  return StoryPageView(
                    indicatorAnimationController: indicatorAnimationController,
                    itemBuilder: (context, pageIndex, storyIndex) {
                      final story = storiesList[storyIndex];
                      return Stack(
                        children: [
                          const Positioned.fill(
                            child: ColoredBox(color: Colors.black),
                          ),
                          Positioned.fill(
                            child:
                                story['type'] == 'image'
                                    ? StoryImage(
                                      key: ValueKey(story['mediaUrl']),
                                      imageProvider: NetworkImage(
                                        story['mediaUrl'],
                                      ),
                                      fit: BoxFit.fitWidth,
                                    )
                                    : StoryVideo(videoUrl: story['mediaUrl']),
                          ),
                          Padding(
                            padding: EdgeInsets.only(
                              top: screen_Height * .1,
                              left: screen_Width * .03,
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 25,
                                  backgroundImage: NetworkImage(
                                    profileImageUrl,
                                  ),
                                ),
                                SizedBox(width: screen_Width * .03),
                                AutoSizeText(
                                  username + " ",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                Visibility(
                                  visible: isVerified,
                                  child: const Icon(
                                    Icons.verified,
                                    color: Colors.blue,
                                    size: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                    gestureItemBuilder: (context, pageIndex, storyIndex) {
                      return Align(
                        alignment: Alignment.topRight,
                        child: Padding(
                          padding: EdgeInsets.only(top: screen_Height * .1),
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            color: Colors.white,
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              setState(() {
                                ind = (ind + 1).clamp(0, durations.length - 1);
                              });
                              Navigator.pop(context);
                            },
                          ),
                        ),
                      );
                    },
                    pageLength: 1,
                    storyLength: (_) => storiesList.length,
                    onPageLimitReached: () {
                      setState(() {
                        ind = (ind + 1).clamp(0, durations.length - 1);
                      });
                      Navigator.pop(context);
                    },
                    indicatorDuration:
                        durations.isNotEmpty
                            ? durations[ind.clamp(0, durations.length - 1)]
                            : const Duration(seconds: 5),
                    indicatorVisitedColor: Colors.white,
                    indicatorUnvisitedColor: Colors.grey,
                    indicatorPadding: EdgeInsets.only(
                      right: screen_Width * .03,
                      left: screen_Width * .03,
                      top: screen_Height * .07,
                    ),
                    indicatorHeight: 2,
                  );
                },
              );
            },
          ),
        );
  }
}

Future<Duration?> getVideoDuration(String videoUrl) async {
  final controller = VideoPlayerController.network(videoUrl);
  await controller.initialize();
  final duration = controller.value.duration;
  await controller.dispose();
  return duration;
}
