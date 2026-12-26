import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

bool _registered = false;

/// Real camera footage (NOT AI-generated): "Field Of Solar Panels" by K
/// on Pexels — https://www.pexels.com/video/field-of-solar-panels-4324108/
/// License: Pexels License (free to use) — https://www.pexels.com/license/
/// Master is true 4K UHD 3840×2160 @24fps. The player picks an adaptive
/// rendition by viewport size × devicePixelRatio and network conditions
/// (poster first, progressive streaming), so phones/slow networks never
/// download the 64MB 4K file, while large fast displays get real 4K.
String _adaptiveSource() {
  const base = 'https://videos.pexels.com/video-files/4324108/';
  final physicalWidth = web.window.innerWidth * web.window.devicePixelRatio;
  var effectiveType = '';
  var saveData = false;
  try {
    final connection =
        (web.window.navigator as JSObject).getProperty('connection'.toJS);
    if (connection != null && !connection.isUndefinedOrNull) {
      final conn = connection as JSObject;
      effectiveType =
          conn.getProperty<JSString?>('effectiveType'.toJS)?.toDart ?? '';
      saveData = conn.getProperty<JSBoolean?>('saveData'.toJS)?.toDart ?? false;
    }
  } catch (_) {
    // Network Information API unavailable: fall back to size only.
  }
  if (saveData || effectiveType == '2g' || effectiveType == 'slow-2g') {
    return '${base}4324108-sd_960_540_24fps.mp4';
  }
  if (physicalWidth > 2200 && effectiveType != '3g') {
    return '${base}4324108-uhd_3840_2160_24fps.mp4'; // true 4K
  }
  if (physicalWidth > 1280) {
    return '${base}4324108-hd_1920_1080_24fps.mp4';
  }
  return '${base}4324108-hd_1280_720_24fps.mp4';
}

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
            ..src = _adaptiveSource()
            ..poster =
                'https://images.pexels.com/videos/4324108/pictures/preview-0.jpg'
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
