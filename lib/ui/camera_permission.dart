import 'package:permission_handler/permission_handler.dart';

/// Returns true only when the camera may be used for the scanner.
typedef CameraPermissionCheck = Future<bool> Function();

Future<bool> requestCameraPermission() async {
  final status = await Permission.camera.request();
  return status.isGranted;
}
