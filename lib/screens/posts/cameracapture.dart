import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:instaclone/core/default.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

class CameraCaptureScreen extends StatefulWidget {
  const CameraCaptureScreen({super.key});

  @override
  State<CameraCaptureScreen> createState() => _CameraCaptureScreenState();
}

class _CameraCaptureScreenState extends State<CameraCaptureScreen> {
  CameraController? _controller;
  late Future<void> _initializeControllerFuture;
  late List<CameraDescription> _cameras;
  int _currentCameraIndex = 0;

  @override
  void initState() {
    super.initState();
    _setupCamera();
  }

  Future<void> _setupCamera() async {
    _cameras = await availableCameras();
    _currentCameraIndex = 0;

    _controller = CameraController(
      _cameras[_currentCameraIndex],
      ResolutionPreset.high,
    );
    _initializeControllerFuture = _controller!.initialize();
    setState(() {});
  }

  Future<void> _toggleCamera() async {
    if (_cameras.length < 2) return;

    _currentCameraIndex = (_currentCameraIndex + 1) % _cameras.length;
    _controller = CameraController(
      _cameras[_currentCameraIndex],
      ResolutionPreset.high,
    );
    _initializeControllerFuture = _controller!.initialize();
    setState(() {});
  }

  Future<void> _takePhoto(BuildContext context) async {
    if (!_controller!.value.isInitialized) return;

    try {
      await _initializeControllerFuture;
      final image = await _controller!.takePicture();

      final dir = await getTemporaryDirectory();
      final path = join(
        dir.path,
        '${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      final savedImage = await File(image.path).copy(path);

      Navigator.pop(context, savedImage); // return the image file
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double screen_Height = MediaQuery.sizeOf(context).height,
        screen_Width = MediaQuery.sizeOf(context).width;

    if (_controller == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      body: FutureBuilder(
        future: _initializeControllerFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            return Stack(
              children: [
                // Fullscreen camera preview
                SizedBox.expand(child: CameraPreview(_controller!)),

                // Toggle camera button (top right)
                Positioned(
                  top: screen_Height * 0.05,
                  right: screen_Width * 0.05,
                  child: FloatingActionButton.small(
                    heroTag: 'toggle',
                    onPressed: _toggleCamera,
                    backgroundColor: Colors.black,
                    child: Icon(Icons.flip_camera_ios, color: Colors.white),
                  ),
                ),

                // Capture button (bottom center)
                Positioned(
                  bottom: screen_Height * 0.1,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: FloatingActionButton(
                      heroTag: 'capture',
                      onPressed: () => _takePhoto(context),
                      backgroundColor: Colors.white,
                      child: Icon(Icons.camera_alt, color: Colors.black),
                    ),
                  ),
                ),
              ],
            );
          } else {
            return const Center(child: CircularProgressIndicator());
          }
        },
      ),
    );
  }
}
