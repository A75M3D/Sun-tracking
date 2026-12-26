import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// Loads the Cairo typeface (Google Fonts, OFL) at startup and registers
/// all weights under the single family name 'Cairo' used by the theme.
/// Works on web and mobile without bundling binary font assets; if the
/// network is unavailable the app falls back to the platform font and
/// retries on next launch. Browser HTTP caching makes repeat loads fast.
const _urls = [
  'https://fonts.gstatic.com/s/cairo/v31/SLXgc1nY6HkvangtZmpQdkhzfH5lkSs2SgRjCAGMQ1z0hOA-W1Q.ttf', // 400
  'https://fonts.gstatic.com/s/cairo/v31/SLXgc1nY6HkvangtZmpQdkhzfH5lkSs2SgRjCAGMQ1z0hD45W1Q.ttf', // 600
  'https://fonts.gstatic.com/s/cairo/v31/SLXgc1nY6HkvangtZmpQdkhzfH5lkSs2SgRjCAGMQ1z0hAc5W1Q.ttf', // 700
  'https://fonts.gstatic.com/s/cairo/v31/SLXgc1nY6HkvangtZmpQdkhzfH5lkSs2SgRjCAGMQ1z0hGA5W1Q.ttf', // 800
];

Future<void> loadCairoFonts() async {
  try {
    final responses = await Future.wait(
      _urls.map((u) => http.get(Uri.parse(u))),
    ).timeout(const Duration(seconds: 4));
    final loader = FontLoader('Cairo');
    var added = 0;
    for (final r in responses) {
      if (r.statusCode == 200 && r.bodyBytes.isNotEmpty) {
        loader.addFont(Future.value(ByteData.view(r.bodyBytes.buffer)));
        added++;
      }
    }
    if (added > 0) await loader.load();
  } catch (_) {
    // Offline / blocked: platform fallback font, never block startup.
  }
}
