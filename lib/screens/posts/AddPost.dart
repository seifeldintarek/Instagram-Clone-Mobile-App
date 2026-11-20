import 'dart:io';

import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:instaclone/screens/posts/widget.dart';
import 'package:video_player/video_player.dart';
import 'package:path/path.dart' as path;
import 'package:instaclone/l10n/app_localizations.dart';

class AddPost extends StatefulWidget {
  final String? filePath;
  const AddPost({super.key, required this.filePath});

  @override
  State<AddPost> createState() => _AddPostState();
}

class _AddPostState extends State<AddPost> {
  VideoPlayerController? _videoController;
  TextEditingController? captionController = TextEditingController();
  bool isShown = true;
  setloading() {
    isShown = !isShown;
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    if (widget.filePath != null && isVideo(widget.filePath!)) {
      _videoController = VideoPlayerController.file(File(widget.filePath!))
        ..initialize().then((_) {
          setState(() {});
          _videoController!.play();
        });
    }
  }

  bool isVideo(String pathStr) {
    final ext = path.extension(pathStr).toLowerCase();
    return ['.mp4', '.mov', '.avi', '.mkv'].contains(ext);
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
      appBar: AppBar(
        title: Text(
          'Add Post',
          style: TextStyle(
            color: Reused.defaultColor(context),
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),

      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.only(
              top: screen_Height * .1,
              right: screen_Width * .1,
              left: screen_Width * .1,
            ),

            children: [
              Container(
                height: screen_Height * 0.5,
                width: screen_Width * 0.7,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Reused.defaultColor(context),
                    width: 2,
                  ),
                ),
                child:
                    widget.filePath != null
                        ? isVideo(widget.filePath!)
                            ? (_videoController != null &&
                                    _videoController!.value.isInitialized
                                ? AspectRatio(
                                  aspectRatio:
                                      _videoController!.value.aspectRatio,
                                  child: VideoPlayer(_videoController!),
                                )
                                : Center(child: CircularProgressIndicator()))
                            : Image.file(
                              File(widget.filePath!),
                              fit: BoxFit.cover,
                            )
                        : Center(
                          child: Text(
                            'No media selected',
                            style: TextStyle(
                              color: Reused.defaultColor(context),
                              fontSize: 17,
                            ),
                          ),
                        ),
              ),

              SizedBox(height: screen_Height * .03),

              Padding(
                padding: EdgeInsets.symmetric(horizontal: screen_Width * .03),
                child: ListTile(
                  leading: Text(
                    AppLocalizations.of(context)!.caption,
                    style: TextStyle(
                      color: Reused.defaultColor(context),
                      fontSize: 15,
                    ),
                  ),
                  title: TextField(
                    controller: captionController,
                    decoration: InputDecoration(
                      hintText: 'Enter caption',
                      hintStyle: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 13,
                      ),
                      labelStyle: TextStyle(color: Colors.black),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                    style: TextStyle(fontSize: 16),
                    maxLines: null,
                  ),
                ),
              ),

              SizedBox(height: screen_Height * .025),

              isShown
                  ? Visibility(
                    visible: true,
                    child: Center(
                      child: Reused.App_Button(
                        context,
                        AppLocalizations.of(context)!.upload,
                        () async {
                          if (!isShown) return;
                          setState(() {
                            isShown = false;
                          });
                          setloading();
                          await uploadMediaFile(
                            context,
                            widget.filePath!,
                            captionController,
                            isVideo,
                          );

                          if (context.mounted) Navigator.pop(context);
                        },
                        screen_Height * .055,
                        screen_Width * .3,
                        14,
                        Reused.default_ColorII,
                        5,
                      ),
                    ),
                  )
                  : Center(child: CircularProgressIndicator()),
            ],
          ),
        ],
      ),
    );
  }
}
