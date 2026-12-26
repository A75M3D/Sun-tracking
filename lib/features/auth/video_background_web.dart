import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

bool _registered = false;

/// Real solar-farm footage (Pexels, free license) as a muted looping
/// background video with a poster fallback while it loads.
class VideoBackground extends StatelessWidget {
  const VideoBackground({super.key});

  @override
  Widget build(BuildContext context) {
    if (!_registered) {
      _registered = true;
      ui_web.platformViewRegistry.registerViewFactory(
        'solar-bg-video',
        (int viewId) {
          final video = web.HTMLVideoElement()
            ..src =
                'https://videos.pexels.com/video-files/2887461/2887461-hd_1920_1080_25fps.mp4'
            ..poster =
                'https://images.pexels.com/videos/2887461/pictures/preview-0.jpg'
            ..autoplay = true
            ..muted = true
            ..loop = true;
          video.setAttribute('playsinline', 'true');
          video.setAttribute('preload', 'auto');
          video.setAttribute('disablepictureinpicture', 'true');
          video.setAttribute('aria-hidden', 'true');
          video.style
            ..width = '100%'
            ..height = '100%'
            ..objectFit = 'cover'
            ..pointerEvents = 'none'
            ..backgroundColor = '#0B1A2C';
          video.onCanPlay.listen((_) => video.play());
          return video;
        },
      );
    }
    return const HtmlElementView(viewType: 'solar-bg-video');
  }
}
