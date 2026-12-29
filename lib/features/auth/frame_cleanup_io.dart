import 'dart:io';

import 'package:camera/camera.dart';

Future<void> deleteCapturedImage(XFile photo) async {
  final file = File(photo.path);
  if (await file.exists()) await file.delete();
}
