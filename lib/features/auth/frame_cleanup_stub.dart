import 'package:camera/camera.dart';
import 'package:web/web.dart' as web;

Future<void> deleteCapturedImage(XFile photo) async {
  // La capture Web est exposée par camera_web sous forme d’URL Blob temporaire.
  web.URL.revokeObjectURL(photo.path);
}
