#!/usr/bin/env python3
"""Build Flutter Web and stage a text-only GitHub Pages snapshot.

The publish route (GitHub connector) carries UTF-8 files only, so binary
assets (icon fonts, wasm, png) cannot be uploaded. Workarounds, all text:
- Icon fonts are embedded base64 into index.html (fetch interceptor there).
- PWA icons: SVG icons are text and staged as real files; the PNG icons
  (192/512/maskable/apple-touch/favicon) are quantized, base64-embedded
  into flutter_service_worker.js, and served by a fetch handler prepended
  to Flutter's own service worker (which ignores non-RESOURCE URLs, so
  updates/offline behaviour of the app itself are unchanged).
- CanvasKit is loaded from Flutter's CDN by the bootstrap.
Run from the project root:  python3 tool/publish_web.py
Stages the snapshot in ../sun-tracking-pages.
"""
import base64, io, json, pathlib, re, shutil, subprocess

root = pathlib.Path(__file__).resolve().parent.parent
flutter = pathlib.Path.home() / "tools/flutter/bin/flutter"
subprocess.run([str(flutter), "build", "web", "--release",
                "--base-href", "/Sun-tracking/"], cwd=root, check=True)
build = root / "build/web"
index = (build / "index.html").read_text()
for placeholder, font in [
    ("__MATERIAL_ICONS_B64__", build / "assets/fonts/MaterialIcons-Regular.otf"),
    ("__CUPERTINO_ICONS_B64__",
     build / "assets/packages/cupertino_icons/assets/CupertinoIcons.ttf"),
]:
    assert placeholder in index, placeholder
    index = index.replace(placeholder, base64.b64encode(font.read_bytes()).decode())
assert "__MATERIAL_ICONS_B64__" not in index

# --- PWA PNG icons -> base64 for the service worker -----------------------
from PIL import Image

ICON_FILES = [  # paths as referenced by manifest.json / index.html
    "icons/Icon-72.png", "icons/Icon-96.png", "icons/Icon-128.png",
    "icons/Icon-144.png", "icons/Icon-152.png", "icons/Icon-180.png",
    "icons/Icon-192.png", "icons/Icon-384.png", "icons/Icon-512.png",
    "icons/Icon-maskable-192.png", "icons/Icon-maskable-512.png",
    "icons/apple-touch-icon.png", "favicon.png",
]
embedded_icons = {}
for rel in ICON_FILES:
    src = build / rel
    assert src.exists(), rel
    img = Image.open(src).convert("RGBA").quantize(
        colors=128, method=Image.FASTOCTREE)
    buf = io.BytesIO()
    img.save(buf, format="PNG", optimize=True)
    embedded_icons[rel] = base64.b64encode(buf.getvalue()).decode()

sw_header = """// ATTILA PWA icon/font layer (prepended by tool/publish_web.py).
// Serves the PNG icons that the text-only publish route cannot upload, and
// runtime-caches Google Fonts (Cairo) for offline use. Everything else
// falls through to Flutter's service worker below, untouched.
'use strict';
const ATTILA_ICONS = %s;
const ATTILA_CACHE = 'attila-pwa-v1';
self.addEventListener('fetch', (event) => {
  const url = new URL(event.request.url);
  const rel = url.pathname.replace(/^.*\\/(icons\\/[^/]+|favicon\\.png)$/, '$1');
  if (url.origin === self.location.origin && ATTILA_ICONS[rel]) {
    const bin = atob(ATTILA_ICONS[rel]);
    const bytes = new Uint8Array(bin.length);
    for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
    event.respondWith(new Response(bytes, {
      headers: {'Content-Type': 'image/png',
                'Cache-Control': 'public, max-age=604800'}
    }));
    return;
  }
  if (url.hostname === 'fonts.googleapis.com' ||
      url.hostname === 'fonts.gstatic.com') {
    event.respondWith(caches.open(ATTILA_CACHE).then(async (cache) => {
      const hit = await cache.match(event.request);
      if (hit) return hit;
      const res = await fetch(event.request);
      if (res && (res.ok || res.type === 'opaque')) {
        cache.put(event.request, res.clone());
      }
      return res;
    }));
  }
});
""" % json.dumps(embedded_icons)

sw = (build / "flutter_service_worker.js").read_text()
# Flutter's worker derives cache keys from the origin root, which breaks
# under the /Sun-tracking/ subpath (keys never match RESOURCES, so nothing
# is cached and there is no offline mode). Scope the origin to the subpath.
assert sw.count("var origin = self.location.origin;") == 2
sw = sw.replace("var origin = self.location.origin;",
                "var origin = self.location.origin + '/Sun-tracking';")
# PNG icons/favicon are served by the prepended handler; drop them from
# Flutter's RESOURCES so its handler does not also call respondWith.
sw, removed = re.subn(r'"(?:icons/[^"]+\.png|favicon\.png)": "[a-f0-9]+",\n?', '', sw)
assert removed == len(ICON_FILES), removed
# Flutter's worker starts with 'use strict'; ours already declares it.
sw = sw_header + sw.replace("'use strict';", "", 1)

out = root.parent / "sun-tracking-pages"
if out.exists():
    shutil.rmtree(out)
out.mkdir()
(out / ".nojekyll").write_text("")
(out / "index.html").write_text(index)
(out / "flutter_service_worker.js").write_text(sw)
for rel in ["flutter.js", "flutter_bootstrap.js",
            "main.dart.js", "manifest.json", "version.json",
            "icons/icon.svg", "icons/icon-maskable.svg",
            "assets/AssetManifest.json", "assets/AssetManifest.bin.json",
            "assets/FontManifest.json", "assets/NOTICES",
            "assets/shaders/ink_sparkle.frag"]:
    src = build / rel
    assert src.exists(), rel
    dst = out / rel
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src, dst)
for p in sorted(out.rglob("*")):
    if p.is_file():
        p.read_text()  # every staged file must be valid UTF-8 text
        print(p.relative_to(out), p.stat().st_size)
print("staged", out)
