import 'package:web/web.dart' as web;

void setNaturalPreviewTint(bool enabled) {
  final videos = web.document.querySelectorAll('video');
  final filter = enabled ? 'saturate(1.04) sepia(0.03)' : '';

  for (var index = 0; index < videos.length; index++) {
    (videos.item(index) as web.HTMLVideoElement?)?.style.filter = filter;
  }
}
