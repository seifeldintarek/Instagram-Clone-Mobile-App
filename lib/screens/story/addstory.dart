import 'dart:io';

import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/story/widget.dart';
import 'package:video_player/video_player.dart';
import 'package:path/path.dart' as p;

class Addstory extends StatefulWidget {
  String post, type;
  Addstory({super.key, required this.post, required this.type});

  @override
  State<Addstory> createState() => _AddstoryState();
}

class _AddstoryState extends State<Addstory> {
  VideoPlayerController? _videoController;
  bool pressed = false;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    if (widget.type == 'video') {
      _videoController = VideoPlayerController.file(
          File(widget.post), // For local files
          // VideoPlayerController.network(widget.post) for URLs
        )
        ..initialize().then((_) {
          setState(() {}); // refresh UI when ready
          _videoController!.play();
        });
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double screen_Height = MediaQuery.sizeOf(context).height,
        screen_Width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      body:
          pressed
              ? Center(child: CircularProgressIndicator())
              : Container(
                margin: EdgeInsets.symmetric(vertical: screen_Height * .05),
                width: screen_Width,
                height: screen_Height,
                child: Stack(
                  children: [
                    widget.type == 'image'
                        ? Center(child: Image.file(File(widget.post)))
                        : _videoController != null &&
                            _videoController!.value.isInitialized
                        ? AspectRatio(
                          aspectRatio: _videoController!.value.aspectRatio,
                          child: VideoPlayer(_videoController!),
                        )
                        : const Center(child: CircularProgressIndicator()),

                    Positioned(
                      right: 0,
                      child: IconButton(
                        onPressed: () async {
                          if (pressed) return;
                          setState(() {
                            pressed = true;
                          });
                          await uploadStorySupabaseAndCreateDoc(
                            context: context,
                            filePath: widget.post,
                            isVideo: (path) {
                              final ext = p.extension(path).toLowerCase();
                              return [
                                '.mp4',
                                '.mov',
                                '.avi',
                                '.mkv',
                              ].contains(ext);
                            },
                            isHighlighted: false,
                          );
                          if (context.mounted) Navigator.pop(context);
                        },
                        icon: Icon(
                          Icons.send_rounded,
                          color: Reused.default_ColorII,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
    );
  }
}
