import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

Future<String> getUserProfilePicture(String uid) async {
  final supabase = Supabase.instance.client;
  final storage = supabase.storage.from('pp');

  // The file is assumed to be named with uid (e.g., "abc123.jpg")
  final fileName = '$uid.jpg';

  // Return public URL directly
  return storage.getPublicUrl(fileName);
}

Future<bool> requestCameraAccess() async {
  final status = await Permission.camera.request();

  if (status.isGranted) {
    return true;
  } else if (status.isPermanentlyDenied) {
    openAppSettings(); // open settings if permission is permanently denied
  }

  return false;
}
